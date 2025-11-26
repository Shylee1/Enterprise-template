'use server'

import { getDashboardStats } from '../services/dashboard.service'
import type { DashboardStats } from '../types'

/**
 * Server action to get dashboard statistics
 */
export async function getDashboardStatsAction(): Promise<DashboardStats> {
  return await getDashboardStats()
}
