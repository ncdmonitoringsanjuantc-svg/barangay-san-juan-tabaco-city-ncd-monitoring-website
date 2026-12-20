import { supabase } from './supabase'

export type InformationCategoryKind = 'disease' | 'topic'
export type HealthArticleKind = 'disease' | 'article'

export interface HealthInformationCategory {
  id: number
  name: string
  slug: string
  kind: InformationCategoryKind
  description: string | null
  sort_order: number
  is_active: boolean
}

export interface HealthArticleReference {
  title: string
  url: string
}

export interface HealthArticle {
  id: number
  slug: string | null
  category_id: number | null
  category: HealthInformationCategory | null
  content_type: HealthArticleKind
  title: string
  summary: string | null
  introduction: string | null
  overview: string | null
  disease_types: string | null
  symptoms: string[]
  risk_factors: string[]
  complications: string[]
  prevention: string[]
  management: string[]
  monitoring: string[]
  when_to_seek_care: string[]
  topic_tags: string[]
  source_references: HealthArticleReference[]
  content: string | null
  image_path: string | null
  image_url: string | null
  is_featured: boolean
  is_published: boolean
  archived_at: string | null
  published_at: string | null
  created_at: string
  updated_at: string
}

export interface HealthArticleInput {
  slug: string
  category_id: number
  content_type: HealthArticleKind
  title: string
  summary: string
  introduction: string
  overview: string
  disease_types: string
  symptoms: string[]
  risk_factors: string[]
  complications: string[]
  prevention: string[]
  management: string[]
  monitoring: string[]
  when_to_seek_care: string[]
  topic_tags: string[]
  source_references: HealthArticleReference[]
  content: string
  is_featured: boolean
  is_published: boolean
  image_file: File | null
  remove_image: boolean
  previous_image_path: string | null
}

interface RawHealthArticle extends Omit<HealthArticle, 'category' | 'image_url'> {
  category: HealthInformationCategory | HealthInformationCategory[] | null
  legacy_image_url: string | null
}

const imageBucket = 'ncd-information'
const signedUrlLifetimeSeconds = 3600
const articleColumns = [
  'id', 'slug', 'category_id', 'content_type', 'title', 'summary', 'introduction',
  'overview', 'disease_types', 'symptoms', 'risk_factors', 'complications',
  'prevention', 'management', 'monitoring', 'when_to_seek_care', 'topic_tags',
  'source_references', 'content', 'image_path', 'legacy_image_url', 'is_featured',
  'is_published', 'archived_at', 'published_at', 'created_at', 'updated_at',
  'category:health_information_categories(id,name,slug,kind,description,sort_order,is_active)',
].join(',')

function requireSupabase() {
  if (!supabase) throw new Error('Supabase is not configured. Health content is unavailable.')
  return supabase
}

function nestedCategory(value: RawHealthArticle['category']): HealthInformationCategory | null {
  if (!value) return null
  return Array.isArray(value) ? value[0] ?? null : value
}

function safeImageUrl(value: string | null) {
  if (!value) return null
  try {
    const url = new URL(value)
    return url.protocol === 'https:' || url.protocol === 'http:' ? url.toString() : null
  } catch {
    return null
  }
}

async function addSignedImageUrls(rows: RawHealthArticle[]): Promise<HealthArticle[]> {
  const paths = Array.from(new Set(rows.map(row => row.image_path).filter((path): path is string => Boolean(path))))
  const signedUrlByPath = new Map<string, string>()
  if (paths.length) {
    const { data, error } = await requireSupabase()
      .storage
      .from(imageBucket)
      .createSignedUrls(paths, signedUrlLifetimeSeconds)
    if (error) throw error
    for (const item of data ?? []) {
      if (item.path && item.signedUrl) signedUrlByPath.set(item.path, item.signedUrl)
    }
  }

  return rows.map(row => ({
    ...row,
    category: nestedCategory(row.category),
    image_url: row.image_path
      ? signedUrlByPath.get(row.image_path) ?? null
      : safeImageUrl(row.legacy_image_url),
  }))
}

export async function fetchHealthInformationCategories(): Promise<HealthInformationCategory[]> {
  const { data, error } = await requireSupabase()
    .from('health_information_categories')
    .select('id,name,slug,kind,description,sort_order,is_active')
    .order('sort_order', { ascending: true })
    .order('name', { ascending: true })
  if (error) throw error
  return data ?? []
}

export async function fetchHealthArticles(): Promise<HealthArticle[]> {
  const { data, error } = await requireSupabase()
    .from('health_articles')
    .select(articleColumns)
    .order('is_featured', { ascending: false })
    .order('published_at', { ascending: false })
    .order('created_at', { ascending: false })
  if (error) throw error
  return addSignedImageUrls((data ?? []) as unknown as RawHealthArticle[])
}

export async function saveHealthArticle(input: HealthArticleInput, id?: number): Promise<{ warning: string | null }> {
  const client = requireSupabase()
  const bucket = client.storage.from(imageBucket)
  let uploadedPath: string | null = null
  let imagePath = input.previous_image_path
  if (input.remove_image) imagePath = null

  if (input.image_file) {
    const extensions: Record<string, string> = {
      'image/jpeg': 'jpg',
      'image/png': 'png',
      'image/webp': 'webp',
    }
    const extension = extensions[input.image_file.type]
    if (!extension) throw new Error('Choose a JPG, PNG, or WebP image.')
    if (input.image_file.size > 5 * 1024 * 1024) throw new Error('Choose an image smaller than 5 MB.')

    uploadedPath = `${crypto.randomUUID()}.${extension}`
    const { error } = await bucket.upload(uploadedPath, input.image_file, {
      cacheControl: '3600',
      contentType: input.image_file.type,
      upsert: false,
    })
    if (error) throw error
    imagePath = uploadedPath
  }

  const {
    image_file: _imageFile,
    remove_image: _removeImage,
    previous_image_path: _previousImagePath,
    ...article
  } = input
  const result = id
    ? await client.from('health_articles').update({ ...article, image_path: imagePath }).eq('id', id).select('id').maybeSingle()
    : await client.from('health_articles').insert({ ...article, image_path: imagePath }).select('id').single()

  if (result.error || !result.data) {
    let message = result.error?.message ?? 'The article was not saved. Confirm your administrator access.'
    if (uploadedPath) {
      const { error: cleanupError } = await bucket.remove([uploadedPath])
      if (cleanupError) message += ` The uploaded image also could not be removed: ${cleanupError.message}`
    }
    throw new Error(message)
  }

  let warning: string | null = null
  if (input.previous_image_path && input.previous_image_path !== imagePath) {
    const { error } = await bucket.remove([input.previous_image_path])
    if (error) warning = `The article was saved, but its previous image could not be removed: ${error.message}`
  }
  return { warning }
}

export async function setHealthArticlePublished(id: number, published: boolean): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('health_articles')
    .update({ is_published: published })
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('The publication status was not updated. Confirm your administrator access.')
}

export async function setHealthArticleFeatured(id: number, featured: boolean): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('health_articles')
    .update({ is_featured: featured })
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('The featured status was not updated. Confirm your administrator access.')
}

export async function setHealthArticleArchived(id: number, archived: boolean): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('health_articles')
    .update({ archived_at: archived ? new Date().toISOString() : null })
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('The archive status was not updated. Confirm your administrator access.')
}

export interface HealthInformationCategoryInput {
  name: string
  slug: string
  kind: InformationCategoryKind
  description: string
  sort_order: number
  is_active: boolean
}

export async function saveHealthInformationCategory(
  input: HealthInformationCategoryInput,
  id?: number,
): Promise<void> {
  const client = requireSupabase()
  const result = id
    ? await client.from('health_information_categories').update(input).eq('id', id).select('id').maybeSingle()
    : await client.from('health_information_categories').insert(input).select('id').single()
  if (result.error) throw result.error
  if (!result.data) throw new Error('The category was not saved. Confirm your administrator access.')
}

export async function setHealthInformationCategoryActive(id: number, active: boolean): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('health_information_categories')
    .update({ is_active: active })
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('The category status was not updated. Confirm your administrator access.')
}
