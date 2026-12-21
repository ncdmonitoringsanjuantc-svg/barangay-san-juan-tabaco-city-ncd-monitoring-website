import { supabase } from './supabase'

export interface NcdRecord {
  id: number
  household_id: number | null
  household_point_source_id: string | null
  household_reference: string
  household_head: string
  area_id: number | null
  first_name: string | null
  last_name: string | null
  disease_category: string
  purok: string | null
  birth_date: string | null
  maintenance: string | null
  risk_level: string
  recorded_date: string
  next_follow_up_date: string | null
  status: string
  created_at: string
  created_by: string | null
}

export interface NcdRecordInput {
  household_reference: string
  first_name: string
  last_name: string
  disease_categories: NcdDiseaseCategory[]
  other_disease_category: string
  purok: 'Purok 1' | 'Purok 2' | 'Purok 3' | 'Purok 4' | 'Purok 5' | 'Purok 6'
  birth_date: string
  maintenance: string
}

export type NcdDiseaseCategory = 'hypertension' | 'diabetes' | 'cardiovascular' | 'other'

export interface MapHouseholdReference {
  source_id: string
  reference_no: string
  household_id: number | null
}

interface HouseholdJoin {
  reference_no: string
  household_head: string
  area_id: number | null
}

interface RawNcdRecord {
  id: number
  household_id: number | null
  household_point_source_id: string | null
  household_reference: string | null
  first_name: string | null
  last_name: string | null
  purok: string | null
  birth_date: string | null
  maintenance: string | null
  disease_category: string
  risk_level: string
  recorded_date: string
  next_follow_up_date: string | null
  status: string
  created_at: string
  created_by: string | null
  households: HouseholdJoin | HouseholdJoin[] | null
}

const recordColumns = 'id,household_id,household_point_source_id,household_reference,first_name,last_name,purok,birth_date,maintenance,disease_category,risk_level,recorded_date,next_follow_up_date,status,created_at,created_by,households(reference_no,household_head,area_id)' as const

function requireSupabase() {
  if (!supabase) throw new Error('Supabase is not configured. Health data is unavailable.')
  return supabase
}

function formatSupabaseError(error: { message: string; details?: string | null; hint?: string | null }) {
  return [error.message, error.details, error.hint].filter(Boolean).join(' ')
}

function nestedOne<T>(value: T | T[] | null | undefined): T | null {
  if (!value) return null
  return Array.isArray(value) ? value[0] ?? null : value
}

function householdReferenceNumber(value: string) {
  const match = /^H-(0[1-9]|[1-9][0-9]*)$/.exec(value.trim())
  return Boolean(match)
}

export function validateNcdRecordInput(input: NcdRecordInput): string {
  if (!householdReferenceNumber(input.household_reference)) {
    return 'Enter a positive household number.'
  }
  if (!input.first_name.trim() || input.first_name.trim().length > 100) return 'Enter a first name up to 100 characters.'
  if (!input.last_name.trim() || input.last_name.trim().length > 100) return 'Enter a last name up to 100 characters.'
  const validCategories: NcdDiseaseCategory[] = ['hypertension', 'diabetes', 'cardiovascular', 'other']
  if (!input.disease_categories.length || input.disease_categories.some(category => !validCategories.includes(category))) {
    return 'Select a valid disease category.'
  }
  if (new Set(input.disease_categories).size !== input.disease_categories.length) {
    return 'Select each disease category only once.'
  }
  if (input.disease_categories.includes('other')) {
    const otherCategory = input.other_disease_category.trim()
    if (!otherCategory || otherCategory.length > 100 || otherCategory.includes(',')) {
      return 'Enter an Other disease category up to 100 characters without commas.'
    }
  }
  if (!['Purok 1', 'Purok 2', 'Purok 3', 'Purok 4', 'Purok 5', 'Purok 6'].includes(input.purok)) {
    return 'Select a valid purok.'
  }
  const birthDate = /^\d{4}-\d{2}-\d{2}$/.test(input.birth_date)
    ? new Date(`${input.birth_date}T00:00:00.000Z`)
    : null
  if (!birthDate || Number.isNaN(birthDate.getTime()) || birthDate.toISOString().slice(0, 10) !== input.birth_date) {
    return 'Enter a valid birthdate.'
  }
  if (!input.maintenance.trim() || input.maintenance.trim().length > 500) {
    return 'Enter maintenance details up to 500 characters.'
  }
  return ''
}

async function mapRecordRows(rows: RawNcdRecord[]): Promise<NcdRecord[]> {
  const pointMap = new Map<string, { reference_no: string; area_id: number }>()
  const { data: points, error } = await requireSupabase()
    .from('household_map_points')
    .select('source_id,reference_no,area_id')
  if (error) throw error
  for (const point of points ?? []) {
    pointMap.set(point.source_id, { reference_no: point.reference_no, area_id: point.area_id })
  }

  return rows.map(row => {
    const household = nestedOne(row.households)
    const point = row.household_point_source_id
      ? pointMap.get(row.household_point_source_id)
      : undefined
    const patientName = [row.first_name, row.last_name].filter(Boolean).join(' ').trim()
    return {
      id: row.id,
      household_id: row.household_id,
      household_point_source_id: row.household_point_source_id,
      household_reference: row.household_reference ?? point?.reference_no ?? household?.reference_no ?? 'Unavailable',
      household_head: (household?.household_head ?? patientName) || 'Unavailable',
      area_id: point?.area_id ?? household?.area_id ?? null,
      first_name: row.first_name,
      last_name: row.last_name,
      disease_category: row.disease_category,
      purok: row.purok,
      birth_date: row.birth_date,
      maintenance: row.maintenance,
      risk_level: row.risk_level,
      recorded_date: row.recorded_date,
      next_follow_up_date: row.next_follow_up_date,
      status: row.status,
      created_at: row.created_at,
      created_by: row.created_by,
    }
  })
}

async function queryNcdRecords() {
  const { data, error } = await requireSupabase()
    .from('ncd_records')
    .select(recordColumns)
    .order('recorded_date', { ascending: false })
    .limit(2000)
  if (error) throw error
  return data ?? []
}

async function queryAllNcdRecords() {
  const pageSize = 1000
  const rows: RawNcdRecord[] = []
  const client = requireSupabase()

  for (let from = 0; ; from += pageSize) {
    const { data, error } = await client
      .from('ncd_records')
      .select(recordColumns)
      .order('recorded_date', { ascending: false })
      .order('id', { ascending: false })
      .range(from, from + pageSize - 1)
    if (error) throw error
    const page = data ?? []
    rows.push(...page)
    if (page.length < pageSize) return rows
  }
}

function filterNcdRecordsBySearch(records: NcdRecord[], search: string) {
  const term = search.trim().toLocaleLowerCase()
  if (!term) return records
  return records.filter(record => [
    record.household_reference,
    record.first_name,
    record.last_name,
    record.disease_category,
    record.purok,
  ].some(value => value?.toLocaleLowerCase().includes(term)))
}

export async function fetchNcdRecords(search = ''): Promise<NcdRecord[]> {
  const rows = await queryNcdRecords()
  const records = await mapRecordRows(rows)
  return filterNcdRecordsBySearch(records, search)
}

export async function fetchAllNcdRecords(search = ''): Promise<NcdRecord[]> {
  const rows = await queryAllNcdRecords()
  const records = await mapRecordRows(rows)
  return filterNcdRecordsBySearch(records, search)
}

export async function fetchNcdRecordsForMapPoint(point: MapHouseholdReference): Promise<NcdRecord[]> {
  const client = requireSupabase()
  const directQuery = client
    .from('ncd_records')
    .select(recordColumns)
    .eq('household_point_source_id', point.source_id)
    .order('recorded_date', { ascending: false })
  const legacyQuery = point.household_id
    ? client
      .from('ncd_records')
      .select(recordColumns)
      .eq('household_id', point.household_id)
      .is('household_point_source_id', null)
      .order('recorded_date', { ascending: false })
    : Promise.resolve({ data: [], error: null })
  const referenceQuery = client
    .from('ncd_records')
    .select(recordColumns)
    .eq('household_reference', point.reference_no)
    .is('household_point_source_id', null)
    .order('recorded_date', { ascending: false })
  const [direct, legacy, reference] = await Promise.all([directQuery, legacyQuery, referenceQuery])
  if (direct.error) throw direct.error
  if (legacy.error) throw legacy.error
  if (reference.error) throw reference.error
  const uniqueRows = new Map<number, RawNcdRecord>()
  for (const row of [...(direct.data ?? []), ...(legacy.data ?? []), ...(reference.data ?? [])]) uniqueRows.set(row.id, row)
  return mapRecordRows([...uniqueRows.values()])
}

export async function saveNcdRecord(
  input: NcdRecordInput,
  id?: number,
): Promise<{ source_id: string | null; reference_no: string }> {
  const validationError = validateNcdRecordInput(input)
  if (validationError) throw new Error(validationError)

  const client = requireSupabase()
  const referenceNo = input.household_reference.trim()
  const { data: point, error: pointError } = await client
    .from('household_map_points')
    .select('source_id,reference_no')
    .eq('reference_no', referenceNo)
    .maybeSingle()
  if (pointError) throw new Error(formatSupabaseError(pointError))

  const values = {
    household_id: null,
    household_point_source_id: point?.reference_no === referenceNo ? point.source_id : null,
    household_reference: referenceNo,
    first_name: input.first_name.trim(),
    last_name: input.last_name.trim(),
    disease_category: [
      ...input.disease_categories
        .filter(category => category !== 'other')
        .map(category => category),
      ...(input.disease_categories.includes('other') ? [input.other_disease_category.trim().replace(/\s+/g, ' ')] : []),
    ].join(', '),
    purok: input.purok,
    birth_date: input.birth_date,
    maintenance: input.maintenance.trim().replace(/\s+/g, ' '),
  }
  const result = id
    ? await client.from('ncd_records').update(values).eq('id', id).select('id').maybeSingle()
    : await client.from('ncd_records').insert(values).select('id').single()

  if (result.error) {
    if (result.error.code === '23505') {
      throw new Error('This person already has an NCD record for that disease and household number.')
    }
    if (
      result.error.code === '23514'
      && [result.error.message, result.error.details].some(message =>
        message?.includes('ncd_records_map_patient_fields_check'),
      )
    ) {
      throw new Error('The database needs migration 027_ncd_multi_disease_categories.sql to save multiple or custom disease categories.')
    }
    throw new Error(formatSupabaseError(result.error))
  }
  if (!result.data) throw new Error('The NCD record was not saved. Confirm your nurse account is active.')
  return { source_id: point?.source_id ?? null, reference_no: referenceNo }
}

export async function updateNcdRecord(
  id: number,
  input: { status: string },
): Promise<void> {
  const { data, error } = await requireSupabase()
    .from('ncd_records')
    .update(input)
    .eq('id', id)
    .select('id')
    .maybeSingle()
  if (error) throw new Error(error.message)
  if (!data) throw new Error('No NCD record was changed. Verify that you can edit this record and try again.')
}

export async function permanentlyDeleteArchivedNcdRecord(id: number): Promise<void> {
  const { error } = await requireSupabase().rpc('delete_archived_ncd_record', {
    p_record_id: id,
  })
  if (error) throw new Error(error.message)
}
