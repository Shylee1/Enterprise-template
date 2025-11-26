import { prisma } from '@/lib/prisma'
import { getAccessibleBranchIds } from '@/lib/rbac'
import { withoutDeleted } from '@/lib/utils/prisma-helpers'
import { UserStatus } from '@/lib/generated/prisma'
import type { DashboardStats } from '../types'

/**
 * Get dashboard statistics based on user's access level
 */
export async function getDashboardStats(): Promise<DashboardStats> {
  try {
    // Get accessible branch IDs for current user
    const accessibleBranchIds = await getAccessibleBranchIds()

    // Get total users count (in accessible branches)
    const totalUsers = await prisma.user.count({
      where: withoutDeleted({
        profile: {
          branchId: {
            in: accessibleBranchIds,
          },
        },
      }),
    })

    // Get active users count
    const activeUsers = await prisma.user.count({
      where: withoutDeleted({
        profile: {
          branchId: {
            in: accessibleBranchIds,
          },
          status: UserStatus.ACTIVE,
        },
      }),
    })

    // Get total branches count (accessible)
    const totalBranches = await prisma.branch.count({
      where: withoutDeleted({
        id: {
          in: accessibleBranchIds,
        },
      }),
    })

    // Get total roles count
    const totalRoles = await prisma.role.count({
      where: withoutDeleted({}),
    })

    return {
      totalUsers,
      activeUsers,
      totalBranches,
      totalRoles,
    }
  } catch (error) {
    console.error('Error getting dashboard stats:', error)
    // Return zero stats on error instead of throwing
    return {
      totalUsers: 0,
      activeUsers: 0,
      totalBranches: 0,
      totalRoles: 0,
    }
  }
}
