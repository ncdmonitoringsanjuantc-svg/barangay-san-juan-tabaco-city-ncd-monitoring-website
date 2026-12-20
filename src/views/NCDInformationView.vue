<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import type { Component } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import {
  Activity, Apple, Archive, ArrowLeft, ArrowRight, BookOpen, CalendarDays,
  Check, ChevronRight, Clock3, Dumbbell, Droplets, ExternalLink, Eye, EyeOff,
  FileText, HeartPulse, ImagePlus, Lightbulb, Pencil, Plus, Search, ShieldCheck,
  Ribbon, Star, Stethoscope, Tag, Upload, Wind, X,
} from 'lucide-vue-next'
import { useAuthStore } from '../stores/auth'
import {
  fetchHealthArticles,
  fetchHealthInformationCategories,
  saveHealthArticle,
  saveHealthInformationCategory,
  setHealthArticleArchived,
  setHealthArticleFeatured,
  setHealthArticlePublished,
  setHealthInformationCategoryActive,
  type HealthArticle,
  type HealthArticleKind,
  type HealthArticleReference,
  type HealthInformationCategory,
  type HealthInformationCategoryInput,
  type InformationCategoryKind,
} from '../services/content'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const isAppView = computed(() => route.path.startsWith('/app/'))
const informationPath = computed(() => isAppView.value ? '/app/ncd-information' : '/ncd-information')
const contactPath = computed(() => isAppView.value ? '/app/contact-support' : '/contact-support')
const isAdministrator = computed(() => auth.isAuthenticated
  && auth.accountStatus === 'active'
  && auth.profile.role === 'administrator'
  && !auth.demoMode)
const articles = ref<HealthArticle[]>([])
const categories = ref<HealthInformationCategory[]>([])
const loading = ref(true)
const saving = ref(false)
const error = ref('')
const notice = ref('')
const search = ref('')
const categoryFilter = ref('all')
const kindFilter = ref<'all' | InformationCategoryKind>('all')
const topicFilter = ref('all')
const activeView = ref<'browse' | 'manage'>('browse')
const managerTab = ref<'articles' | 'categories'>('articles')
const managerSearch = ref('')
const failedImages = ref(new Set<number>())
const articleModalOpen = ref(false)
const previewMode = ref(false)
const editingArticle = ref<HealthArticle | null>(null)
const selectedImage = ref<File | null>(null)
const localImagePreview = ref<string | null>(null)
const removeCurrentImage = ref(false)
const categoryEditingId = ref<number | null>(null)
const articleForm = reactive({
  content_type: 'disease' as HealthArticleKind,
  title: '',
  slug: '',
  category_id: null as number | null,
  summary: '',
  introduction: '',
  overview: '',
  disease_types: '',
  symptoms: '',
  risk_factors: '',
  complications: '',
  prevention: '',
  management: '',
  monitoring: '',
  when_to_seek_care: '',
  topic_tags: '',
  source_references: '',
  content: '',
  is_featured: false,
  is_published: false,
})
const categoryForm = reactive({
  name: '',
  slug: '',
  kind: 'topic' as InformationCategoryKind,
  description: '',
  sort_order: 0,
})

const categoryIcons: Record<string, Component> = {
  hypertension: Activity,
  diabetes: Droplets,
  'heart-disease': HeartPulse,
  'kidney-disease': ShieldCheck,
  cancer: Ribbon,
  'chronic-respiratory-disease': Wind,
  'healthy-eating': Apple,
  'physical-activity': Dumbbell,
  'tobacco-cessation': ShieldCheck,
  'alcohol-awareness': Activity,
  'weight-management': HeartPulse,
  'regular-checkups': CalendarDays,
  'medication-adherence': Check,
  'stress-management': Lightbulb,
  'health-screening': Search,
  'healthy-habits': HeartPulse,
}

const publishedArticles = computed(() => articles.value
  .filter(article => article.is_published && !article.archived_at))

const currentSlug = computed(() => typeof route.query.article === 'string' ? route.query.article : '')
const currentArticle = computed(() => publishedArticles.value
  .find(article => article.slug === currentSlug.value) ?? null)
const hasUnknownArticle = computed(() => Boolean(currentSlug.value && !currentArticle.value && !loading.value))

const activeDiseaseCategories = computed(() => categories.value
  .filter(category => category.kind === 'disease' && category.is_active))
const activeTopicCategories = computed(() => categories.value
  .filter(category => category.kind === 'topic' && category.is_active))
const formCategories = computed(() => categories.value.filter(category =>
  (category.is_active || category.id === editingArticle.value?.category_id) &&
  category.kind === (articleForm.content_type === 'disease' ? 'disease' : 'topic')))

const filteredArticles = computed(() => {
  const term = search.value.trim().toLocaleLowerCase()
  return publishedArticles.value.filter(article => {
    if (kindFilter.value !== 'all' && article.category?.kind !== kindFilter.value) return false
    if (categoryFilter.value !== 'all' && article.category_id !== Number(categoryFilter.value)) return false
    if (topicFilter.value !== 'all' && !article.topic_tags.includes(topicFilter.value)) return false
    if (!term) return true
    return [
      article.title,
      article.summary,
      article.introduction,
      article.overview,
      article.disease_types,
      article.content,
      article.category?.name,
      ...article.symptoms,
      ...article.risk_factors,
      ...article.complications,
      ...article.prevention,
      ...article.management,
      ...article.monitoring,
      ...article.topic_tags,
    ].some(value => value?.toLocaleLowerCase().includes(term))
  })
})

const hasActiveFilters = computed(() => Boolean(
  search.value.trim() ||
  categoryFilter.value !== 'all' ||
  kindFilter.value !== 'all' ||
  topicFilter.value !== 'all',
))

const featuredArticles = computed(() => publishedArticles.value
  .filter(article => article.is_featured)
  .slice(0, 3))

const educationalResources = computed(() => {
  const references = new Map<string, HealthArticleReference>()
  for (const article of publishedArticles.value) {
    for (const reference of article.source_references) {
      if (reference.url.startsWith('https://') && !references.has(reference.url)) {
        references.set(reference.url, reference)
      }
    }
  }
  return Array.from(references.values()).slice(0, 6)
})

const recentArticles = computed(() => [...publishedArticles.value]
  .sort((left, right) => (right.published_at ?? right.created_at).localeCompare(left.published_at ?? left.created_at))
  .slice(0, 4))

const popularTopics = computed(() => activeTopicCategories.value
  .map(category => ({
    category,
    count: publishedArticles.value.filter(article => article.category_id === category.id).length,
  }))
  .sort((left, right) => left.category.sort_order - right.category.sort_order)
  .slice(0, 6))

const managerArticles = computed(() => {
  const term = managerSearch.value.trim().toLocaleLowerCase()
  return [...articles.value]
    .filter(article => !term || [
      article.title,
      article.summary,
      article.category?.name,
      article.slug,
    ].some(value => value?.toLocaleLowerCase().includes(term)))
    .sort((left, right) => right.updated_at.localeCompare(left.updated_at))
})

const imagePreviewUrl = computed(() => {
  if (removeCurrentImage.value) return null
  return localImagePreview.value || editingArticle.value?.image_url || null
})

watch(() => articleForm.content_type, kind => {
  const expectedCategoryKind = kind === 'disease' ? 'disease' : 'topic'
  if (articleForm.category_id && !formCategories.value.some(category => category.id === articleForm.category_id && category.kind === expectedCategoryKind)) {
    articleForm.category_id = null
  }
})

function applyRouteCategory(slug: unknown) {
  if (typeof slug !== 'string') return
  const category = categories.value.find(item => item.slug === slug && item.is_active)
  if (!category) return
  categoryFilter.value = String(category.id)
  kindFilter.value = category.kind
  topicFilter.value = 'all'
}

watch(() => route.query.category, applyRouteCategory, { immediate: true })
watch(categories, () => applyRouteCategory(route.query.category))

async function loadContent() {
  loading.value = true
  error.value = ''
  try {
    const [articleRows, categoryRows] = await Promise.all([
      fetchHealthArticles(),
      fetchHealthInformationCategories(),
    ])
    articles.value = articleRows
    categories.value = categoryRows
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Could not load health education content.'
  } finally {
    loading.value = false
  }
}

function iconForArticle(article: HealthArticle): Component {
  return categoryIcons[article.category?.slug ?? ''] ?? HeartPulse
}

function iconForCategory(category: HealthInformationCategory): Component {
  return categoryIcons[category.slug] ?? (category.kind === 'disease' ? HeartPulse : Lightbulb)
}

function formatDate(value: string | null) {
  if (!value) return 'Not published'
  const date = new Date(value)
  return Number.isNaN(date.getTime())
    ? 'Date unavailable'
    : new Intl.DateTimeFormat('en-PH', { year: 'numeric', month: 'short', day: 'numeric' }).format(date)
}

function categoryArticleCount(categoryId: number) {
  return articles.value.filter(article => article.category_id === categoryId && !article.archived_at).length
}

function articleHasImage(article: HealthArticle) {
  return Boolean(article.image_url && !failedImages.value.has(article.id))
}

function handleImageError(articleId: number) {
  failedImages.value.add(articleId)
}

function openArticle(article: HealthArticle) {
  if (!article.slug) return
  activeView.value = 'browse'
  router.push({ path: informationPath.value, query: { article: article.slug } })
}

function closeArticle() {
  router.push({ path: informationPath.value })
}

function selectCategory(category: HealthInformationCategory) {
  categoryFilter.value = String(category.id)
  kindFilter.value = category.kind
  topicFilter.value = 'all'
  search.value = ''
}

async function viewCategory(category: HealthInformationCategory) {
  const article = publishedArticles.value
    .filter(candidate => candidate.category_id === category.id)
    .sort((left, right) => Number(right.is_featured) - Number(left.is_featured))[0]
  if (article) {
    openArticle(article)
    return
  }
  selectCategory(category)
  await nextTick()
  document.getElementById('ncd-library')?.scrollIntoView({ behavior: 'smooth', block: 'start' })
}

async function selectPopularTopic(category: HealthInformationCategory) {
  await viewCategory(category)
}

function clearFilters() {
  search.value = ''
  categoryFilter.value = 'all'
  kindFilter.value = 'all'
  topicFilter.value = 'all'
}

function relatedArticles(article: HealthArticle) {
  return publishedArticles.value
    .filter(candidate => candidate.id !== article.id)
    .map(candidate => ({
      article: candidate,
      score: Number(candidate.category_id === article.category_id) +
        candidate.topic_tags.filter(tag => article.topic_tags.includes(tag)).length / 10,
    }))
    .sort((left, right) => right.score - left.score)
    .slice(0, 3)
    .map(item => item.article)
}

function splitLines(value: string) {
  return value.split(/\r?\n/).map(line => line.trim()).filter(Boolean)
}

function splitTags(value: string) {
  return value.split(/[,\r\n]/).map(tag => tag.trim().toLocaleLowerCase()).filter(Boolean)
}

function makeSlug(value: string) {
  return value.trim().toLocaleLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '')
}

function parseReferences(value: string): HealthArticleReference[] {
  return splitLines(value).map(line => {
    const separator = line.indexOf('|')
    if (separator <= 0) throw new Error('Enter each reference as “Source title | https://address”.')
    const title = line.slice(0, separator).trim()
    const url = line.slice(separator + 1).trim()
    let parsedUrl: URL
    try {
      parsedUrl = new URL(url)
    } catch {
      throw new Error(`The reference URL is invalid: ${url}`)
    }
    if (!title || parsedUrl.protocol !== 'https:') {
      throw new Error('References must have a title and use a secure HTTPS link.')
    }
    return { title, url: parsedUrl.toString() }
  })
}

function revokeLocalImagePreview() {
  if (localImagePreview.value) URL.revokeObjectURL(localImagePreview.value)
  localImagePreview.value = null
}

function resetArticleForm(article: HealthArticle | null = null) {
  revokeLocalImagePreview()
  editingArticle.value = article
  previewMode.value = false
  selectedImage.value = null
  removeCurrentImage.value = false
  Object.assign(articleForm, {
    content_type: article?.content_type ?? 'disease',
    title: article?.title ?? '',
    slug: article?.slug ?? '',
    category_id: article?.category_id ?? null,
    summary: article?.summary ?? '',
    introduction: article?.introduction ?? '',
    overview: article?.overview ?? '',
    disease_types: article?.disease_types ?? '',
    symptoms: article?.symptoms.join('\n') ?? '',
    risk_factors: article?.risk_factors.join('\n') ?? '',
    complications: article?.complications.join('\n') ?? '',
    prevention: article?.prevention.join('\n') ?? '',
    management: article?.management.join('\n') ?? '',
    monitoring: article?.monitoring.join('\n') ?? '',
    when_to_seek_care: article?.when_to_seek_care.join('\n') ?? '',
    topic_tags: article?.topic_tags.join(', ') ?? '',
    source_references: article?.source_references.map(reference => `${reference.title} | ${reference.url}`).join('\n') ?? '',
    content: article?.content ?? '',
    is_featured: article?.is_featured ?? false,
    is_published: article?.is_published ?? false,
  })
  error.value = ''
  articleModalOpen.value = true
}

function closeArticleForm() {
  articleModalOpen.value = false
  revokeLocalImagePreview()
  selectedImage.value = null
}

function handleImageSelect(event: Event) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0]
  input.value = ''
  if (!file) return
  if (!['image/jpeg', 'image/png', 'image/webp'].includes(file.type)) {
    error.value = 'Choose a JPG, PNG, or WebP image.'
    return
  }
  if (file.size > 5 * 1024 * 1024) {
    error.value = 'Choose an image smaller than 5 MB.'
    return
  }
  error.value = ''
  revokeLocalImagePreview()
  selectedImage.value = file
  localImagePreview.value = URL.createObjectURL(file)
  removeCurrentImage.value = false
}

async function saveArticle() {
  error.value = ''
  notice.value = ''
  if (!articleForm.title.trim()) {
    error.value = 'Enter an article title.'
    return
  }
  if (!articleForm.category_id) {
    error.value = 'Choose an active category.'
    return
  }
  if (!articleForm.overview.trim() && !articleForm.content.trim()) {
    error.value = 'Add an overview or article content before saving.'
    return
  }

  saving.value = true
  try {
    const result = await saveHealthArticle({
      slug: makeSlug(articleForm.slug || articleForm.title),
      category_id: articleForm.category_id,
      content_type: articleForm.content_type,
      title: articleForm.title.trim(),
      summary: articleForm.summary.trim(),
      introduction: articleForm.introduction.trim(),
      overview: articleForm.overview.trim(),
      disease_types: articleForm.disease_types.trim(),
      symptoms: splitLines(articleForm.symptoms),
      risk_factors: splitLines(articleForm.risk_factors),
      complications: splitLines(articleForm.complications),
      prevention: splitLines(articleForm.prevention),
      management: splitLines(articleForm.management),
      monitoring: splitLines(articleForm.monitoring),
      when_to_seek_care: splitLines(articleForm.when_to_seek_care),
      topic_tags: splitTags(articleForm.topic_tags),
      source_references: parseReferences(articleForm.source_references),
      content: articleForm.content.trim(),
      is_featured: articleForm.is_featured,
      is_published: articleForm.is_published,
      image_file: selectedImage.value,
      remove_image: removeCurrentImage.value,
      previous_image_path: editingArticle.value?.image_path ?? null,
    }, editingArticle.value?.id)
    notice.value = editingArticle.value ? 'Educational content updated.' : 'Educational content created.'
    if (result.warning) notice.value += ` ${result.warning}`
    closeArticleForm()
    await loadContent()
  } catch (saveError) {
    error.value = saveError instanceof Error ? saveError.message : 'Could not save educational content.'
  } finally {
    saving.value = false
  }
}

async function runArticleAction(action: () => Promise<void>, successMessage: string) {
  error.value = ''
  notice.value = ''
  saving.value = true
  try {
    await action()
    notice.value = successMessage
    await loadContent()
  } catch (actionError) {
    error.value = actionError instanceof Error ? actionError.message : 'Could not update educational content.'
  } finally {
    saving.value = false
  }
}

async function togglePublished(article: HealthArticle) {
  const published = !article.is_published
  await runArticleAction(
    () => setHealthArticlePublished(article.id, published),
    published ? 'Article published.' : 'Article unpublished.',
  )
}

async function toggleFeatured(article: HealthArticle) {
  const featured = !article.is_featured
  await runArticleAction(
    () => setHealthArticleFeatured(article.id, featured),
    featured ? 'Article featured.' : 'Article removed from featured content.',
  )
}

async function toggleArchived(article: HealthArticle) {
  const archived = !article.archived_at
  const action = archived ? 'archive' : 'restore'
  if (!window.confirm(`Confirm you want to ${action} “${article.title}”?`)) return
  await runArticleAction(
    () => setHealthArticleArchived(article.id, archived),
    archived ? 'Article archived.' : 'Article restored.',
  )
}

function resetCategoryForm(category: HealthInformationCategory | null = null) {
  categoryEditingId.value = category?.id ?? null
  Object.assign(categoryForm, {
    name: category?.name ?? '',
    slug: category?.slug ?? '',
    kind: category?.kind ?? 'topic',
    description: category?.description ?? '',
    sort_order: category?.sort_order ?? 0,
  })
  error.value = ''
}

async function saveCategory() {
  error.value = ''
  notice.value = ''
  if (!categoryForm.name.trim()) {
    error.value = 'Enter a category name.'
    return
  }
  const slug = makeSlug(categoryForm.slug || categoryForm.name)
  if (!slug) {
    error.value = 'Enter a category name that can be used to create a URL slug.'
    return
  }
  const category: HealthInformationCategoryInput = {
    name: categoryForm.name.trim(),
    slug,
    kind: categoryForm.kind,
    description: categoryForm.description.trim(),
    sort_order: Number(categoryForm.sort_order) || 0,
    is_active: categoryEditingId.value
      ? categories.value.find(item => item.id === categoryEditingId.value)?.is_active ?? true
      : true,
  }
  saving.value = true
  try {
    await saveHealthInformationCategory(category, categoryEditingId.value ?? undefined)
    notice.value = categoryEditingId.value ? 'Category updated.' : 'Category created.'
    resetCategoryForm()
    await loadContent()
  } catch (categoryError) {
    error.value = categoryError instanceof Error ? categoryError.message : 'Could not save the category.'
  } finally {
    saving.value = false
  }
}

async function toggleCategoryActive(category: HealthInformationCategory) {
  await runArticleAction(
    () => setHealthInformationCategoryActive(category.id, !category.is_active),
    category.is_active ? 'Category deactivated.' : 'Category activated.',
  )
}

function toggleManager() {
  activeView.value = activeView.value === 'manage' ? 'browse' : 'manage'
  managerTab.value = 'articles'
  closeArticle()
}

onMounted(loadContent)
onBeforeUnmount(revokeLocalImagePreview)
</script>

<template>
  <div class="ncd-info" :class="{ 'ncd-info-public': !isAppView }">
    <header class="ncd-info-heading">
      <div>
        <p class="eyebrow">COMMUNITY HEALTH EDUCATION</p>
        <h2>{{ currentArticle?.title ?? 'NCD Information Center' }}</h2>
        <p class="ncd-info-subtitle">
          {{ currentArticle?.summary ?? 'Learn about common non-communicable diseases and how to prevent and manage them.' }}
        </p>
      </div>
      <div class="ncd-info-heading-actions">
        <button v-if="isAdministrator" class="secondary-button ncd-info-action" type="button" @click="toggleManager">
          <Pencil :size="15" />{{ activeView === 'manage' ? 'Browse information' : 'Manage content' }}
        </button>
        <button class="secondary-button ncd-info-action" type="button" :disabled="loading" @click="loadContent">
          <Activity :size="15" />Refresh
        </button>
      </div>
    </header>

    <p class="ncd-info-disclaimer">
      <ShieldCheck :size="15" />
      <span>For education only. This information does not diagnose a condition or replace advice from a qualified health professional.</span>
    </p>
    <p v-if="notice" class="success-message" role="status">{{ notice }}</p>
    <p v-if="error && !articleModalOpen" class="error-message" role="alert">{{ error }}</p>

    <div v-if="loading" class="ncd-info-loading" role="status">
      <span class="ncd-loading-pulse"><HeartPulse :size="20" /></span>
      Loading health education from Supabase…
    </div>

    <section v-else-if="activeView === 'manage' && isAdministrator" class="ncd-manager">
      <div class="ncd-manager-top">
        <div>
          <p class="eyebrow">ADMINISTRATOR WORKSPACE</p>
          <h3>Educational content management</h3>
          <p>Draft, review, publish, and archive community health information.</p>
        </div>
        <button v-if="managerTab === 'articles'" class="primary-button ncd-info-action" type="button" @click="resetArticleForm()">
          <Plus :size="16" />New article
        </button>
      </div>

      <div class="ncd-manager-tabs" role="tablist" aria-label="Content management sections">
        <button type="button" role="tab" :aria-selected="managerTab === 'articles'" :class="{ active: managerTab === 'articles' }" @click="managerTab = 'articles'">
          <FileText :size="15" />Articles <span>{{ articles.length }}</span>
        </button>
        <button type="button" role="tab" :aria-selected="managerTab === 'categories'" :class="{ active: managerTab === 'categories' }" @click="managerTab = 'categories'">
          <Tag :size="15" />Categories <span>{{ categories.length }}</span>
        </button>
      </div>

      <section v-if="managerTab === 'articles'" class="ncd-manager-panel">
        <div class="ncd-manager-toolbar">
          <label class="ncd-search-box">
            <Search :size="16" />
            <input v-model="managerSearch" type="search" placeholder="Search title or category" aria-label="Search managed articles">
          </label>
          <span class="ncd-manager-count">{{ managerArticles.length }} items</span>
        </div>
        <div v-if="!managerArticles.length" class="ncd-info-empty">
          <BookOpen :size="28" />
          <strong>No educational content found</strong>
          <span>Create an article or adjust your search.</span>
        </div>
        <div v-else class="ncd-manager-table-wrap">
          <table class="ncd-manager-table">
            <thead>
              <tr><th>Title</th><th>Category</th><th>Status</th><th>Last updated</th><th>Actions</th></tr>
            </thead>
            <tbody>
              <tr v-for="article in managerArticles" :key="article.id">
                <td>
                  <div class="ncd-manager-title">
                    <strong>{{ article.title }}</strong>
                    <small>{{ article.content_type === 'disease' ? 'Disease guide' : 'Health article' }}</small>
                  </div>
                </td>
                <td>{{ article.category?.name ?? 'Uncategorized' }}</td>
                <td>
                  <span class="ncd-status-tag" :class="{ published: article.is_published && !article.archived_at, archived: article.archived_at }">
                    {{ article.archived_at ? 'Archived' : article.is_published ? 'Published' : 'Draft' }}
                  </span>
                  <span v-if="article.is_featured && !article.archived_at" class="ncd-featured-label">Featured</span>
                </td>
                <td>{{ formatDate(article.updated_at) }}</td>
                <td>
                  <div class="ncd-row-actions">
                    <button class="ncd-icon-button" type="button" :aria-label="`Edit ${article.title}`" @click="resetArticleForm(article)"><Pencil :size="15" /></button>
                    <button class="ncd-icon-button" type="button" :aria-label="`${article.is_featured ? 'Unfeature' : 'Feature'} ${article.title}`" :disabled="saving || Boolean(article.archived_at)" @click="toggleFeatured(article)"><Check v-if="article.is_featured" :size="15" /><Star v-else :size="15" /></button>
                    <button class="ncd-icon-button" type="button" :aria-label="`${article.is_published ? 'Unpublish' : 'Publish'} ${article.title}`" :disabled="saving || Boolean(article.archived_at)" @click="togglePublished(article)"><EyeOff v-if="article.is_published" :size="15" /><Eye v-else :size="15" /></button>
                    <button class="ncd-icon-button danger" type="button" :aria-label="`${article.archived_at ? 'Restore' : 'Archive'} ${article.title}`" :disabled="saving" @click="toggleArchived(article)"><Archive :size="15" /></button>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section v-else class="ncd-manager-panel ncd-category-manager">
        <div class="ncd-category-form">
          <div class="ncd-section-title">
            <div><p class="eyebrow">CATEGORY SETTINGS</p><h4>{{ categoryEditingId ? 'Edit category' : 'Add a category' }}</h4></div>
            <button v-if="categoryEditingId" class="ncd-text-button" type="button" @click="resetCategoryForm()">Cancel edit</button>
          </div>
          <div class="ncd-category-fields">
            <label>Category name<input v-model.trim="categoryForm.name" maxlength="100" placeholder="e.g. Heart Disease"></label>
            <label>Category type<select v-model="categoryForm.kind" :disabled="Boolean(categoryEditingId && categoryArticleCount(categoryEditingId))"><option value="disease">Disease</option><option value="topic">Health topic</option></select></label>
            <label>URL slug<input v-model.trim="categoryForm.slug" maxlength="120" placeholder="Generated from the name if blank"></label>
            <label>Display order<input v-model.number="categoryForm.sort_order" type="number" min="0" max="999"></label>
            <label class="full">Description<textarea v-model.trim="categoryForm.description" maxlength="500" rows="2"></textarea></label>
          </div>
          <button class="primary-button ncd-info-action" type="button" :disabled="saving" @click="saveCategory">
            <Check :size="15" />{{ saving ? 'Saving…' : categoryEditingId ? 'Save category' : 'Add category' }}
          </button>
        </div>
        <div class="ncd-category-list">
          <article v-for="category in categories" :key="category.id" class="ncd-category-row">
            <span class="ncd-category-icon"><component :is="iconForCategory(category)" :size="19" /></span>
            <div class="ncd-category-copy">
              <strong>{{ category.name }}</strong>
              <small>{{ category.kind === 'disease' ? 'Disease' : 'Health topic' }} · {{ categoryArticleCount(category.id) }} articles · {{ category.is_active ? 'Active' : 'Inactive' }}</small>
            </div>
            <button class="ncd-icon-button" type="button" :aria-label="`Edit ${category.name}`" @click="resetCategoryForm(category)"><Pencil :size="15" /></button>
            <button class="ncd-text-button" type="button" :disabled="saving" @click="toggleCategoryActive(category)">{{ category.is_active ? 'Deactivate' : 'Activate' }}</button>
          </article>
        </div>
      </section>
    </section>

    <section v-else-if="currentArticle" class="ncd-article-detail">
      <button class="ncd-back-button" type="button" @click="closeArticle"><ArrowLeft :size="16" />Back to Information Center</button>
      <div class="ncd-detail-hero">
        <div class="ncd-detail-hero-copy">
          <span class="ncd-category-pill">{{ currentArticle.category?.name ?? 'Health information' }}</span>
          <h1>{{ currentArticle.title }}</h1>
          <p>{{ currentArticle.introduction || currentArticle.summary }}</p>
          <div class="ncd-article-dates">
            <span><CalendarDays :size="14" />Published {{ formatDate(currentArticle.published_at) }}</span>
            <span><Clock3 :size="14" />Updated {{ formatDate(currentArticle.updated_at) }}</span>
          </div>
        </div>
        <div class="ncd-detail-art" aria-hidden="true">
          <div class="ncd-art-ring"></div>
          <span><component :is="iconForArticle(currentArticle)" :size="72" :stroke-width="1.35" /></span>
          <HeartPulse :size="32" class="ncd-art-pulse" />
        </div>
      </div>

      <div class="ncd-detail-layout">
        <main class="ncd-detail-main">
          <figure v-if="articleHasImage(currentArticle)" class="ncd-detail-image">
            <img :src="currentArticle.image_url ?? ''" :alt="`Illustration for ${currentArticle.title}`" @error="handleImageError(currentArticle.id)">
          </figure>
          <section v-if="currentArticle.overview" class="ncd-detail-section">
            <h2><BookOpen :size="18" />Overview</h2>
            <p>{{ currentArticle.overview }}</p>
          </section>
          <section v-if="currentArticle.disease_types" class="ncd-detail-section">
            <h2><Activity :size="18" />Types</h2>
            <p>{{ currentArticle.disease_types }}</p>
          </section>
          <section v-if="currentArticle.symptoms.length" class="ncd-detail-section">
            <h2><Search :size="18" />Signs and symptoms</h2>
            <ul><li v-for="(item, index) in currentArticle.symptoms" :key="`symptom-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.risk_factors.length" class="ncd-detail-section">
            <h2><Activity :size="18" />Causes and risk factors</h2>
            <ul><li v-for="(item, index) in currentArticle.risk_factors" :key="`risk-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.complications.length" class="ncd-detail-section">
            <h2><ShieldCheck :size="18" />Possible complications</h2>
            <ul><li v-for="(item, index) in currentArticle.complications" :key="`complication-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.prevention.length" class="ncd-detail-section">
            <h2><HeartPulse :size="18" />Prevention</h2>
            <ul><li v-for="(item, index) in currentArticle.prevention" :key="`prevention-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.management.length" class="ncd-detail-section">
            <h2><Check :size="18" />Treatment and management</h2>
            <ul><li v-for="(item, index) in currentArticle.management" :key="`management-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.monitoring.length" class="ncd-detail-section">
            <h2><CalendarDays :size="18" />Monitoring and maintenance</h2>
            <ul><li v-for="(item, index) in currentArticle.monitoring" :key="`monitoring-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.when_to_seek_care.length" class="ncd-detail-section ncd-urgent-section">
            <h2><Activity :size="18" />When to seek medical attention</h2>
            <ul><li v-for="(item, index) in currentArticle.when_to_seek_care" :key="`seek-${index}`">{{ item }}</li></ul>
          </section>
          <section v-if="currentArticle.content" class="ncd-detail-section">
            <h2><FileText :size="18" />More information</h2>
            <p class="ncd-long-copy">{{ currentArticle.content }}</p>
          </section>
          <section class="ncd-reference-section">
            <h2><BookOpen :size="18" />References and trusted sources</h2>
            <ul v-if="currentArticle.source_references.length">
              <li v-for="reference in currentArticle.source_references" :key="reference.url">
                <a :href="reference.url" target="_blank" rel="noopener noreferrer">{{ reference.title }}<ExternalLink :size="13" /></a>
              </li>
            </ul>
            <p v-else>No references have been added to this article yet.</p>
          </section>
          <p class="ncd-detail-disclaimer"><ShieldCheck :size="16" />This page is educational information, not a diagnosis or personal treatment plan. Discuss your health with a qualified health professional.</p>
        </main>
        <aside class="ncd-detail-aside">
          <div class="ncd-aside-card">
            <p class="eyebrow">RELATED LEARNING</p>
            <h3>Continue exploring</h3>
            <button v-for="related in relatedArticles(currentArticle)" :key="related.id" type="button" class="ncd-related-link" @click="openArticle(related)">
              <span><component :is="iconForArticle(related)" :size="17" /></span>
              <span><b>{{ related.title }}</b><small>{{ related.category?.name }}</small></span>
              <ChevronRight :size="15" />
            </button>
            <p v-if="!relatedArticles(currentArticle).length" class="ncd-aside-empty">More related information will appear as articles are published.</p>
          </div>
          <div class="ncd-aside-note"><Stethoscope :size="20" /><strong>Questions about your health?</strong><p>Talk with your Barangay health worker or another qualified health professional.</p></div>
        </aside>
      </div>
    </section>

    <section v-else-if="hasUnknownArticle" class="ncd-info-empty ncd-not-found">
      <BookOpen :size="32" />
      <strong>This information is not available</strong>
      <span>It may have been unpublished, archived, or moved.</span>
      <button class="secondary-button ncd-info-action" type="button" @click="closeArticle"><ArrowLeft :size="15" />Return to the Information Center</button>
    </section>

    <main v-else class="ncd-info-landing">
      <section class="ncd-info-hero">
        <div class="ncd-hero-copy">
          <span class="ncd-hero-kicker"><ShieldCheck :size="15" />A COMMUNITY HEALTH GUIDE</span>
          <h1>Understanding <em>NCDs</em></h1>
          <p class="ncd-hero-definition">
            Non-Communicable Diseases (NCDs) are <strong>long-term health conditions</strong> that are
            <strong>not spread from person to person</strong>. They often develop over time and are influenced
            by factors such as <em>lifestyle, genetics, and environment</em>. Common examples include
            <span class="ncd-hero-examples">hypertension, diabetes, heart disease, cancer, and chronic respiratory diseases.</span>
          </p>
          <p class="ncd-hero-message">Know the Risks. <b>Prevent the Complications.</b> Live Healthier.</p>
          <a href="#ncd-disease-library" class="ncd-hero-link">Explore common NCDs <ArrowRight :size="16" /></a>
        </div>
        <div class="ncd-hero-illustration" aria-hidden="true">
          <div class="ncd-hero-orbit orbit-one"></div>
          <div class="ncd-hero-orbit orbit-two"></div>
          <div class="ncd-hero-heart"><HeartPulse :size="88" :stroke-width="1.35" /></div>
          <div class="ncd-hero-medical-card"><Stethoscope :size="22" /><span><b>Check in regularly</b><small>Talk with a health professional</small></span></div>
          <div class="ncd-hero-leaf"><Apple :size="25" /></div>
          <div class="ncd-hero-fact"><Activity :size="17" /><span>Many NCDs develop over time</span></div>
        </div>
      </section>

      <section class="ncd-understanding-section" aria-labelledby="ncd-understanding-title">
        <div class="ncd-understanding-editorial">
          <p class="eyebrow">UNDERSTANDING NON-COMMUNICABLE DISEASES</p>
          <h2 id="ncd-understanding-title">Long-term conditions.<br><em>Knowledge for healthier choices.</em></h2>
          <p>NCDs are not passed from person to person. They include conditions that can last for a long time and may be influenced by a mix of personal, social, and environmental factors.</p>
          <span class="ncd-understanding-note"><ShieldCheck :size="17" />Health guidance should be personal. Ask a qualified health professional about your needs.</span>
        </div>
        <div class="ncd-understanding-grid">
          <article class="ncd-understanding-card">
            <span class="ncd-understanding-icon risk"><Activity :size="23" /></span>
            <div><h3>Many influences</h3><p>Age, family history, existing conditions, and the environment can shape health risks.</p></div>
            <span class="ncd-understanding-caption">Not every risk can be changed</span>
          </article>
          <article class="ncd-understanding-card">
            <span class="ncd-understanding-icon habits"><Apple :size="23" /></span>
            <div><h3>Everyday choices</h3><p>Tobacco use, limited movement, unhealthy eating patterns, and harmful alcohol use affect long-term health.</p></div>
            <span class="ncd-understanding-caption">Support can make change easier</span>
          </article>
          <article class="ncd-understanding-card">
            <span class="ncd-understanding-icon detection"><Search :size="23" /></span>
            <div><h3>Checkups matter</h3><p>Some conditions have few early signs. Ask a health professional which checkups are appropriate.</p></div>
            <span class="ncd-understanding-caption">Choose trusted health guidance</span>
          </article>
        </div>
      </section>

      <section class="ncd-search-panel" aria-label="Search and filter health information">
        <label class="ncd-main-search">
          <Search :size="19" />
          <input v-model="search" type="search" placeholder="Search a disease, symptom, or health topic" aria-label="Search health information">
        </label>
        <label class="ncd-filter-select">
          <span>Content</span>
          <select v-model="kindFilter" aria-label="Filter by content type">
            <option value="all">All content</option>
            <option value="disease">Diseases</option>
            <option value="topic">Health topics</option>
          </select>
        </label>
        <label class="ncd-filter-select">
          <span>Category</span>
          <select v-model="categoryFilter" aria-label="Filter by disease or topic category">
            <option value="all">All categories</option>
            <optgroup label="Diseases">
              <option v-for="category in activeDiseaseCategories" :key="category.id" :value="String(category.id)">{{ category.name }}</option>
            </optgroup>
            <optgroup label="Health topics">
              <option v-for="category in activeTopicCategories" :key="category.id" :value="String(category.id)">{{ category.name }}</option>
            </optgroup>
          </select>
        </label>
        <label class="ncd-filter-select">
          <span>Focus</span>
          <select v-model="topicFilter" aria-label="Filter by information focus">
            <option value="all">All topics</option>
            <option value="prevention">Prevention</option>
            <option value="symptoms">Symptoms</option>
            <option value="treatment">Treatment</option>
            <option value="lifestyle">Lifestyle</option>
            <option value="screening">Screening</option>
            <option value="monitoring">Monitoring</option>
          </select>
        </label>
        <button v-if="hasActiveFilters" class="ncd-clear-button" type="button" @click="clearFilters"><X :size="15" />Clear</button>
      </section>

      <section v-if="hasActiveFilters" id="ncd-library" class="ncd-results-section">
        <div class="ncd-section-title">
          <div><p class="eyebrow">SEARCH RESULTS</p><h2>{{ filteredArticles.length }} matching {{ filteredArticles.length === 1 ? 'result' : 'results' }}</h2></div>
          <span v-if="search" class="ncd-results-query">for “{{ search }}”</span>
        </div>
        <div v-if="!filteredArticles.length" class="ncd-info-empty">
          <Search :size="28" /><strong>No matching health information</strong>
          <span>Try another keyword or clear the selected filters.</span>
          <button class="ncd-text-button" type="button" @click="clearFilters">Clear search and filters</button>
        </div>
        <div v-else class="ncd-article-grid">
          <button v-for="article in filteredArticles" :key="article.id" type="button" class="ncd-article-card" @click="openArticle(article)">
            <span class="ncd-card-art">
              <img v-if="articleHasImage(article)" :src="article.image_url ?? ''" :alt="`Illustration for ${article.title}`" @error.stop="handleImageError(article.id)">
              <component v-else :is="iconForArticle(article)" :size="34" :stroke-width="1.6" />
              <span class="ncd-card-kind">{{ article.content_type === 'disease' ? 'Disease guide' : 'Health topic' }}</span>
            </span>
            <span class="ncd-card-body">
              <span class="ncd-card-category">{{ article.category?.name ?? 'Health information' }}</span>
              <strong>{{ article.title }}</strong>
              <span class="ncd-card-summary">{{ article.summary }}</span>
              <span class="ncd-card-read">Read information <ArrowRight :size="14" /></span>
            </span>
          </button>
        </div>
      </section>

      <template v-else>
        <section id="ncd-disease-library" class="ncd-topic-section">
          <div class="ncd-section-title">
            <div><p class="eyebrow">EXPLORE BY CONDITION</p><h2>Common NCDs</h2></div>
            <span class="ncd-section-hint">Choose a guide to learn more</span>
          </div>
          <div v-if="!activeDiseaseCategories.length" class="ncd-info-empty compact">
            <span>Disease categories will appear here when available.</span>
          </div>
          <div v-else class="ncd-disease-grid">
            <button v-for="(category, index) in activeDiseaseCategories" :key="category.id" type="button" class="ncd-disease-card" :class="category.slug" @click="viewCategory(category)">
              <span class="ncd-disease-index">0{{ index + 1 }}</span>
              <span class="ncd-disease-icon" :class="category.slug"><component :is="iconForCategory(category)" :size="24" /></span>
              <span class="ncd-disease-copy"><b>{{ category.name }}</b><small>{{ category.description || 'Read an overview, signs, prevention, and care guidance.' }}</small></span>
              <span class="ncd-disease-card-action">Explore guide <ArrowRight :size="15" /></span>
            </button>
          </div>
        </section>

        <section class="ncd-topic-section ncd-prevention-section">
          <div class="ncd-section-title">
            <div><p class="eyebrow">PREVENTION &amp; HEALTHY LIVING</p><h2>Small steps, useful guidance</h2></div>
            <span class="ncd-section-hint">Explore published guides by topic</span>
          </div>
          <div v-if="popularTopics.length" class="ncd-popular-grid">
            <button v-for="item in popularTopics" :key="item.category.id" type="button" class="ncd-popular-topic" @click="selectPopularTopic(item.category)">
              <span><component :is="iconForCategory(item.category)" :size="19" /></span>
              <b>{{ item.category.name }}</b>
              <small>{{ item.count }} {{ item.count === 1 ? 'guide' : 'guides' }}</small>
              <span class="ncd-popular-action">Explore topic <ArrowRight :size="13" /></span>
            </button>
          </div>
          <div v-else class="ncd-info-empty compact"><span>Health topics will appear here when available.</span></div>
        </section>

        <section class="ncd-topic-section">
          <div class="ncd-section-title">
            <div><p class="eyebrow">EDITOR’S PICKS</p><h2>Featured health articles</h2></div>
          </div>
          <div v-if="featuredArticles.length" class="ncd-featured-grid">
            <button v-for="article in featuredArticles" :key="article.id" type="button" class="ncd-featured-card" @click="openArticle(article)">
              <span class="ncd-featured-art">
                <img v-if="articleHasImage(article)" :src="article.image_url ?? ''" :alt="`Illustration for ${article.title}`" @error.stop="handleImageError(article.id)">
                <component v-else :is="iconForArticle(article)" :size="42" :stroke-width="1.5" />
              </span>
              <span class="ncd-featured-copy">
                <span class="ncd-card-category">{{ article.category?.name }}</span>
                <strong>{{ article.title }}</strong>
                <small>{{ article.summary }}</small>
                <span class="ncd-card-read">Read article <ArrowRight :size="14" /></span>
              </span>
            </button>
          </div>
          <div v-else class="ncd-info-empty compact"><BookOpen :size="22" /><span>Featured articles will be available here when published.</span></div>
        </section>

        <section class="ncd-topic-section ncd-recent-section">
          <div class="ncd-section-title">
            <div><p class="eyebrow">HEALTH TIPS &amp; NEW LEARNING</p><h2>Recently published guides</h2></div>
          </div>
          <div v-if="!recentArticles.length" class="ncd-info-empty compact">
            <BookOpen :size="22" /><span>Published educational content will appear here.</span>
          </div>
          <div v-else class="ncd-recent-list">
            <button v-for="article in recentArticles" :key="article.id" type="button" class="ncd-recent-card" @click="openArticle(article)">
              <span class="ncd-recent-icon"><component :is="iconForArticle(article)" :size="19" /></span>
              <span class="ncd-recent-copy">
                <span class="ncd-recent-meta"><b>{{ article.category?.name ?? 'Health information' }}</b><time><CalendarDays :size="13" />{{ formatDate(article.published_at) }}</time></span>
                <strong>{{ article.title }}</strong>
                <span>{{ article.summary }}</span>
              </span>
              <span class="ncd-recent-action">Read article <ArrowRight :size="15" /></span>
            </button>
          </div>
        </section>

        <section class="ncd-resources-section" aria-labelledby="ncd-resources-title">
          <div class="ncd-resources-intro">
            <span class="ncd-resources-mark"><BookOpen :size="22" /></span>
            <p class="eyebrow">LEARN FROM TRUSTED SOURCES</p>
            <h2 id="ncd-resources-title">Educational resources</h2>
            <p>These references are linked from published articles in the Information Center.</p>
          </div>
          <div v-if="educationalResources.length" class="ncd-resource-list">
            <a v-for="reference in educationalResources" :key="reference.url" :href="reference.url" target="_blank" rel="noopener noreferrer">
              <span>{{ reference.title }}</span><ExternalLink :size="15" />
            </a>
          </div>
          <p v-else class="ncd-resource-empty">References will appear here as they are added to published articles.</p>
        </section>

        <section class="ncd-closing-section">
          <div class="ncd-closing-icon"><HeartPulse :size="25" /></div>
          <div><p class="eyebrow">HEALTH STARTS WITH GOOD INFORMATION</p><h2>Keep learning. Reach out when you need support.</h2><p>Explore the published guides or connect with local health personnel for community assistance.</p></div>
          <RouterLink :to="contactPath">Contact &amp; Support <ArrowRight :size="16" /></RouterLink>
        </section>
      </template>
    </main>

    <div v-if="articleModalOpen && isAdministrator" class="ncd-modal-backdrop" @click.self="closeArticleForm">
      <section class="ncd-editor-modal" role="dialog" aria-modal="true" aria-labelledby="ncd-editor-title">
        <header class="ncd-modal-header">
          <div><p class="eyebrow">{{ previewMode ? 'ARTICLE PREVIEW' : 'CONTENT MANAGEMENT' }}</p><h2 id="ncd-editor-title">{{ previewMode ? articleForm.title || 'Untitled article' : editingArticle ? 'Edit educational content' : 'Create educational content' }}</h2></div>
          <button class="ncd-icon-button" type="button" aria-label="Close editor" :disabled="saving" @click="closeArticleForm"><X :size="19" /></button>
        </header>

        <div v-if="previewMode" class="ncd-editor-preview">
          <div class="ncd-preview-banner">
            <span>{{ categories.find(category => category.id === articleForm.category_id)?.name ?? 'Health information' }}</span>
            <h1>{{ articleForm.title || 'Untitled article' }}</h1>
            <p>{{ articleForm.introduction || articleForm.summary || 'Introduction preview' }}</p>
          </div>
          <section v-if="articleForm.overview"><h3>Overview</h3><p>{{ articleForm.overview }}</p></section>
          <section v-for="field in [
            { title: 'Signs and symptoms', text: articleForm.symptoms },
            { title: 'Risk factors', text: articleForm.risk_factors },
            { title: 'Possible complications', text: articleForm.complications },
            { title: 'Prevention', text: articleForm.prevention },
            { title: 'Treatment and management', text: articleForm.management },
            { title: 'Monitoring', text: articleForm.monitoring },
            { title: 'When to seek care', text: articleForm.when_to_seek_care },
          ]" :key="field.title" v-show="field.text">
            <h3>{{ field.title }}</h3><ul><li v-for="(line, index) in splitLines(field.text)" :key="index">{{ line }}</li></ul>
          </section>
          <p v-if="articleForm.content">{{ articleForm.content }}</p>
          <section v-if="articleForm.source_references"><h3>Sources</h3><p class="ncd-preview-refs">{{ articleForm.source_references }}</p></section>
          <p class="ncd-detail-disclaimer"><ShieldCheck :size="15" />Educational information only; this does not replace professional medical advice.</p>
        </div>

        <form v-else class="ncd-editor-form" @submit.prevent="saveArticle">
          <div class="ncd-form-grid">
            <label>Content type
              <select v-model="articleForm.content_type">
                <option value="disease">Disease guide</option>
                <option value="article">Health topic article</option>
              </select>
            </label>
            <label>Category
              <select v-model.number="articleForm.category_id" required>
                <option :value="null" disabled>Choose a category</option>
                <option v-for="category in formCategories" :key="category.id" :value="category.id">{{ category.name }}</option>
              </select>
            </label>
            <label class="full">Title<input v-model.trim="articleForm.title" maxlength="200" required></label>
            <label>URL slug<input v-model.trim="articleForm.slug" maxlength="200" placeholder="Generated from title if blank"></label>
            <label>Short summary<input v-model.trim="articleForm.summary" maxlength="500" placeholder="Shown on the information cards"></label>
            <label class="full">Introduction<textarea v-model.trim="articleForm.introduction" rows="2" maxlength="1200"></textarea></label>
            <label class="full">Overview<textarea v-model.trim="articleForm.overview" rows="4" maxlength="5000" required></textarea></label>
            <label v-if="articleForm.content_type === 'disease'" class="full">Types<textarea v-model.trim="articleForm.disease_types" rows="2" maxlength="2000"></textarea></label>
            <label>Signs and symptoms<textarea v-model.trim="articleForm.symptoms" rows="4" placeholder="One point per line"></textarea></label>
            <label>Causes and risk factors<textarea v-model.trim="articleForm.risk_factors" rows="4" placeholder="One point per line"></textarea></label>
            <label>Possible complications<textarea v-model.trim="articleForm.complications" rows="3" placeholder="One point per line"></textarea></label>
            <label>Prevention<textarea v-model.trim="articleForm.prevention" rows="4" placeholder="One practical point per line"></textarea></label>
            <label>Treatment and management<textarea v-model.trim="articleForm.management" rows="4" placeholder="One point per line"></textarea></label>
            <label>Monitoring and maintenance<textarea v-model.trim="articleForm.monitoring" rows="3" placeholder="One point per line"></textarea></label>
            <label class="full">When to seek medical attention<textarea v-model.trim="articleForm.when_to_seek_care" rows="3" placeholder="Use clear, general safety guidance"></textarea></label>
            <label class="full">Additional article text<textarea v-model.trim="articleForm.content" rows="4" maxlength="20000"></textarea></label>
            <label class="full">Search topics<input v-model.trim="articleForm.topic_tags" placeholder="prevention, symptoms, treatment, lifestyle"></label>
            <label class="full">References<textarea v-model.trim="articleForm.source_references" rows="3" placeholder="One per line: Organization and page title | https://source.example"></textarea></label>
            <div class="ncd-image-editor full">
              <div><strong>Article image</strong><small>JPG, PNG, or WebP · maximum 5 MB. Images are stored privately in Supabase.</small></div>
              <div class="ncd-image-preview">
                <img v-if="imagePreviewUrl" :src="imagePreviewUrl" alt="Article image preview">
                <div v-else class="ncd-image-placeholder"><ImagePlus :size="23" /><span>Image preview</span></div>
                <div class="ncd-image-actions">
                  <label class="secondary-button ncd-info-action ncd-upload-label"><Upload :size="14" />Choose image<input type="file" accept="image/jpeg,image/png,image/webp" @change="handleImageSelect"></label>
                  <button v-if="imagePreviewUrl" class="ncd-text-button danger-text" type="button" @click="removeCurrentImage = true; selectedImage = null; revokeLocalImagePreview()">Remove image</button>
                </div>
              </div>
            </div>
            <div class="ncd-publish-options full">
              <label class="ncd-checkbox"><input v-model="articleForm.is_featured" type="checkbox"><span><b>Feature this article</b><small>Show it in the featured learning section.</small></span></label>
              <label class="ncd-checkbox"><input v-model="articleForm.is_published" type="checkbox"><span><b>Publish article</b><small>Published, non-archived content is visible to Barangay Nurses.</small></span></label>
            </div>
          </div>
          <p v-if="error" class="error-message" role="alert">{{ error }}</p>
          <footer class="ncd-modal-actions">
            <button class="secondary-button ncd-info-action" type="button" :disabled="saving" @click="previewMode = true"><Eye :size="15" />Preview</button>
            <span></span>
            <button class="secondary-button ncd-info-action" type="button" :disabled="saving" @click="closeArticleForm">Cancel</button>
            <button class="primary-button ncd-info-action" type="submit" :disabled="saving"><Check :size="15" />{{ saving ? 'Saving…' : editingArticle ? 'Save changes' : 'Save article' }}</button>
          </footer>
        </form>

        <footer v-if="previewMode" class="ncd-modal-actions">
          <button class="secondary-button ncd-info-action" type="button" @click="previewMode = false"><ArrowLeft :size="15" />Back to editing</button>
          <span></span>
          <button class="primary-button ncd-info-action" type="button" :disabled="saving" @click="saveArticle"><Check :size="15" />{{ saving ? 'Saving…' : 'Save article' }}</button>
        </footer>
      </section>
    </div>
  </div>
</template>

<style scoped>
.ncd-info{display:grid;gap:18px;padding-bottom:30px;color:#303a43}
.ncd-info-heading{display:flex;align-items:flex-start;justify-content:space-between;gap:18px}
.ncd-info-heading h2{margin:0;color:#292e35;font-size:23px;letter-spacing:-.4px}
.ncd-info-subtitle{margin:7px 0 0;color:#71808d;font-size:12px;line-height:1.6}
.ncd-info-heading-actions{display:flex;align-items:center;gap:8px;flex-shrink:0}
.ncd-info-action{min-height:38px;height:auto;padding:9px 13px;font-size:11px}
.ncd-info-action:disabled{opacity:.55;cursor:not-allowed}
.ncd-info-disclaimer,.ncd-detail-disclaimer{display:flex;align-items:flex-start;gap:9px;padding:12px 14px;border:1px solid #f1d4c7;border-radius:10px;background:#fff8f4;color:#735341;font-size:10px;line-height:1.6}
.ncd-info-disclaimer svg,.ncd-detail-disclaimer svg{flex:none;color:#b84922}
.ncd-info-loading{min-height:230px;display:flex;align-items:center;justify-content:center;gap:12px;color:#71808d;font-size:12px}
.ncd-loading-pulse{display:grid;width:38px;height:38px;place-items:center;border-radius:12px;background:#fff0e8;color:#b84922;animation:ncd-pulse 1.5s ease-in-out infinite}
@keyframes ncd-pulse{50%{transform:scale(1.07);opacity:.72}}
.ncd-info-hero{position:relative;display:grid;grid-template-columns:1.2fr .8fr;min-height:280px;overflow:hidden;border:1px solid #f0d7ca;border-radius:20px;background:linear-gradient(112deg,#fff8f3 0%,#fff5ee 50%,#fde7df 100%);box-shadow:0 12px 30px rgba(89,41,26,.06)}
.ncd-hero-copy{position:relative;z-index:1;align-self:center;padding:35px 42px}
.ncd-hero-kicker{display:inline-flex;align-items:center;gap:7px;color:#9b4726;font-size:10px;font-weight:700;letter-spacing:.7px;text-transform:uppercase}
.ncd-info-hero h1{margin:16px 0 12px;color:#57252b;font-size:clamp(28px,3vw,40px);line-height:1.15;letter-spacing:-1px}
.ncd-info-hero h1 em{color:#bd4d21;font-style:normal}
.ncd-hero-copy>p{max-width:475px;margin:0;color:#785d59;font-size:12px;line-height:1.8}
.ncd-hero-link{display:inline-flex;align-items:center;gap:8px;margin-top:22px;color:#9d3e1d;font-size:11px;font-weight:700;text-decoration:none}
.ncd-hero-link:hover{gap:12px}
.ncd-hero-illustration{position:relative;display:grid;place-items:center;min-height:240px;color:#a84133}
.ncd-hero-orbit{position:absolute;border:1px solid rgba(173,72,48,.15);border-radius:50%;transform:rotate(-25deg)}
.orbit-one{width:260px;height:185px}
.orbit-two{width:200px;height:145px}
.ncd-hero-heart{position:relative;z-index:1;display:grid;width:132px;height:132px;place-items:center;border:1px solid rgba(255,255,255,.9);border-radius:38px;background:linear-gradient(145deg,#fff,#fff0ea);color:#bf3d3b;box-shadow:0 18px 40px rgba(147,50,45,.17);transform:rotate(-7deg)}
.ncd-hero-medical-card{position:absolute;right:4%;bottom:23px;display:flex;align-items:center;gap:10px;padding:11px 14px;border:1px solid rgba(255,255,255,.9);border-radius:12px;background:rgba(255,255,255,.9);color:#a44925;box-shadow:0 10px 24px rgba(99,47,38,.1)}
.ncd-hero-medical-card span{display:grid;gap:3px}
.ncd-hero-medical-card b{color:#46353a;font-size:9px}
.ncd-hero-medical-card small{color:#7d7776;font-size:8px}
.ncd-hero-leaf{position:absolute;top:24px;right:20%;display:grid;width:48px;height:48px;place-items:center;border-radius:16px;background:#fff;color:#b65b2b;box-shadow:0 8px 18px rgba(99,47,38,.1);transform:rotate(8deg)}
.ncd-search-panel{display:grid;grid-template-columns:minmax(220px,1fr) repeat(3,minmax(130px,165px)) auto;align-items:end;gap:10px;padding:13px;border:1px solid #e8e2dd;border-radius:14px;background:#fff;box-shadow:0 6px 20px rgba(45,55,65,.04)}
.ncd-main-search{display:flex;align-items:center;gap:10px;min-height:42px;padding:0 12px;border:1px solid #e6e3df;border-radius:9px;color:#9a6b60}
.ncd-main-search:focus-within{border-color:#d6825d;box-shadow:0 0 0 3px rgba(190,76,37,.08)}
.ncd-main-search input{width:100%;height:40px;border:0;background:transparent;color:#333;font-size:11px;outline:none}
.ncd-filter-select{display:grid;gap:5px;color:#7a7470;font-size:9px;font-weight:600}
.ncd-filter-select select{width:100%;height:42px;padding:0 9px;border:1px solid #e6e3df;border-radius:9px;background:#fff;color:#3e4449;font-size:10px}
.ncd-clear-button{display:inline-flex;align-items:center;justify-content:center;gap:4px;min-height:38px;padding:0 7px;border:0;background:transparent;color:#a94430;font-size:10px;font-weight:600}
.ncd-topic-section,.ncd-results-section{display:grid;gap:13px}
.ncd-section-title{display:flex;align-items:flex-end;justify-content:space-between;gap:14px}
.ncd-section-title h2{margin:3px 0 0;color:#303740;font-size:19px;letter-spacing:-.3px}
.ncd-section-title .eyebrow{margin-bottom:4px}
.ncd-section-hint,.ncd-results-query{color:#87929c;font-size:10px}
.ncd-disease-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:11px}
.ncd-disease-card{display:flex;align-items:center;gap:12px;min-height:98px;padding:15px;text-align:left;border:1px solid #e8e3df;border-radius:13px;background:#fff;box-shadow:0 5px 16px rgba(45,55,65,.035);transition:transform .16s ease,border-color .16s ease,box-shadow .16s ease}
.ncd-disease-card:hover,.ncd-article-card:hover,.ncd-featured-card:hover,.ncd-recent-card:hover{transform:translateY(-2px);border-color:#e4b7a4;box-shadow:0 10px 22px rgba(83,48,37,.08)}
.ncd-disease-icon{display:grid;flex:none;width:46px;height:46px;place-items:center;border-radius:14px;background:#fff0e9;color:#ae442b}
.ncd-disease-icon.diabetes{background:#eaf7f8;color:#1d737b}
.ncd-disease-icon.heart-disease{background:#ffeded;color:#b34043}
.ncd-disease-icon.kidney-disease{background:#eef1fb;color:#4b61a0}
.ncd-disease-icon.cancer{background:#f8edf7;color:#9a4c88}
.ncd-disease-copy{display:grid;gap:5px;min-width:0}
.ncd-disease-copy b{color:#353a40;font-size:12px}
.ncd-disease-copy small{color:#7d8790;font-size:9px;line-height:1.5}
.ncd-disease-arrow{margin-left:auto;color:#b47a68}
.ncd-popular-grid{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));gap:9px}
.ncd-popular-topic{display:grid;justify-items:start;gap:8px;min-height:100px;padding:13px;border:1px solid #e9e3de;border-radius:12px;background:#fff;text-align:left}
.ncd-popular-topic>span:first-child{display:grid;width:34px;height:34px;place-items:center;border-radius:11px;background:#fff0e8;color:#ad4a2d}
.ncd-popular-topic b{color:#46434a;font-size:9px;line-height:1.4}
.ncd-popular-topic small{color:#93999e;font-size:8px}
.ncd-article-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:13px}
.ncd-article-card,.ncd-featured-card,.ncd-recent-card{overflow:hidden;padding:0;text-align:left;border:1px solid #e9e3de;border-radius:14px;background:#fff;box-shadow:0 5px 16px rgba(45,55,65,.035);transition:transform .16s ease,border-color .16s ease,box-shadow .16s ease}
.ncd-card-art{position:relative;display:grid;min-height:125px;place-items:center;overflow:hidden;background:linear-gradient(135deg,#fff1e9,#f8e6e3);color:#b04a31}
.ncd-card-art img,.ncd-featured-art img{width:100%;height:100%;position:absolute;inset:0;object-fit:cover}
.ncd-card-kind{position:absolute;right:9px;top:9px;padding:5px 8px;border:1px solid rgba(255,255,255,.7);border-radius:20px;background:rgba(255,255,255,.88);color:#7e473d;font-size:8px;font-weight:700}
.ncd-card-body{display:grid;gap:8px;padding:15px}
.ncd-card-category{color:#a84b2a;font-size:8px;font-weight:700;letter-spacing:.6px;text-transform:uppercase}
.ncd-card-body strong,.ncd-featured-copy strong{color:#373a40;font-size:13px;line-height:1.4}
.ncd-card-summary{display:-webkit-box;overflow:hidden;color:#77818b;font-size:10px;line-height:1.65;-webkit-box-orient:vertical;-webkit-line-clamp:3}
.ncd-card-read{display:inline-flex;align-items:center;gap:6px;margin-top:4px;color:#a5462b;font-size:9px;font-weight:700}
.ncd-featured-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}
.ncd-featured-card{display:grid;grid-template-columns:95px minmax(0,1fr);min-height:140px}
.ncd-featured-art{position:relative;display:grid;place-items:center;overflow:hidden;background:linear-gradient(145deg,#fff0e7,#fae3e3);color:#b04735}
.ncd-featured-copy{display:grid;align-content:center;gap:7px;padding:13px}
.ncd-featured-copy small{display:-webkit-box;overflow:hidden;color:#77818b;font-size:9px;line-height:1.5;-webkit-box-orient:vertical;-webkit-line-clamp:3}
.ncd-featured-copy .ncd-card-read{margin-top:0}
.ncd-recent-list{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}
.ncd-recent-card{display:flex;align-items:center;gap:11px;padding:12px}
.ncd-recent-icon{display:grid;flex:none;width:39px;height:39px;place-items:center;border-radius:12px;background:#fff0e9;color:#ae472d}
.ncd-recent-copy{display:grid;gap:4px;min-width:0;flex:1}
.ncd-recent-copy small{color:#9a766c;font-size:8px}
.ncd-recent-copy b{overflow:hidden;color:#3b4046;font-size:10px;text-overflow:ellipsis;white-space:nowrap}
.ncd-recent-copy span{display:-webkit-box;overflow:hidden;color:#818991;font-size:9px;line-height:1.45;-webkit-box-orient:vertical;-webkit-line-clamp:2}
.ncd-recent-card>svg{flex:none;color:#b7816c}
.ncd-info-empty{display:grid;justify-items:center;gap:9px;padding:38px 20px;border:1px dashed #e2d8d1;border-radius:14px;background:#fff;color:#8b9298;text-align:center}
.ncd-info-empty>svg{color:#b75a3b}
.ncd-info-empty strong{color:#444b52;font-size:12px}
.ncd-info-empty span{font-size:10px}
.ncd-info-empty.compact{display:flex;justify-content:center;padding:18px;font-size:10px}
.ncd-info-empty .ncd-text-button{margin-top:4px}
.ncd-article-detail{display:grid;gap:16px}
.ncd-back-button{display:inline-flex;align-items:center;gap:7px;justify-self:start;padding:7px 0;border:0;background:transparent;color:#a5462b;font-size:10px;font-weight:700}
.ncd-detail-hero{position:relative;display:grid;grid-template-columns:1fr 250px;min-height:238px;overflow:hidden;border:1px solid #eed9ce;border-radius:18px;background:linear-gradient(112deg,#fff8f3,#fff0e8 70%,#f9dfdc)}
.ncd-detail-hero-copy{position:relative;z-index:1;align-self:center;padding:28px 34px}
.ncd-category-pill{display:inline-flex;padding:6px 9px;border:1px solid #f1d2c2;border-radius:20px;background:rgba(255,255,255,.65);color:#a2472c;font-size:9px;font-weight:700}
.ncd-detail-hero h1{margin:13px 0 8px;color:#51262c;font-size:28px;letter-spacing:-.6px}
.ncd-detail-hero-copy>p{max-width:650px;margin:0;color:#765d58;font-size:11px;line-height:1.8}
.ncd-article-dates{display:flex;flex-wrap:wrap;gap:13px;margin-top:16px;color:#8a746e;font-size:9px}
.ncd-article-dates span{display:inline-flex;align-items:center;gap:5px}
.ncd-article-dates svg{color:#ad5535}
.ncd-detail-art{position:relative;display:grid;place-items:center;color:#b34a39}
.ncd-art-ring{position:absolute;width:185px;height:135px;border:1px solid rgba(166,73,53,.17);border-radius:50%;transform:rotate(-25deg)}
.ncd-detail-art>span{position:relative;display:grid;width:108px;height:108px;place-items:center;border:1px solid rgba(255,255,255,.8);border-radius:32px;background:rgba(255,255,255,.65);box-shadow:0 12px 28px rgba(99,47,38,.1);transform:rotate(5deg)}
.ncd-art-pulse{position:absolute;right:19%;bottom:25%;padding:5px;border:1px solid white;border-radius:11px;background:white;color:#bd4a3e}
.ncd-detail-layout{display:grid;grid-template-columns:minmax(0,1fr) 260px;align-items:start;gap:17px}
.ncd-detail-main{display:grid;gap:12px;min-width:0}
.ncd-detail-image{height:250px;overflow:hidden;margin:0;border:1px solid #e8e2dd;border-radius:14px;background:#fff4ed}
.ncd-detail-image img{width:100%;height:100%;object-fit:cover}
.ncd-detail-section,.ncd-reference-section{padding:18px 20px;border:1px solid #e9e3de;border-radius:13px;background:#fff;box-shadow:0 5px 16px rgba(45,55,65,.025)}
.ncd-detail-section h2,.ncd-reference-section h2{display:flex;align-items:center;gap:9px;margin:0 0 12px;color:#3b4148;font-size:13px}
.ncd-detail-section h2 svg,.ncd-reference-section h2 svg{color:#b54c2f}
.ncd-detail-section p,.ncd-detail-section li,.ncd-reference-section p,.ncd-reference-section li{color:#67727c;font-size:10px;line-height:1.8}
.ncd-detail-section p{margin:0;white-space:pre-line}
.ncd-detail-section ul,.ncd-reference-section ul{display:grid;gap:7px;margin:0;padding-left:17px}
.ncd-detail-section li::marker{color:#bc603e}
.ncd-urgent-section{border-color:#f0d5c9;background:#fffaf7}
.ncd-urgent-section h2{color:#9c412e}
.ncd-long-copy{white-space:pre-wrap!important}
.ncd-reference-section a{display:inline-flex;align-items:center;gap:6px;color:#a4462b;text-decoration:none}
.ncd-reference-section a:hover{text-decoration:underline}
.ncd-detail-aside{display:grid;gap:12px}
.ncd-aside-card,.ncd-aside-note{padding:16px;border:1px solid #e9e3de;border-radius:13px;background:#fff}
.ncd-aside-card h3{margin:4px 0 13px;color:#394047;font-size:13px}
.ncd-related-link{display:flex;align-items:center;gap:9px;width:100%;padding:10px 0;border:0;border-top:1px solid #f0ece8;background:transparent;text-align:left}
.ncd-related-link>span:first-child{display:grid;flex:none;width:31px;height:31px;place-items:center;border-radius:10px;background:#fff0e8;color:#ac4c31}
.ncd-related-link>span:nth-child(2){display:grid;gap:3px;flex:1}
.ncd-related-link b{color:#485058;font-size:9px}
.ncd-related-link small{color:#8e969c;font-size:8px}
.ncd-related-link>svg{color:#b7806d}
.ncd-aside-empty{color:#8b9298;font-size:9px;line-height:1.6}
.ncd-aside-note{display:grid;justify-items:start;gap:7px;background:#fff8f2;color:#8f4a31}
.ncd-aside-note strong{color:#513b36;font-size:10px}
.ncd-aside-note p{margin:0;color:#806e68;font-size:9px;line-height:1.6}
.ncd-not-found .ncd-info-action{margin-top:7px}
.ncd-manager{display:grid;gap:14px}
.ncd-manager-top{display:flex;align-items:center;justify-content:space-between;gap:16px;padding:20px 22px;border:1px solid #eadbd2;border-radius:14px;background:linear-gradient(105deg,#fff8f3,#fff 70%)}
.ncd-manager-top h3{margin:3px 0 5px;color:#343a41;font-size:17px}
.ncd-manager-top p:not(.eyebrow){margin:0;color:#79838c;font-size:10px}
.ncd-manager-tabs{display:flex;gap:6px;padding:5px;border:1px solid #e9e3de;border-radius:11px;background:#f8f6f4}
.ncd-manager-tabs button{display:inline-flex;align-items:center;gap:7px;padding:9px 12px;border:0;border-radius:8px;background:transparent;color:#6d777e;font-size:10px;font-weight:600}
.ncd-manager-tabs button.active{background:#fff;color:#9f4227;box-shadow:0 2px 8px rgba(49,39,34,.08)}
.ncd-manager-tabs button span{display:grid;min-width:19px;height:19px;place-items:center;padding:0 5px;border-radius:10px;background:#f5ece7;color:#895543;font-size:8px}
.ncd-manager-panel{overflow:hidden;border:1px solid #e9e3de;border-radius:13px;background:#fff}
.ncd-manager-toolbar{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:13px 15px;border-bottom:1px solid #eee9e5}
.ncd-search-box{display:flex;align-items:center;gap:8px;min-width:min(360px,100%);height:37px;padding:0 10px;border:1px solid #e9e3de;border-radius:8px;color:#9a6b60}
.ncd-search-box input{width:100%;border:0;background:transparent;color:#333;font-size:10px;outline:none}
.ncd-manager-count{color:#8a9298;font-size:9px}
.ncd-manager-table-wrap{overflow:auto}
.ncd-manager-table{width:100%;border-collapse:collapse;min-width:760px}
.ncd-manager-table th{padding:11px 12px;background:#fbf8f6;color:#78828a;font-size:8px;letter-spacing:.5px;text-align:left;text-transform:uppercase}
.ncd-manager-table td{padding:11px 12px;border-top:1px solid #f0ece8;color:#59636a;font-size:9px;vertical-align:middle}
.ncd-manager-title{display:grid;gap:4px}
.ncd-manager-title strong{color:#384149;font-size:10px}
.ncd-manager-title small{color:#92999e;font-size:8px}
.ncd-status-tag{display:inline-flex;padding:5px 7px;border-radius:20px;background:#fff3dd;color:#946019;font-size:8px;font-weight:700}
.ncd-status-tag.published{background:#e9f6ec;color:#367348}
.ncd-status-tag.archived{background:#f1eeee;color:#777}
.ncd-featured-label{display:block;margin-top:4px;color:#ae592d;font-size:8px}
.ncd-row-actions{display:flex;align-items:center;gap:4px}
.ncd-icon-button{display:grid;flex:none;width:30px;height:30px;place-items:center;border:1px solid #e9e3de;border-radius:8px;background:#fff;color:#727e86}
.ncd-icon-button:hover{border-color:#e0b5a2;color:#a7462b}
.ncd-icon-button.danger:hover{border-color:#e9bdb8;background:#fff4f3;color:#b53f38}
.ncd-icon-button:disabled{opacity:.45;cursor:not-allowed}
.ncd-category-manager{display:grid;grid-template-columns:minmax(260px,.78fr) minmax(0,1.22fr)}
.ncd-category-form{padding:18px;border-right:1px solid #eee9e5}
.ncd-section-title h4{margin:4px 0;color:#394149;font-size:13px}
.ncd-text-button{padding:5px 0;border:0;background:transparent;color:#a4482c;font-size:9px;font-weight:600}
.ncd-category-fields,.ncd-form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
.ncd-category-fields{margin:13px 0}
.ncd-category-fields label,.ncd-form-grid>label{display:grid;gap:6px;color:#535d64;font-size:9px;font-weight:600}
.ncd-category-fields input,.ncd-category-fields select,.ncd-category-fields textarea,.ncd-form-grid input,.ncd-form-grid select,.ncd-form-grid textarea{width:100%;min-height:36px;padding:8px 9px;border:1px solid #e4dfda;border-radius:8px;background:#fff;color:#333;font-size:10px;outline:none}
.ncd-category-fields textarea,.ncd-form-grid textarea{resize:vertical;line-height:1.6}
.ncd-category-fields input:focus,.ncd-category-fields select:focus,.ncd-category-fields textarea:focus,.ncd-form-grid input:focus,.ncd-form-grid select:focus,.ncd-form-grid textarea:focus{border-color:#d6815e;box-shadow:0 0 0 3px rgba(190,76,37,.07)}
.ncd-category-fields .full,.ncd-form-grid .full{grid-column:1/-1}
.ncd-category-list{display:grid;align-content:start;padding:9px 16px}
.ncd-category-row{display:flex;align-items:center;gap:10px;padding:11px 0;border-bottom:1px solid #f0ece8}
.ncd-category-row:last-child{border-bottom:0}
.ncd-category-icon{display:grid;flex:none;width:36px;height:36px;place-items:center;border-radius:11px;background:#fff0e8;color:#ac4a2d}
.ncd-category-copy{display:grid;gap:4px;flex:1}
.ncd-category-copy strong{color:#414950;font-size:10px}
.ncd-category-copy small{color:#8a9298;font-size:8px}
.danger-text{color:#a83c31}
.ncd-modal-backdrop{position:fixed;z-index:80;inset:0;display:grid;place-items:center;padding:18px;background:rgba(26,31,37,.55);backdrop-filter:blur(3px)}
.ncd-editor-modal{display:flex;flex-direction:column;width:min(900px,100%);max-height:94vh;overflow:hidden;border:1px solid #e7ddd6;border-radius:16px;background:#fff;box-shadow:0 24px 70px rgba(17,25,32,.28)}
.ncd-modal-header{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:17px 20px;border-bottom:1px solid #eee9e5}
.ncd-modal-header h2{margin:3px 0;color:#3a4046;font-size:16px}
.ncd-editor-form,.ncd-editor-preview{overflow:auto;padding:18px 20px}
.ncd-form-grid{gap:13px}
.ncd-image-editor{display:grid;gap:10px;padding:14px;border:1px solid #e9e3de;border-radius:11px;background:#fbf9f7}
.ncd-image-editor>div:first-child{display:grid;gap:4px}
.ncd-image-editor strong{color:#465058;font-size:10px}
.ncd-image-editor small{color:#879098;font-size:8px}
.ncd-image-preview{display:flex;align-items:center;gap:13px}
.ncd-image-preview>img,.ncd-image-placeholder{width:128px;height:82px;object-fit:cover;border:1px solid #e5ddd7;border-radius:8px}
.ncd-image-placeholder{display:grid;place-content:center;justify-items:center;gap:5px;background:#fff;color:#9b8176;font-size:8px}
.ncd-image-actions{display:flex;align-items:center;gap:12px}
.ncd-upload-label{position:relative;overflow:hidden}
.ncd-upload-label input{position:absolute;width:1px;height:1px;opacity:0}
.ncd-publish-options{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.ncd-checkbox{display:flex;align-items:flex-start;gap:9px;padding:11px;border:1px solid #e9e3de;border-radius:9px;background:#fff}
.ncd-checkbox input{margin-top:2px;accent-color:#b4482d}
.ncd-checkbox span{display:grid;gap:4px}
.ncd-checkbox b{color:#47515a;font-size:9px}
.ncd-checkbox small{color:#8c949a;font-size:8px;line-height:1.5}
.ncd-modal-actions{display:flex;align-items:center;gap:8px;padding:13px 20px;border-top:1px solid #eee9e5;background:#fff}
.ncd-modal-actions>span{flex:1}
.ncd-editor-preview{display:grid;gap:16px}
.ncd-preview-banner{padding:20px;border-radius:12px;background:linear-gradient(110deg,#fff5ef,#fce7df)}
.ncd-preview-banner>span{color:#a64b2d;font-size:9px;font-weight:700;text-transform:uppercase}
.ncd-preview-banner h1{margin:9px 0;color:#58272d;font-size:22px}
.ncd-preview-banner p,.ncd-editor-preview>section p,.ncd-editor-preview>p{color:#6e777e;font-size:10px;line-height:1.75;white-space:pre-line}
.ncd-editor-preview h3{color:#3c454c;font-size:12px}
.ncd-editor-preview ul{display:grid;gap:6px;padding-left:18px;color:#6e777e;font-size:10px;line-height:1.65}
.ncd-preview-refs{white-space:pre-wrap}

:global(:is(.app-shell, .public-site).dark-mode .ncd-info-heading h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-section-title h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-top h3),
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-card h3),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section h2){color:#e7edf3}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-subtitle),
:global(:is(.app-shell, .public-site).dark-mode .ncd-section-hint),
:global(:is(.app-shell, .public-site).dark-mode .ncd-results-query){color:#a8b4bf}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero){border-color:#563b38;background:linear-gradient(112deg,#2c2528,#30282a 50%,#352b30)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero h1){color:#ffe2d6}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero h1 em){color:#ffb084}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-copy>p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-kicker){color:#d7b6aa}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-link){color:#ffb084}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-medical-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-leaf){border-color:#4e4548;background:#252c33}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-medical-card b){color:#e4e9ef}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-medical-card small){color:#acb7c1}
:global(:is(.app-shell, .public-site).dark-mode .ncd-search-panel),
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic),
:global(:is(.app-shell, .public-site).dark-mode .ncd-article-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section),
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-note),
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-panel),
:global(:is(.app-shell, .public-site).dark-mode .ncd-editor-modal){border-color:#354350;background:#18232d;color:#dce5ec}
:global(:is(.app-shell, .public-site).dark-mode .ncd-main-search),
:global(:is(.app-shell, .public-site).dark-mode .ncd-filter-select select),
:global(:is(.app-shell, .public-site).dark-mode .ncd-search-box),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-fields input),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-fields select),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-fields textarea),
:global(:is(.app-shell, .public-site).dark-mode .ncd-form-grid input),
:global(:is(.app-shell, .public-site).dark-mode .ncd-form-grid select),
:global(:is(.app-shell, .public-site).dark-mode .ncd-form-grid textarea){border-color:#435363;background:#202e3a;color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .ncd-main-search input),
:global(:is(.app-shell, .public-site).dark-mode .ncd-search-box input){color:#e3eaf0}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-copy b),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic b),
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-body strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-copy strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-copy b),
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-title strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-copy strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section li),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section li){color:#c2ced8}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-copy small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-summary),
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-copy small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-copy span),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-copy small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-table td),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-copy small){color:#a2b0bc}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-top){border-color:#4b3b37;background:linear-gradient(105deg,#28252a,#18232d 72%)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-top p:not(.eyebrow)){color:#a8b4bf}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-tabs){border-color:#354350;background:#202c37}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-tabs button){color:#b2bec8}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-tabs button.active){background:#354554;color:#ffc09c}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-tabs button span){background:#263746;color:#e8c1aa}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-table th){background:#202c37;color:#b2bec8}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-table td),
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-row),
:global(:is(.app-shell, .public-site).dark-mode .ncd-related-link){border-color:#354350}
:global(:is(.app-shell, .public-site).dark-mode .ncd-status-tag){background:#493b2c;color:#f1c982}
:global(:is(.app-shell, .public-site).dark-mode .ncd-status-tag.published){background:#203d33;color:#8ed2a4}
:global(:is(.app-shell, .public-site).dark-mode .ncd-status-tag.archived){background:#313943;color:#bac2ca}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-empty){border-color:#445361;background:#1a2530;color:#a7b3bd}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-empty strong){color:#e0e8ee}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-disclaimer),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-disclaimer){border-color:#59433a;background:#302822;color:#e4c4ae}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-hero){border-color:#51403d;background:linear-gradient(112deg,#2b2529,#302a2d 70%,#362b31)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-hero h1){color:#ffe2d6}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-hero-copy>p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-article-dates){color:#c1a8a0}
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-pill){border-color:#57423c;background:#302a2d;color:#ffc09c}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-art>span){border-color:#52606b;background:#202c37}
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-note){background:#302822}
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-note strong){color:#f1d0bb}
:global(:is(.app-shell, .public-site).dark-mode .ncd-aside-note p){color:#c3aa9a}
:global(:is(.app-shell, .public-site).dark-mode .ncd-manager-table td){background:#18232d}
:global(:is(.app-shell, .public-site).dark-mode .ncd-category-form){border-color:#354350}
:global(:is(.app-shell, .public-site).dark-mode .ncd-image-editor),
:global(:is(.app-shell, .public-site).dark-mode .ncd-checkbox){border-color:#354350;background:#202c37}
:global(:is(.app-shell, .public-site).dark-mode .ncd-image-editor strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-checkbox b){color:#dce5ec}
:global(:is(.app-shell, .public-site).dark-mode .ncd-image-editor small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-checkbox small){color:#a8b4bf}
:global(:is(.app-shell, .public-site).dark-mode .ncd-image-placeholder){border-color:#435363;background:#202e3a;color:#b5a297}
:global(:is(.app-shell, .public-site).dark-mode .ncd-modal-header),
:global(:is(.app-shell, .public-site).dark-mode .ncd-modal-actions){border-color:#354350;background:#18232d}
:global(:is(.app-shell, .public-site).dark-mode .ncd-modal-header h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-editor-preview h3){color:#e6edf2}
:global(:is(.app-shell, .public-site).dark-mode .ncd-editor-preview p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-editor-preview li){color:#c2ced8}
:global(:is(.app-shell, .public-site).dark-mode .ncd-preview-banner){background:linear-gradient(110deg,#30272b,#352a30)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-heart){border-color:#4e3d42;background:linear-gradient(145deg,#332227,#241c24);color:#f3a8ab;box-shadow:0 18px 40px rgba(0,0,0,.3)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-icon){background:#382622;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-icon.diabetes){background:#1b363a;color:#80dce3}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-icon.heart-disease){background:#3a2226;color:#ffadb1}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-icon.kidney-disease){background:#212c46;color:#a8c1f7}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-icon.cancer){background:#362438;color:#e5a8de}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-arrow){color:#e0a393}
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic>span){background:#382622;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic small){color:#a8b4bf}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-art){background:linear-gradient(135deg,#2c2329,#232934);color:#f0a896}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-kind){border-color:#465362;background:rgba(24,35,45,.92);color:#f0c7b4}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-category),
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-read){color:#ffb084}
:global(:is(.app-shell, .public-site).dark-mode .ncd-clear-button){color:#f2a8a9}
:global(:is(.app-shell, .public-site).dark-mode .ncd-filter-select){color:#b8c4cf}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-icon.risk){background:#3a2226;color:#ffadb1}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-icon.habits){background:#3a2a20;color:#ffb484}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-icon.detection){background:#212c46;color:#a8c1f7}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-icon.care){background:#1e3528;color:#93e5ad}
:global(:is(.app-shell, .public-site).dark-mode .ncd-preview-banner h1){color:#ffe1d5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-preview-banner>span){color:#ffc09c}

@media(max-width:1000px){
  .ncd-search-panel{grid-template-columns:minmax(200px,1fr) repeat(2,minmax(130px,1fr))}
  .ncd-clear-button{justify-self:start}
  .ncd-popular-grid{grid-template-columns:repeat(3,minmax(0,1fr))}
  .ncd-disease-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-category-manager{grid-template-columns:1fr}
  .ncd-category-form{border-right:0;border-bottom:1px solid #eee9e5}
  :global(:is(.app-shell, .public-site).dark-mode .ncd-category-form){border-color:#354350}
}
@media(max-width:700px){
  .ncd-info-heading{flex-direction:column}
  .ncd-info-heading-actions{width:100%;justify-content:flex-start}
  .ncd-info .ncd-info-heading-actions .ncd-info-action{display:inline-flex}
  .ncd-info-hero{grid-template-columns:1fr;min-height:0}
  .ncd-hero-copy{padding:25px 22px 10px}
  .ncd-hero-illustration{min-height:190px}
  .ncd-hero-medical-card{right:7%;bottom:12px}
  .ncd-search-panel{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-main-search{grid-column:1/-1}
  .ncd-disease-grid,.ncd-article-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-featured-grid{grid-template-columns:1fr}
  .ncd-featured-card{min-height:125px}
  .ncd-detail-layout{grid-template-columns:1fr}
  .ncd-detail-aside{grid-template-columns:1fr 1fr}
  .ncd-detail-hero{grid-template-columns:minmax(0,1fr) 150px}
  .ncd-detail-hero-copy{padding:24px 20px}
  .ncd-detail-hero h1{font-size:23px}
  .ncd-detail-art>span{width:86px;height:86px}
  .ncd-detail-art>span svg{width:56px;height:56px}
}
@media(max-width:520px){
  .ncd-info-heading h2{font-size:20px}
  .ncd-info-heading-actions{flex-wrap:wrap}
  .ncd-info-hero h1{font-size:29px}
  .ncd-search-panel{grid-template-columns:1fr 1fr;gap:8px;padding:10px}
  .ncd-filter-select select{font-size:9px}
  .ncd-disease-grid,.ncd-article-grid,.ncd-recent-list{grid-template-columns:1fr}
  .ncd-disease-card{min-height:82px}
  .ncd-popular-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-section-title{align-items:flex-start;flex-direction:column}
  .ncd-detail-hero{grid-template-columns:1fr}
  .ncd-detail-hero-copy{padding:20px}
  .ncd-detail-art{display:none}
  .ncd-article-dates{gap:8px}
  .ncd-detail-aside{grid-template-columns:1fr}
  .ncd-manager-top{align-items:flex-start;flex-direction:column;padding:17px}
  .ncd-manager-toolbar{align-items:flex-start;flex-direction:column}
  .ncd-search-box{width:100%;min-width:0}
  .ncd-category-fields,.ncd-form-grid{grid-template-columns:1fr}
  .ncd-category-fields .full,.ncd-form-grid .full{grid-column:auto}
  .ncd-publish-options{grid-template-columns:1fr}
  .ncd-image-preview{align-items:flex-start;flex-direction:column}
  .ncd-image-actions{flex-wrap:wrap}
  .ncd-modal-backdrop{padding:8px}
  .ncd-editor-modal{max-height:96vh}
  .ncd-editor-form,.ncd-editor-preview{padding:14px}
  .ncd-modal-header,.ncd-modal-actions{padding:12px 14px}
  .ncd-modal-actions{flex-wrap:wrap}
  .ncd-modal-actions>span{display:none}
}

/* Readable community-facing portal layout */
.ncd-info{gap:24px;color:#30343b;font-size:14px}
.ncd-info-heading h2{color:#51242b;font-size:29px;letter-spacing:-.7px}
.ncd-info-subtitle{max-width:760px;color:#59636d;font-size:14px;line-height:1.75}
.ncd-info-action{min-height:42px;padding:10px 15px;font-size:12px}
.ncd-info-disclaimer,.ncd-detail-disclaimer{padding:14px 16px;font-size:12px;line-height:1.7}
.ncd-info-loading{min-height:280px;color:#5d6872;font-size:14px}
.ncd-info-hero{grid-template-columns:1.25fr .75fr;min-height:300px;border-color:#ead8d4;border-radius:18px;background:linear-gradient(112deg,#fff 0%,#fffaf8 54%,#f9ece9 100%);box-shadow:0 12px 32px rgba(63,35,34,.06)}
.ncd-hero-copy{padding:40px 46px}
.ncd-hero-kicker{color:#812f3b;font-size:11px;letter-spacing:.8px}
.ncd-info-hero h1{margin:18px 0 14px;color:#4e2029;font-size:clamp(34px,3.8vw,46px);letter-spacing:-1.3px}
.ncd-info-hero h1 em{color:#a7353c}
.ncd-hero-copy>p{max-width:520px;color:#5b626b;font-size:15px;line-height:1.8}
.ncd-hero-link{gap:9px;margin-top:24px;color:#8f2f3b;font-size:13px}
.ncd-hero-illustration{min-height:270px;color:#9e3b46}
.ncd-hero-heart{width:148px;height:148px;border-radius:42px;background:linear-gradient(145deg,#fff,#fff1ed);color:#aa3541}
.ncd-hero-medical-card{right:4%;bottom:23px;padding:13px 15px}
.ncd-hero-medical-card b{font-size:11px}
.ncd-hero-medical-card small{color:#5d636a;font-size:10px}
.ncd-hero-leaf{width:52px;height:52px;color:#973d49}
.ncd-search-panel{grid-template-columns:minmax(260px,2fr) repeat(3,minmax(145px,1fr)) auto;gap:12px;padding:16px;border-color:#e4ddda;border-radius:14px;box-shadow:0 6px 20px rgba(40,35,34,.045)}
.ncd-main-search{min-height:48px;gap:11px;border-color:#d9d3d0;color:#873945}
.ncd-main-search input{height:46px;color:#30343b;font-size:13px}
.ncd-filter-select{gap:7px;color:#4f5962;font-size:11px}
.ncd-filter-select select{height:46px;padding:0 11px;border-color:#d9d3d0;color:#343a40;font-size:12px}
.ncd-clear-button{min-height:42px;padding:0 9px;color:#8e3039;font-size:12px}
.ncd-topic-section,.ncd-results-section{gap:20px}
.ncd-section-title h2{margin-top:5px;color:#343941;font-size:24px;letter-spacing:-.45px}
.ncd-section-title .eyebrow{margin-bottom:5px}
.ncd-info .eyebrow{color:#8f3640;font-size:10px;letter-spacing:1.25px}
.ncd-section-hint,.ncd-results-query{color:#5e6972;font-size:12px}
.ncd-disease-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}
.ncd-disease-card{display:grid;grid-template-columns:1fr;grid-template-rows:52px 1fr auto;align-content:stretch;align-items:start;gap:10px;min-height:190px;padding:20px;border-color:#e6dfdc;border-radius:15px;background:#fff;box-shadow:0 7px 20px rgba(45,42,41,.045);transition:transform .18s ease,border-color .18s ease,box-shadow .18s ease}
.ncd-disease-card:hover,.ncd-disease-card:focus-visible,.ncd-popular-topic:hover,.ncd-popular-topic:focus-visible{transform:translateY(-3px);border-color:#c99591;box-shadow:0 12px 28px rgba(75,41,43,.1);outline:none}
.ncd-disease-icon{width:50px;height:50px;border-radius:15px;background:#f8e9e9;color:#8f303c}
.ncd-disease-icon.diabetes{background:#e8f4f4;color:#286c72}
.ncd-disease-icon.heart-disease{background:#fbeaea;color:#a52e3b}
.ncd-disease-icon.kidney-disease{background:#eeeff8;color:#535d94}
.ncd-disease-icon.cancer{background:#f6eaf2;color:#8b4773}
.ncd-disease-icon.chronic-respiratory-disease{background:#eaf2f4;color:#3b6973}
.ncd-disease-copy{display:grid;align-content:start;gap:7px;min-width:0}
.ncd-disease-copy b{color:#34383e;font-size:16px;line-height:1.35}
.ncd-disease-copy small{color:#5e6871;font-size:12px;line-height:1.65}
.ncd-disease-card-action{display:inline-flex;align-items:center;gap:7px;justify-self:start;margin-top:3px;color:#8d303b;font-size:12px;font-weight:700}
.ncd-popular-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}
.ncd-popular-topic{grid-template-areas:"icon title" "icon count" "action action";grid-template-columns:48px minmax(0,1fr);grid-template-rows:auto auto auto;align-items:center;column-gap:13px;row-gap:6px;min-height:132px;padding:17px;border-color:#e6dfdc;border-radius:14px;background:#fff;text-align:left;box-shadow:0 6px 18px rgba(45,42,41,.04);transition:transform .18s ease,border-color .18s ease,box-shadow .18s ease}
.ncd-popular-topic>span:first-child{grid-area:icon;display:grid;width:46px;height:46px;place-items:center;border-radius:14px;background:#f8e9e9;color:#8f303c}
.ncd-popular-topic b{grid-area:title;align-self:end;color:#34383e;font-size:14px;line-height:1.4}
.ncd-popular-topic small{grid-area:count;color:#58636d;font-size:11px}
.ncd-popular-action{grid-area:action;display:inline-flex;align-items:center;justify-self:start;gap:6px;width:auto;height:auto;padding:0;border-radius:0;background:transparent;color:#8d303b;font-size:12px;font-weight:700;line-height:1.3;white-space:nowrap}
.ncd-article-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}
.ncd-article-card,.ncd-featured-card,.ncd-recent-card{border-color:#e6dfdc;border-radius:15px;box-shadow:0 7px 20px rgba(45,42,41,.045)}
.ncd-article-card:hover,.ncd-featured-card:hover,.ncd-recent-card:hover{border-color:#c99591;box-shadow:0 12px 28px rgba(75,41,43,.1)}
.ncd-card-art{min-height:175px;background:linear-gradient(135deg,#f8ebea,#f2e7e5);color:#953843}
.ncd-card-kind{right:12px;top:12px;padding:6px 10px;color:#702f39;font-size:10px}
.ncd-card-body{gap:10px;padding:19px}
.ncd-card-category{color:#8f3640;font-size:10px;letter-spacing:.65px}
.ncd-card-body strong,.ncd-featured-copy strong{color:#30363d;font-size:17px;line-height:1.4}
.ncd-card-summary{color:#58636d;font-size:13px;line-height:1.65;-webkit-line-clamp:4}
.ncd-card-read{gap:7px;margin-top:5px;color:#8d303b;font-size:12px}
.ncd-featured-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}
.ncd-featured-card{display:grid;grid-template-columns:1fr;grid-template-rows:180px 1fr;min-height:360px}
.ncd-featured-art{min-height:0;background:linear-gradient(145deg,#f8e8e5,#f2e2e1);color:#963943}
.ncd-featured-copy{align-content:start;gap:10px;padding:19px}
.ncd-featured-copy small{color:#58636d;font-size:12px;line-height:1.65;-webkit-line-clamp:4}
.ncd-featured-copy .ncd-card-read{margin-top:auto;padding-top:5px}
.ncd-recent-list{grid-template-columns:1fr;gap:14px}
.ncd-recent-card{min-height:112px;gap:15px;padding:17px 19px}
.ncd-recent-icon{width:48px;height:48px;border-radius:14px;background:#f8e9e9;color:#8f303c}
.ncd-recent-copy{gap:6px}
.ncd-recent-meta{display:flex;align-items:center;justify-content:space-between;gap:12px}
.ncd-recent-meta>b{color:#8f3640;font-size:10px;font-weight:700}
.ncd-recent-meta time{display:inline-flex;align-items:center;gap:5px;color:#59636d;font-size:11px}
.ncd-recent-copy>strong{color:#30363d;font-size:15px;line-height:1.4}
.ncd-recent-copy>span:last-child{color:#58636d;font-size:12px;line-height:1.55}
.ncd-recent-action{display:inline-flex;align-items:center;gap:6px;flex:none;color:#8d303b;font-size:11px;font-weight:700}
.ncd-info-empty{gap:11px;padding:45px 24px;color:#59636d}
.ncd-info-empty strong{color:#343a40;font-size:15px}
.ncd-info-empty span{font-size:13px;line-height:1.6}
.ncd-info-empty.compact{padding:22px;font-size:12px}
.ncd-not-found .ncd-info-empty{font-size:13px}
.ncd-detail-hero h1{font-size:34px}
.ncd-detail-hero-copy>p{color:#505d67;font-size:14px;line-height:1.8}
.ncd-article-dates{color:#58636d;font-size:11px}
.ncd-detail-section,.ncd-reference-section{padding:23px 24px;border-radius:14px}
.ncd-detail-section h2,.ncd-reference-section h2{margin-bottom:15px;font-size:17px}
.ncd-detail-section p,.ncd-detail-section li,.ncd-reference-section p,.ncd-reference-section li{color:#4d5862;font-size:13px;line-height:1.8}
.ncd-detail-section ul,.ncd-reference-section ul{gap:9px}
.ncd-aside-card,.ncd-aside-note{padding:19px;border-radius:14px}
.ncd-aside-card h3{font-size:16px}
.ncd-related-link{gap:11px;padding:13px 0}
.ncd-related-link b{font-size:11px}
.ncd-related-link small,.ncd-aside-note p,.ncd-aside-empty{font-size:11px;line-height:1.65}
.ncd-aside-note strong{font-size:12px}
.ncd-back-button{font-size:12px}
.ncd-category-pill{font-size:11px}
.ncd-article-dates{font-size:11px}
.ncd-results-section{scroll-margin-top:24px}
.ncd-info button:focus-visible,.ncd-info a:focus-visible,.ncd-info select:focus-visible,.ncd-info input:focus-visible{outline:3px solid rgba(146,48,59,.28);outline-offset:2px}

:global(:is(.app-shell, .public-site).dark-mode .ncd-info-heading h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-section-title h2){color:#f0e9e8}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info .eyebrow){color:#f1a4a5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-subtitle),
:global(:is(.app-shell, .public-site).dark-mode .ncd-section-hint),
:global(:is(.app-shell, .public-site).dark-mode .ncd-results-query){color:#c0c8ce}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero){border-color:#563b3f;background:linear-gradient(112deg,#202a34 0%,#252b33 54%,#30262e 100%)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero h1){color:#f6e7e5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-hero h1 em),
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-kicker),
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-link){color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-copy>p){color:#c7c1c4}
:global(:is(.app-shell, .public-site).dark-mode .ncd-search-panel),
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-card),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell, .public-site).dark-mode .ncd-main-search input),
:global(:is(.app-shell, .public-site).dark-mode .ncd-filter-select select){color:#e6edf2}
:global(:is(.app-shell, .public-site).dark-mode .ncd-filter-select){color:#c2cbd2}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-copy b),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic b){color:#e5e9ec}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-copy small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-topic small){color:#bac4cc}
:global(:is(.app-shell, .public-site).dark-mode .ncd-disease-card-action),
:global(:is(.app-shell, .public-site).dark-mode .ncd-popular-action){color:#f1a4a5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-category),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-meta>b){color:#f1a4a5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-body strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-copy strong),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-copy>strong){color:#e4e9ed}
:global(:is(.app-shell, .public-site).dark-mode .ncd-card-summary),
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-copy small),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-copy>span:last-child),
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-meta time){color:#bac4cc}
:global(:is(.app-shell, .public-site).dark-mode .ncd-featured-art){background:linear-gradient(145deg,#252d38,#30272f);color:#ffc09c}
:global(:is(.app-shell, .public-site).dark-mode .ncd-recent-icon){background:#30272f;color:#ffc09c}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-empty){border-color:#43515e;background:#1a2530;color:#c0c8ce}
:global(:is(.app-shell, .public-site).dark-mode .ncd-info-empty strong){color:#e4e9ed}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section li),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section li),
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-hero-copy>p),
:global(:is(.app-shell, .public-site).dark-mode .ncd-article-dates){color:#c2ccd5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-detail-section h2),
:global(:is(.app-shell, .public-site).dark-mode .ncd-reference-section h2){color:#e6edf2}
:global(:is(.app-shell, .public-site).dark-mode .ncd-related-link b){color:#e0e7ed}

@media(max-width:1100px){
  .ncd-search-panel{grid-template-columns:minmax(220px,1fr) repeat(2,minmax(145px,1fr))}
  .ncd-disease-grid,.ncd-article-grid,.ncd-featured-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-popular-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:700px){
  .ncd-info{gap:20px}
  .ncd-info-heading h2{font-size:25px}
  .ncd-info-subtitle{font-size:13px}
  .ncd-info-hero{grid-template-columns:1fr;min-height:0}
  .ncd-hero-copy{padding:28px 25px 8px}
  .ncd-hero-illustration{min-height:205px}
  .ncd-search-panel{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-main-search{grid-column:1/-1}
  .ncd-disease-grid,.ncd-article-grid,.ncd-featured-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-featured-card{grid-template-rows:150px 1fr;min-height:340px}
  .ncd-recent-card{align-items:flex-start}
  .ncd-recent-action{display:none}
  .ncd-section-title h2{font-size:21px}
}
@media(max-width:520px){
  .ncd-info{gap:18px}
  .ncd-info-heading h2{font-size:23px}
  .ncd-info-heading-actions{width:100%}
  .ncd-hero-copy{padding:24px 20px 4px}
  .ncd-info-hero h1{font-size:32px}
  .ncd-hero-copy>p{font-size:13px}
  .ncd-search-panel{grid-template-columns:1fr;padding:12px}
  .ncd-main-search{grid-column:auto}
  .ncd-disease-grid,.ncd-article-grid,.ncd-featured-grid,.ncd-popular-grid{grid-template-columns:1fr}
  .ncd-disease-card{min-height:170px}
  .ncd-popular-topic{min-height:115px}
  .ncd-featured-card{grid-template-rows:175px auto;min-height:0}
  .ncd-featured-copy{min-height:190px}
  .ncd-recent-card{gap:11px;padding:14px}
  .ncd-recent-icon{width:42px;height:42px}
  .ncd-recent-meta{align-items:flex-start;flex-direction:column;gap:4px}
  .ncd-recent-copy>strong{font-size:14px}
  .ncd-detail-hero h1{font-size:26px}
  .ncd-detail-section,.ncd-reference-section{padding:18px}
}

.ncd-info-hero{min-height:370px}
.ncd-hero-copy{max-width:760px}
.ncd-hero-definition{max-width:650px;margin:0;color:#4e5862;font-size:15px;line-height:1.85}
.ncd-hero-definition strong{color:#682c34;font-weight:700}
.ncd-hero-definition em{color:#a44925;font-style:normal;font-weight:600}
.ncd-hero-examples{color:#8e303b;font-weight:700}
.ncd-hero-message{display:inline-flex;flex-wrap:wrap;gap:4px;margin:19px 0 0;padding:11px 14px;border-left:3px solid #b94a36;border-radius:0 10px 10px 0;background:#fff0eb;color:#602a32;font-size:13px;font-weight:700;line-height:1.5}
.ncd-hero-message b{color:#a83d32}
.ncd-hero-link{display:flex;width:max-content;margin-top:18px}
.ncd-hero-fact{position:absolute;top:24px;left:2%;display:flex;align-items:center;gap:7px;max-width:190px;padding:10px 12px;border:1px solid rgba(255,255,255,.92);border-radius:11px;background:rgba(255,255,255,.92);color:#893a3c;box-shadow:0 8px 20px rgba(99,47,38,.09);font-size:10px;font-weight:700;line-height:1.45}
.ncd-hero-fact svg{flex:none;color:#b34837}
.ncd-understanding-section{display:grid;gap:18px;padding:23px;border:1px solid #e8dfdc;border-radius:17px;background:#fff;box-shadow:0 8px 24px rgba(45,42,41,.035)}
.ncd-understanding-section .ncd-section-title{align-items:flex-end}
.ncd-understanding-intro{max-width:430px;margin:0;color:#59636d;font-size:13px;line-height:1.7}
.ncd-understanding-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:15px}
.ncd-understanding-card{display:grid;grid-template-columns:42px minmax(0,1fr);grid-template-rows:auto 1fr;align-content:start;column-gap:11px;row-gap:12px;min-height:205px;padding:17px;border:1px solid #e9e2df;border-radius:13px;background:linear-gradient(145deg,#fff 0%,#fffaf8 100%)}
.ncd-understanding-icon{display:grid;width:42px;height:42px;place-items:center;border-radius:13px}
.ncd-understanding-icon.risk{background:#f8e9e9;color:#92333e}
.ncd-understanding-icon.habits{background:#fff1e5;color:#a45424}
.ncd-understanding-icon.detection{background:#edf1f8;color:#4a5d88}
.ncd-understanding-icon.care{background:#eaf4ee;color:#39734e}
.ncd-understanding-card>div{align-self:center}
.ncd-understanding-card h3{margin:0 0 7px;color:#333b42;font-size:14px;line-height:1.4}
.ncd-understanding-card p{margin:0;color:#56616a;font-size:11px;line-height:1.7}
.ncd-understanding-caption{grid-column:1/-1;align-self:end;padding-top:10px;border-top:1px solid #eee6e2;color:#873945;font-size:10px;font-weight:700}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-definition){color:#d0d5da}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-definition strong){color:#f3d9d3}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-definition em),
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-examples){color:#f1a4a5}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-message){border-color:#d67d69;background:#352a2c;color:#f0d7d1}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-message b){color:#f0a2a3}
:global(:is(.app-shell, .public-site).dark-mode .ncd-hero-fact){border-color:#52606b;background:rgba(32,44,55,.94);color:#f0d7d1}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-section){border-color:#3a4651;background:#1a2530}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-intro),
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-card p){color:#c0c8ce}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-card){border-color:#3a4651;background:linear-gradient(145deg,#202c37,#1a2530)}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-card h3){color:#e5e9ec}
:global(:is(.app-shell, .public-site).dark-mode .ncd-understanding-caption){border-color:#3a4651;color:#f1a4a5}
@media(max-width:1100px){
  .ncd-understanding-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:700px){
  .ncd-info-hero{min-height:0}
  .ncd-hero-definition{font-size:14px}
  .ncd-understanding-section{padding:19px}
  .ncd-understanding-section .ncd-section-title{align-items:flex-start}
  .ncd-understanding-intro{max-width:none}
}
@media(max-width:520px){
  .ncd-info-hero h1{font-size:31px}
  .ncd-hero-copy{padding:24px 20px 10px}
  .ncd-hero-definition{font-size:13px;line-height:1.75}
  .ncd-hero-message{font-size:12px}
  .ncd-hero-fact{top:12px;left:2%;max-width:160px;padding:8px 10px;font-size:9px}
  .ncd-understanding-section{padding:16px}
  .ncd-understanding-grid{grid-template-columns:1fr;gap:12px}
  .ncd-understanding-card{min-height:0;padding:15px}
  .ncd-understanding-card h3{font-size:15px}
  .ncd-understanding-card p{font-size:12px}
}

.ncd-info-landing{display:grid;gap:28px;min-width:0}
.ncd-info-public{width:min(1240px,100%);margin:0 auto;padding:32px 26px 64px;gap:28px}
.ncd-info-landing>section{min-width:0}
.ncd-info-landing .ncd-section-title{gap:22px}
.ncd-info-landing .ncd-section-title>div{display:grid;gap:5px}
.ncd-info-landing .ncd-section-title .eyebrow{margin:0}
.ncd-info-landing .ncd-section-title h2{margin:0;line-height:1.28}
.ncd-understanding-section{gap:20px;padding:24px}
.ncd-topic-section,.ncd-results-section{gap:20px}
.ncd-article-detail{gap:22px}
.ncd-detail-layout{gap:20px}
.ncd-detail-main{gap:16px}
@media(max-width:1100px){
  .ncd-info-public{padding:28px 24px 56px}
}
@media(max-width:760px){
  .ncd-info-public{padding:24px 20px 48px;gap:22px}
}
@media(max-width:700px){
  .ncd-info-landing{gap:22px}
  .ncd-info-landing .ncd-section-title{gap:10px}
  .ncd-understanding-section{gap:18px}
  .ncd-article-detail{gap:18px}
  .ncd-detail-main{gap:13px}
}
@media(max-width:520px){
  .ncd-info-public{padding:18px 16px 40px;gap:19px}
  .ncd-info-landing{gap:19px}
  .ncd-topic-section,.ncd-results-section{gap:15px}
  .ncd-understanding-section{gap:15px;padding:16px}
  .ncd-detail-layout{gap:16px}
}

.ncd-info{gap:clamp(30px,5vw,58px);padding-bottom:42px}
.ncd-info-heading h2{font-size:clamp(29px,3vw,38px);letter-spacing:-1.1px}
.ncd-info-subtitle{font-size:14px}
.ncd-info-hero{grid-template-columns:minmax(0,1.15fr) minmax(300px,.85fr);min-height:430px;border:0;border-radius:28px 28px 28px 8px;background:radial-gradient(circle at 85% 15%,rgba(255,195,137,.28),transparent 25%),radial-gradient(circle at 8% 100%,rgba(217,107,74,.18),transparent 35%),linear-gradient(118deg,#471723 0%,#6b2334 55%,#8d3540 100%);box-shadow:0 24px 55px rgba(65,20,34,.2)}
.ncd-hero-copy{padding:clamp(34px,5vw,64px)}
.ncd-hero-kicker{padding:8px 11px;border:1px solid rgba(255,224,202,.28);border-radius:24px;background:rgba(255,255,255,.08);color:#ffd2af}
.ncd-info-hero h1{max-width:620px;margin:20px 0 15px;color:#fff4ec;font-size:clamp(42px,5.3vw,68px);letter-spacing:-2.7px;line-height:1.04}
.ncd-info-hero h1 em{color:#ffbc83}
.ncd-hero-definition{max-width:570px;color:#f0d7d2;font-size:15px;line-height:1.9}
.ncd-info-hero .ncd-hero-copy>p.ncd-hero-definition{color:#f0d7d2}
.ncd-hero-definition strong{color:#fff3dc}
.ncd-hero-definition em,.ncd-hero-examples{color:#ffbd8b}
.ncd-hero-message{border-color:#f4a16d;background:rgba(255,255,255,.1);color:#fff0df}
.ncd-info-hero .ncd-hero-copy>p.ncd-hero-message{color:#fff0df}
.ncd-hero-message b{color:#ffd294}
.ncd-hero-link{color:#ffe1c1}
.ncd-hero-illustration{min-height:340px;color:#ffc18d}
.ncd-hero-orbit{border-color:rgba(255,224,199,.24)}
.orbit-one{width:min(360px,92%);height:250px}
.orbit-two{width:min(275px,75%);height:190px}
.ncd-hero-heart{width:178px;height:178px;border:1px solid rgba(255,255,255,.58);border-radius:54px;background:linear-gradient(145deg,#fff8ee,#f5c5a5 55%,#d9685d);color:#78263a;box-shadow:0 28px 55px rgba(32,8,21,.32),inset 0 2px 3px #fff;transform:rotate(-8deg) perspective(500px) rotateY(-12deg)}
.ncd-hero-heart svg{filter:drop-shadow(0 5px 3px rgba(93,26,38,.22))}
.ncd-hero-medical-card{right:1%;bottom:28px;border-color:rgba(255,255,255,.58);background:rgba(255,250,245,.94);box-shadow:0 18px 34px rgba(31,9,20,.25)}
.ncd-hero-leaf{top:12%;right:13%;border:1px solid rgba(255,255,255,.7);background:#f8d69c;color:#6b6d3b;box-shadow:0 16px 28px rgba(31,9,20,.2)}
.ncd-hero-fact{top:19%;left:0;max-width:185px;border-color:rgba(255,255,255,.6);background:rgba(255,249,241,.95);box-shadow:0 16px 28px rgba(31,9,20,.2)}
.ncd-understanding-section{grid-template-columns:minmax(0,.86fr) minmax(0,1.14fr);align-items:stretch;gap:20px;padding:0;border:0;background:transparent;box-shadow:none}
.ncd-understanding-editorial{display:flex;flex-direction:column;align-items:flex-start;justify-content:center;gap:13px;padding:clamp(25px,3.8vw,42px);border:1px solid #6c2738;border-radius:24px 24px 24px 7px;background:radial-gradient(circle at 100% 0,rgba(239,151,99,.17),transparent 34%),linear-gradient(145deg,#4d1a29,#742638);color:#fff}
.ncd-understanding-editorial .eyebrow{margin:0;color:#ffca9d}
.ncd-understanding-editorial h2{margin:0;color:#fff6ee;font-size:clamp(27px,3vw,39px);letter-spacing:-1.1px;line-height:1.15}
.ncd-understanding-editorial h2 em{color:#ffbd83;font-style:normal}
.ncd-understanding-editorial>p:not(.eyebrow){max-width:430px;margin:0;color:#ead3d2;font-size:13px;line-height:1.85}
.ncd-understanding-note{display:flex;align-items:flex-start;gap:9px;margin-top:8px;padding-top:14px;border-top:1px solid rgba(255,255,255,.2);color:#ffdec3;font-size:11px;line-height:1.6}
.ncd-understanding-note svg{flex:none;color:#f6b377}
.ncd-understanding-grid{grid-template-columns:1fr;gap:0;align-content:stretch;border-top:1px solid #e8dfdc}
.ncd-understanding-card{grid-template-columns:44px minmax(0,1fr);grid-template-rows:auto auto;align-items:start;gap:8px 14px;min-height:0;padding:19px 16px;border:0;border-bottom:1px solid #e8dfdc;border-radius:0;background:transparent}
.ncd-understanding-icon{grid-row:1 / span 2;width:42px;height:42px;border-radius:14px}
.ncd-understanding-card>div{align-self:start}
.ncd-understanding-card h3{margin:0 0 4px;font-size:14px}
.ncd-understanding-card p{font-size:11px}
.ncd-understanding-caption{grid-column:2;padding-top:0;border:0;color:#98503f;font-size:9px}
.ncd-search-panel{position:relative;grid-template-columns:minmax(240px,1.8fr) repeat(3,minmax(120px,1fr)) auto;padding:16px;border-color:#e4d8d3;border-radius:18px;background:linear-gradient(110deg,#fff,#fbf6f3);box-shadow:0 12px 30px rgba(66,39,34,.07)}
.ncd-disease-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:15px}
.ncd-disease-card{position:relative;grid-template-columns:56px minmax(0,1fr);grid-template-rows:1fr auto;align-items:center;gap:13px 15px;min-height:174px;padding:20px;border:1px solid color-mix(in srgb,var(--disease-accent,#8f303c) 18%,#e8dfdc);border-radius:20px 20px 20px 6px;background:linear-gradient(145deg,#fff,var(--disease-wash,#fbf0ef));box-shadow:0 13px 28px color-mix(in srgb,var(--disease-accent,#8f303c) 8%,transparent);transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}
.ncd-disease-card:nth-child(3n+2){border-radius:20px 6px 20px 20px}
.ncd-disease-card:nth-child(3n){border-radius:6px 20px 20px 20px}
.ncd-disease-card.hypertension{--disease-accent:#873542;--disease-wash:#f8edef}
.ncd-disease-card.diabetes{--disease-accent:#33777a;--disease-wash:#edf7f6}
.ncd-disease-card.heart-disease{--disease-accent:#ad4149;--disease-wash:#fbefed}
.ncd-disease-card.kidney-disease{--disease-accent:#56679a;--disease-wash:#f0f2fa}
.ncd-disease-card.cancer{--disease-accent:#925b80;--disease-wash:#f8f0f6}
.ncd-disease-card.chronic-respiratory-disease{--disease-accent:#4e7885;--disease-wash:#eef5f7}
.ncd-disease-card:hover,.ncd-disease-card:focus-visible{transform:translateY(-5px);border-color:var(--disease-accent);box-shadow:0 20px 35px color-mix(in srgb,var(--disease-accent) 15%,transparent);outline:none}
.ncd-disease-index{position:absolute;top:15px;right:17px;color:var(--disease-accent,#8f303c);font-size:31px;font-weight:800;letter-spacing:-1.5px;line-height:1;opacity:.22}
.ncd-disease-icon{grid-column:1;grid-row:1;width:54px;height:54px;border:1px solid color-mix(in srgb,var(--disease-accent,#8f303c) 18%,white);border-radius:17px;background:color-mix(in srgb,var(--disease-accent,#8f303c) 11%,white);color:var(--disease-accent,#8f303c)}
.ncd-disease-copy{grid-column:2;grid-row:1}
.ncd-disease-copy b{font-size:16px}
.ncd-disease-copy small{color:#58636d;font-size:11px}
.ncd-disease-card-action{grid-column:2;grid-row:2;color:var(--disease-accent,#8f303c);font-size:11px}
.ncd-prevention-section{padding:24px 0;border-top:1px solid #e5dcda;border-bottom:1px solid #e5dcda}
.ncd-popular-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:0 20px}
.ncd-popular-topic{position:relative;grid-template-areas:"icon title" "icon count" "action action";min-height:116px;padding:18px 8px;border:0;border-bottom:1px solid #e8dfdc;border-radius:0;background:transparent;box-shadow:none}
.ncd-popular-topic:nth-child(3n+2),.ncd-popular-topic:nth-child(3n){border-radius:0}
.ncd-popular-topic>span:first-child{width:44px;height:44px;border-radius:15px;background:#f8e9e9;color:#8f303c}
.ncd-popular-topic:hover,.ncd-popular-topic:focus-visible{transform:translateY(-2px);border-color:#c99591;background:linear-gradient(100deg,#fff8f5,transparent);box-shadow:none;outline:none}
.ncd-popular-topic b{font-size:12px}
.ncd-popular-topic small{font-size:10px}
.ncd-popular-action{font-size:10px}
.ncd-featured-grid{grid-template-columns:minmax(0,1.2fr) minmax(0,.8fr);grid-template-rows:repeat(2,minmax(150px,1fr));gap:13px}
.ncd-featured-card{grid-template-columns:112px minmax(0,1fr);grid-template-rows:1fr;min-height:175px}
.ncd-featured-card:first-child{grid-row:1 / span 2;grid-template-columns:1fr;grid-template-rows:minmax(210px,1fr) auto}
.ncd-featured-card:nth-child(2){grid-template-columns:104px minmax(0,1fr)}
.ncd-featured-card:nth-child(3){grid-template-columns:104px minmax(0,1fr)}
.ncd-featured-art{min-height:0;background:radial-gradient(circle at 75% 25%,rgba(175,76,67,.16),transparent 40%),linear-gradient(135deg,#f8ebea,#fff)}
.ncd-featured-copy{padding:18px}
.ncd-recent-list{grid-template-columns:1fr;gap:0;border-top:1px solid #e8dfdc}
.ncd-recent-card{display:grid;grid-template-columns:50px minmax(0,1fr) auto;min-height:0;padding:16px 10px;border:0;border-bottom:1px solid #e8dfdc;border-radius:0;background:transparent;box-shadow:none}
.ncd-recent-card:hover{transform:none;border-color:#d6b3ad;background:#fff9f7;box-shadow:none}
.ncd-recent-icon{width:46px;height:46px;background:#f8e9e9;color:#8f303c}
.ncd-recent-meta{flex-direction:row;align-items:center}
.ncd-recent-action{display:inline-flex}
.ncd-resources-section{display:grid;grid-template-columns:minmax(220px,.8fr) minmax(0,1.2fr);gap:30px;align-items:center;padding:clamp(24px,4vw,40px);border:1px solid #e7d8d3;border-radius:24px 24px 24px 7px;background:linear-gradient(112deg,#fffaf7,#fff 64%,#f8eeea)}
.ncd-resources-intro{display:grid;justify-items:start;gap:9px}
.ncd-resources-mark{display:grid;width:48px;height:48px;place-items:center;border:1px solid #edcec1;border-radius:16px;background:#fff0e8;color:#963843;box-shadow:0 8px 18px rgba(89,41,26,.08);transform:rotate(-5deg)}
.ncd-resources-intro .eyebrow{margin:0}
.ncd-resources-intro h2{margin:0;color:#49242e;font-size:25px;letter-spacing:-.7px}
.ncd-resources-intro>p:last-child{max-width:350px;margin:0;color:#59636d;font-size:12px;line-height:1.7}
.ncd-resource-list{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:0 20px}
.ncd-resource-list>a{display:flex;align-items:center;justify-content:space-between;gap:12px;min-height:56px;padding:10px 0;border-bottom:1px solid #e8dfdc;color:#5a3038;font-size:11px;font-weight:700;line-height:1.5;text-decoration:none}
.ncd-resource-list>a svg{flex:none;color:#b24b38;transition:transform .18s ease}
.ncd-resource-list>a:hover{color:#9e3b40}
.ncd-resource-list>a:hover svg{transform:translate(2px,-2px)}
.ncd-resource-empty{margin:0;padding:16px;border-left:2px solid #c17855;color:#66717a;font-size:12px;line-height:1.7}
.ncd-closing-section{display:grid;grid-template-columns:54px minmax(0,1fr) auto;align-items:center;gap:19px;padding:27px 30px;border:1px solid #57202f;border-radius:20px 20px 20px 6px;background:radial-gradient(circle at 100% 0,rgba(227,139,92,.2),transparent 32%),linear-gradient(110deg,#461825,#722537 65%,#8b3540);box-shadow:0 17px 38px rgba(65,20,34,.16)}
.ncd-closing-icon{display:grid;width:52px;height:52px;place-items:center;border:1px solid rgba(255,255,255,.25);border-radius:17px;background:rgba(255,255,255,.1);color:#ffc895;transform:rotate(-6deg)}
.ncd-closing-section .eyebrow{margin:0 0 4px;color:#ffc895}
.ncd-closing-section h2{margin:0;color:#fff5ee;font-size:21px;letter-spacing:-.5px}
.ncd-closing-section>div:nth-child(2)>p:last-child{margin:5px 0 0;color:#efd8d4;font-size:11px;line-height:1.6}
.ncd-closing-section>a{display:inline-flex;align-items:center;justify-content:center;gap:8px;padding:12px 15px;border:1px solid rgba(255,255,255,.35);border-radius:10px;background:#fff8f0;color:#6d2535;font-size:11px;font-weight:700;text-decoration:none;transition:transform .18s ease,background .18s ease}
.ncd-closing-section>a:hover{transform:translateY(-2px);background:#fff}
.ncd-detail-hero{grid-template-columns:minmax(0,1fr) 300px;min-height:300px;border:0;border-radius:25px 25px 25px 7px;background:radial-gradient(circle at 90% 15%,rgba(245,174,124,.24),transparent 30%),linear-gradient(115deg,#4d1a29,#762838 68%,#9a4042);box-shadow:0 18px 38px rgba(66,23,36,.16)}
.ncd-detail-hero-copy{padding:clamp(28px,4vw,46px)}
.ncd-category-pill{border-color:rgba(255,255,255,.3);background:rgba(255,255,255,.1);color:#ffd1aa}
.ncd-detail-hero h1{color:#fff5ef;font-size:clamp(30px,4vw,48px);letter-spacing:-1.4px}
.ncd-detail-hero-copy>p{color:#f0d9d4}
.ncd-article-dates{color:#f0c9bd}
.ncd-article-dates svg{color:#ffc28f}
.ncd-detail-art{color:#ffc28f}
.ncd-art-ring{border-color:rgba(255,232,210,.26)}
.ncd-detail-art>span{border-color:rgba(255,255,255,.6);background:linear-gradient(145deg,#fff5e8,#f2b793);color:#762838;box-shadow:0 24px 42px rgba(27,8,19,.28);transform:rotate(7deg) perspective(500px) rotateY(-10deg)}
.ncd-art-pulse{border:1px solid #fff;background:#fff3e8;color:#a33c42}
.ncd-detail-section,.ncd-reference-section{border:0;border-left:3px solid #bd7356;border-bottom:1px solid #e8dfdc;border-radius:0;background:transparent;box-shadow:none}
.ncd-detail-section:nth-child(even){border-left-color:#8c3845}
.ncd-urgent-section{border-color:#d37d63;background:#fff8f4}
.ncd-detail-layout{grid-template-columns:minmax(0,1fr) 280px;gap:26px}
.ncd-aside-card,.ncd-aside-note{border-radius:17px}
.ncd-aside-note{border-color:#ead8d0;background:linear-gradient(145deg,#fff7f0,#fff)}
:global(:is(.app-shell,.public-site).dark-mode .ncd-understanding-section){background:transparent}
:global(.app-shell.dark-mode .ncd-understanding-editorial){border-color:#563b42;background:radial-gradient(circle at 100% 0,rgba(246,151,92,.12),transparent 34%),linear-gradient(145deg,#20232c,#322630);color:#e6edf2}
:global(.app-shell.dark-mode .ncd-understanding-editorial h2){color:#f1e4e4}
:global(.app-shell.dark-mode .ncd-understanding-editorial>p:not(.eyebrow)),:global(.app-shell.dark-mode .ncd-understanding-note){color:#c8cbd0}
:global(.app-shell.dark-mode .ncd-understanding-grid),:global(.app-shell.dark-mode .ncd-understanding-card){border-color:#3a4651}
:global(.app-shell.dark-mode .ncd-understanding-card){background:transparent}
:global(.app-shell.dark-mode .ncd-search-panel){border-color:#3a4651;background:#1a2530}
:global(.app-shell.dark-mode .ncd-disease-index){color:#f0a2a3}
:global(.app-shell.dark-mode .ncd-disease-icon){border-color:#43515e;background:#2c3540;color:#f0a2a3}
:global(.app-shell.dark-mode .ncd-popular-topic){border-color:#3a4651;background:transparent}
:global(.app-shell.dark-mode .ncd-popular-topic:hover){background:#202b35}
:global(.app-shell.dark-mode .ncd-recent-card){border-color:#3a4651;background:transparent}
:global(.app-shell.dark-mode .ncd-recent-card:hover){background:#202b35}
:global(:is(.app-shell,.public-site).dark-mode .ncd-resources-section){border-color:#3a4651;background:linear-gradient(112deg,#202b35,#18232d 64%,#242930)}
:global(:is(.app-shell,.public-site).dark-mode .ncd-resources-intro h2),:global(:is(.app-shell,.public-site).dark-mode .ncd-resource-list>a){color:#f1e4e4}
:global(:is(.app-shell,.public-site).dark-mode .ncd-resources-intro>p:last-child),:global(:is(.app-shell,.public-site).dark-mode .ncd-resource-empty){color:#c0c8ce}
:global(:is(.app-shell,.public-site).dark-mode .ncd-resource-list>a){border-color:#3a4651}
:global(.app-shell.dark-mode .ncd-closing-section){border-color:#563b42;background:radial-gradient(circle at 100% 0,rgba(246,151,92,.12),transparent 32%),linear-gradient(110deg,#20232c,#322630)}
:global(.app-shell.dark-mode .ncd-detail-hero){border-color:#563b42;background:radial-gradient(circle at 90% 15%,rgba(245,174,124,.1),transparent 30%),linear-gradient(115deg,#20232c,#322630)}
:global(.app-shell.dark-mode .ncd-detail-section),:global(.app-shell.dark-mode .ncd-reference-section){border-color:#3a4651;background:transparent}
:global(.app-shell.dark-mode .ncd-urgent-section){border-color:#754a47;background:#2c2528}
:global(.app-shell.dark-mode .ncd-aside-note){border-color:#3a4651;background:#202b35}
@media(max-width:1100px){
  .ncd-understanding-section{grid-template-columns:1fr}
  .ncd-understanding-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-search-panel{grid-template-columns:minmax(220px,1fr) repeat(2,minmax(130px,1fr))}
  .ncd-featured-grid{grid-template-columns:1fr 1fr}
  .ncd-featured-card:first-child{grid-row:span 2}
  .ncd-detail-layout{grid-template-columns:minmax(0,1fr) 240px}
}
@media(max-width:760px){
  .ncd-info-hero{grid-template-columns:1fr;min-height:0}
  .ncd-hero-copy{padding:34px 30px 10px}
  .ncd-hero-illustration{min-height:280px}
  .ncd-disease-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-popular-grid{grid-template-columns:repeat(2,minmax(0,1fr))}
  .ncd-resources-section{grid-template-columns:1fr;gap:20px}
  .ncd-detail-layout{grid-template-columns:1fr}
  .ncd-detail-aside{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:560px){
  .ncd-info{gap:30px}
  .ncd-info-heading{flex-direction:column}
  .ncd-info-heading-actions{width:100%;flex-wrap:wrap}
  .ncd-info-hero{border-radius:22px 22px 22px 6px}
  .ncd-hero-copy{padding:28px 22px 4px}
  .ncd-info-hero h1{font-size:clamp(36px,11vw,49px);letter-spacing:-1.8px}
  .ncd-hero-definition{font-size:13px}
  .ncd-hero-illustration{min-height:235px}
  .ncd-hero-heart{width:138px;height:138px;border-radius:42px}
  .ncd-hero-heart svg{width:68px;height:68px}
  .ncd-hero-fact{top:9%;left:1%;max-width:145px;font-size:9px}
  .ncd-hero-medical-card{right:0;bottom:14px}
  .ncd-understanding-editorial{padding:24px 21px}
  .ncd-understanding-editorial h2{font-size:30px}
  .ncd-understanding-grid{grid-template-columns:1fr}
  .ncd-understanding-card{padding:15px 4px}
  .ncd-search-panel{grid-template-columns:1fr;padding:12px}
  .ncd-main-search{grid-column:auto}
  .ncd-disease-grid,.ncd-popular-grid,.ncd-featured-grid{grid-template-columns:1fr}
  .ncd-disease-card{min-height:148px}
  .ncd-popular-topic{min-height:96px}
  .ncd-featured-card,.ncd-featured-card:first-child,.ncd-featured-card:nth-child(2),.ncd-featured-card:nth-child(3){grid-column:auto;grid-row:auto;grid-template-columns:88px minmax(0,1fr);grid-template-rows:1fr;min-height:165px}
  .ncd-featured-card:first-child{grid-template-columns:1fr;grid-template-rows:170px auto}
  .ncd-featured-copy{min-height:0;padding:14px}
  .ncd-recent-card{grid-template-columns:42px minmax(0,1fr);gap:9px;padding:13px 3px}
  .ncd-recent-action{display:none}
  .ncd-recent-meta{align-items:flex-start;flex-direction:column;gap:4px}
  .ncd-resource-list{grid-template-columns:1fr}
  .ncd-closing-section{grid-template-columns:44px minmax(0,1fr);gap:12px;padding:20px}
  .ncd-closing-icon{width:42px;height:42px}
  .ncd-closing-section h2{font-size:18px}
  .ncd-closing-section>a{grid-column:1/-1;justify-self:start}
  .ncd-detail-hero{grid-template-columns:1fr;min-height:0}
  .ncd-detail-hero-copy{padding:25px 22px 5px}
  .ncd-detail-hero h1{font-size:32px}
  .ncd-detail-art{min-height:190px}
  .ncd-detail-art>span{width:90px;height:90px}
  .ncd-detail-aside{grid-template-columns:1fr}
}
@media(prefers-reduced-motion:reduce){
  .ncd-info *,.ncd-info *:before,.ncd-info *:after{scroll-behavior:auto!important;transition:none!important;animation:none!important}
}
</style>
