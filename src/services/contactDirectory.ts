import { supabase } from './supabase'

export type ContactPosition = 'barangay_captain' | 'barangay_nurse' | 'barangay_health_worker'

export interface ContactPerson {
  id: number
  position: ContactPosition
  full_name: string
  service_area: string | null
  contact_number: string | null
  email: string | null
  office_location: string | null
  directions_url: string | null
  office_hours: string | null
  consultation_schedule: string | null
  image_path: string | null
  image_url: string | null
  display_order: number
  is_active: boolean
  is_published: boolean
  created_at: string
  updated_at: string
}

export interface ContactPersonInput {
  position: ContactPosition
  full_name: string
  service_area: string
  contact_number: string
  email: string
  office_location: string
  directions_url: string
  office_hours: string
  consultation_schedule: string
  display_order: number
  is_active: boolean
  is_published: boolean
  image_file: File | null
  remove_image: boolean
  previous_image_path: string | null
}

export interface ContactOffice {
  id: number
  barangay_name: string
  city: string
  province: string
  address: string | null
  office_hours: string | null
  contact_number: string | null
  email: string | null
  directions_url: string | null
  is_published: boolean
  updated_at: string
}

export interface ContactOfficeInput {
  barangay_name: string
  city: string
  province: string
  address: string
  office_hours: string
  contact_number: string
  email: string
  directions_url: string
  is_published: boolean
}

interface RawContactPerson extends Omit<ContactPerson, 'image_url'> {}

const photoBucket = 'contact-directory-photos'
const signedUrlLifetimeSeconds = 3600
const personColumns = [
  'id', 'position', 'full_name', 'service_area', 'contact_number', 'email',
  'office_location', 'directions_url', 'office_hours', 'consultation_schedule', 'image_path',
  'display_order', 'is_active', 'is_published', 'created_at', 'updated_at',
].join(',')

function requireSupabase() {
  if (!supabase) throw new Error('Supabase is not configured. Contact information is unavailable.')
  return supabase
}

function validateHttpsUrl(value: string) {
  if (!value) return
  let url: URL
  try {
    url = new URL(value)
  } catch {
    throw new Error('Enter a valid secure map directions URL.')
  }
  if (url.protocol !== 'https:') throw new Error('Map directions links must use HTTPS.')
}

function validateEmail(value: string) {
  if (value && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value)) {
    throw new Error('Enter a valid email address or leave the email field blank.')
  }
}

async function addSignedPhotoUrls(rows: RawContactPerson[]): Promise<ContactPerson[]> {
  const paths = Array.from(new Set(rows.map(row => row.image_path).filter((path): path is string => Boolean(path))))
  const signedUrlByPath = new Map<string, string>()
  if (paths.length) {
    const { data, error } = await requireSupabase()
      .storage
      .from(photoBucket)
      .createSignedUrls(paths, signedUrlLifetimeSeconds)
    if (error) throw error
    for (const item of data ?? []) {
      if (item.path && item.signedUrl) signedUrlByPath.set(item.path, item.signedUrl)
    }
  }
  return rows.map(row => ({
    ...row,
    image_url: row.image_path ? signedUrlByPath.get(row.image_path) ?? null : null,
  }))
}

export async function fetchContactPeople(): Promise<ContactPerson[]> {
  const { data, error } = await requireSupabase()
    .from('contact_directory_people')
    .select(personColumns)
    .order('position', { ascending: true })
    .order('display_order', { ascending: true })
    .order('full_name', { ascending: true })
  if (error) throw error
  return addSignedPhotoUrls((data ?? []) as unknown as RawContactPerson[])
}

export async function fetchContactOffice(): Promise<ContactOffice | null> {
  const { data, error } = await requireSupabase()
    .from('contact_directory_office')
    .select('id,barangay_name,city,province,address,office_hours,contact_number,email,directions_url,is_published,updated_at')
    .eq('id', 1)
    .maybeSingle()
  if (error) throw error
  return data
}

export async function saveContactPerson(
  input: ContactPersonInput,
  id?: number,
): Promise<{ warning: string | null }> {
  const client = requireSupabase()
  validateEmail(input.email)
  validateHttpsUrl(input.directions_url)
  const bucket = client.storage.from(photoBucket)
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
    if (!extension) throw new Error('Choose a JPG, PNG, or WebP profile photo.')
    if (input.image_file.size > 5 * 1024 * 1024) throw new Error('Choose a photo smaller than 5 MB.')

    uploadedPath = `${crypto.randomUUID()}.${extension}`
    const { error } = await bucket.upload(uploadedPath, input.image_file, {
      cacheControl: '3600',
      contentType: input.image_file.type,
      upsert: false,
    })
    if (error) throw error
    imagePath = uploadedPath
  }

  const payload = {
    position: input.position,
    full_name: input.full_name.trim(),
    service_area: input.service_area.trim() || null,
    contact_number: input.contact_number.trim() || null,
    email: input.email.trim() || null,
    office_location: input.office_location.trim() || null,
    directions_url: input.directions_url.trim() || null,
    office_hours: input.office_hours.trim() || null,
    consultation_schedule: input.consultation_schedule.trim() || null,
    display_order: input.display_order,
    is_active: input.is_active,
    is_published: input.is_published,
    image_path: imagePath,
  }
  const result = id
    ? await client.from('contact_directory_people').update(payload).eq('id', id).select('id').maybeSingle()
    : await client.from('contact_directory_people').insert(payload).select('id').single()

  if (result.error || !result.data) {
    let message = result.error?.message ?? 'The contact profile was not saved. Confirm your administrator access.'
    if (uploadedPath) {
      const { error: cleanupError } = await bucket.remove([uploadedPath])
      if (cleanupError) message += ` The uploaded photo also could not be removed: ${cleanupError.message}`
    }
    throw new Error(message)
  }

  let warning: string | null = null
  if (input.previous_image_path && input.previous_image_path !== imagePath) {
    const { error } = await bucket.remove([input.previous_image_path])
    if (error) warning = `The profile was saved, but its previous photo could not be removed: ${error.message}`
  }
  return { warning }
}

export async function saveContactOffice(input: ContactOfficeInput): Promise<void> {
  validateEmail(input.email)
  validateHttpsUrl(input.directions_url)
  const { error } = await requireSupabase()
    .from('contact_directory_office')
    .upsert({
      id: 1,
      barangay_name: input.barangay_name.trim(),
      city: input.city.trim(),
      province: input.province.trim(),
      address: input.address.trim() || null,
      office_hours: input.office_hours.trim() || null,
      contact_number: input.contact_number.trim() || null,
      email: input.email.trim() || null,
      directions_url: input.directions_url.trim() || null,
      is_published: input.is_published,
    })
  if (error) throw error
}

export async function setContactPersonStatus(
  id: number,
  status: Pick<ContactPerson, 'is_active' | 'is_published'>,
): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('contact_directory_people')
    .update(status)
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw error
  if (!data) throw new Error('The contact status was not updated. Confirm your administrator access.')
}
