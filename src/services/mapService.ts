import { supabase } from './supabase'

export interface HouseholdMapPoint {
  source_id: string
  reference_no: string
  house_no: string
  latitude: number
  longitude: number
  area_id: number
  household_id: number | null
  disease_categories: string[]
  high_risk: boolean
  household_head: string | null
  address: string | null
  area_name: string | null
}

export async function fetchAuthorizedHouseholdMapPoints(): Promise<HouseholdMapPoint[]> {
  if (!supabase) return []

  const { data, error } = await supabase
    .from('map_household_points')
    .select('source_id,reference_no,house_no,latitude,longitude,area_id,household_id,disease_categories,high_risk,household_head,address,area_name')
    .order('reference_no')

  if (error) throw error
  return (data ?? []) as HouseholdMapPoint[]
}
