'use server';

import { revalidatePath } from 'next/cache';
import { createAdminClient } from '@/lib/supabase/admin';
import { updateUserSchema } from '@/lib/validation/user.schema';
import { updateUser } from '../services';
import { checkPermission } from '@/lib/rbac';
import { PermissionScope } from '@/lib/generated/prisma';
import type { ActionResult } from '@/features/auth/types';

export async function updateUserAction(userId: string, data: any): Promise<ActionResult> {
  try {
    // Check permission
    const hasPermission = await checkPermission('users', 'update', PermissionScope.BRANCH);

    if (!hasPermission) {
      return {
        success: false,
        error: 'Unauthorized: You do not have permission to update users',
      };
    }

    // Validate input
    const validation = updateUserSchema.safeParse(data);

    if (!validation.success) {
      return {
        success: false,
        error: 'Invalid input',
        errors: validation.error.flatten().fieldErrors,
      };
    }

    const { email, fullName, phone, branchId, roleIds, status, avatar } = validation.data;

    // Update user in database
    await updateUser(userId, {
      email,
      fullName,
      phone,
      branchId,
      roleIds,
      status,
      avatar,
    });

    // Update email in Supabase Auth if changed
    if (email) {
      const supabase = createAdminClient();

      const { error: authError } = await supabase.auth.admin.updateUserById(userId, {
        email,
      });

      if (authError) {
        console.error('Error updating email in Supabase Auth:', authError);
        // Don't fail the whole operation if auth update fails
      }
    }

    revalidatePath('/users');
    revalidatePath(`/users/${userId}`);

    return {
      success: true,
      message: 'User updated successfully',
    };
  } catch (error) {
    console.error('Error in updateUserAction:', error);

    if (error instanceof Error) {
      return {
        success: false,
        error: error.message,
      };
    }

    return {
      success: false,
      error: 'An unexpected error occurred',
    };
  }
}
