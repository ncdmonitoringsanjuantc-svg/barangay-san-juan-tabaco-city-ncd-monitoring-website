import { supabase } from './supabase'
import type { SystemRole } from '../roleAccess'

export interface DashboardCategory {
  label: string
  value: number | null
}

export interface DashboardMonth {
  month: string
  count: number
}

export interface DashboardArea {
  label: string
  value: number
}

export interface HealthDashboardSummary {
  role: SystemRole
  registeredHouseholds: number | null
  activeHouseholds: number | null
  totalNcdRecords: number | null
  totalNcdCases: number | null
  householdsWithLinkedNcdRecords: number | null
  highRiskRecords: number | null
  reportStartDate: string | null
  reportEndDate: string | null
  diseaseDistribution: DashboardCategory[]
  purokDistribution: DashboardCategory[]
  ageDistribution: DashboardCategory[]
  maintenanceDistribution: DashboardCategory[]
  monthlyTrend: DashboardMonth[]
  areaDistribution: DashboardArea[]
}

function asObject(value: unknown): Record<string, unknown> {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new Error('The health dashboard response was invalid.')
  }
  return value as Record<string, unknown>
}

function nullableCount(value: unknown): number | null {
  if (value === null) return null
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) {
    throw new Error('The health dashboard response contained an invalid count.')
  }
  return value
}

function categories(value: unknown): DashboardCategory[] {
  if (!Array.isArray(value)) throw new Error('The health dashboard category data was invalid.')
  return value.map(item => {
    const category = asObject(item)
    if (typeof category.label !== 'string') throw new Error('The health dashboard category label was invalid.')
    const count = nullableCount(category.value)
    return { label: category.label, value: count }
  })
}

function months(value: unknown): DashboardMonth[] {
  if (!Array.isArray(value)) throw new Error('The health dashboard trend data was invalid.')
  return value.map(item => {
    const month = asObject(item)
    if (typeof month.month !== 'string') throw new Error('The health dashboard month was invalid.')
    const count = nullableCount(month.count)
    if (count === null) throw new Error('The health dashboard monthly count was invalid.')
    return { month: month.month, count }
  })
}

function areas(value: unknown): DashboardArea[] {
  if (!Array.isArray(value)) throw new Error('The health dashboard area data was invalid.')
  return value.map(item => {
    const area = asObject(item)
    if (typeof area.label !== 'string') throw new Error('The health dashboard area label was invalid.')
    const count = nullableCount(area.value)
    if (count === null) throw new Error('The health dashboard area count was invalid.')
    return { label: area.label, value: count }
  })
}

function reportDate(value: unknown): string | null {
  if (value === null) return null
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value) || Number.isNaN(Date.parse(value))) {
    throw new Error('The health dashboard report date was invalid.')
  }
  return value
}

export async function fetchHealthDashboardSummary(startDate?: string, endDate?: string): Promise<HealthDashboardSummary> {
  if (!supabase) throw new Error('Supabase is not configured. Live health statistics are unavailable.')

  const { data, error } = await supabase.rpc('health_dashboard_summary', {
    p_start_date: startDate ?? null,
    p_end_date: endDate ?? null,
  })
  if (error) throw error

  const summary = asObject(data)
  const roles: SystemRole[] = ['administrator', 'barangay_nurse']
  if (typeof summary.role !== 'string' || !roles.includes(summary.role as SystemRole)) {
    throw new Error('The health dashboard response contained an invalid role.')
  }

  return {
    role: summary.role as SystemRole,
    registeredHouseholds: nullableCount(summary.registeredHouseholds),
    activeHouseholds: nullableCount(summary.activeHouseholds),
    totalNcdRecords: nullableCount(summary.totalNcdRecords),
    totalNcdCases: nullableCount(summary.totalNcdCases),
    householdsWithLinkedNcdRecords: nullableCount(summary.householdsWithLinkedNcdRecords),
    highRiskRecords: nullableCount(summary.highRiskRecords),
    reportStartDate: reportDate(summary.reportStartDate),
    reportEndDate: reportDate(summary.reportEndDate),
    diseaseDistribution: categories(summary.diseaseDistribution),
    purokDistribution: categories(summary.purokDistribution),
    ageDistribution: categories(summary.ageDistribution),
    maintenanceDistribution: categories(summary.maintenanceDistribution),
    monthlyTrend: months(summary.monthlyTrend),
    areaDistribution: areas(summary.areaDistribution),
  }
}
