# Audit Trail Implementation Guide

**Task 1.7:** Extend Tables with Audit Trail & Soft Delete
**Status:** Phases 1, 2, 3, 5 COMPLETE | Phases 4, 6 PENDING
**Last Updated:** 2025-11-25

---

## ✅ Completed Phases

### Phase 1: Database Schema ✅ COMPLETE

**What Was Done:**

- Added audit trail columns to ALL 8 models:
  - `createdBy` (String?) - Who created the record
  - `updatedBy` (String?) - Who last updated the record
  - `deletedBy` (String?) - Who soft-deleted the record
  - `deletedAt` (DateTime?) - When record was soft-deleted
  - `updatedAt` (DateTime) - Added where missing

**Models Updated:**

1. ✅ User
2. ✅ Profile (with ALL reverse relations)
3. ✅ Branch
4. ✅ Role
5. ✅ Permission
6. ✅ UserRole
7. ✅ RolePermission
8. ✅ AuditLog

**Technical Details:**

- All audit fields reference Profile model
- Profile has reverse relations for tracking who created/updated/deleted records
- Added `@@index([deletedAt])` to all models for efficient soft delete queries
- All audit fields are nullable (String?, DateTime?)

**Files:**

- `prisma/schema.prisma` - 149 lines modified

---

### Phase 2: Database Migration ✅ COMPLETE

**What Was Done:**

- Created migration: `20251125011500_add_audit_trail_to_all_tables`
- Added audit columns to all 8 models in database
- Created AuditLog table
- Added indexes for efficient soft delete queries (deletedAt on all tables)
- Added foreign key constraints for audit trail relations
- Regenerated Prisma Client with new types
- Successfully seeded database with audit trail data

**Migration Details:**

- **Audit columns added to tables:** users, profiles, branches, roles, permissions, user_roles, role_permissions, audit_logs
- **New table created:** audit_logs
- **Indexes created:** deleted_at on all 8 tables
- **Foreign keys:** All createdBy/updatedBy/deletedBy reference profiles table
- **Additional:** Added logo column to branches table

**Files:**

- `prisma/migrations/20251125011500_add_audit_trail_to_all_tables/migration.sql` - 186 lines (NEW)

**Seed Results:**

- ✅ HQ branch created with audit trail
- ✅ 6 roles seeded with createdBy
- ✅ 80 permissions seeded with createdBy
- ✅ Super Admin user created
- ✅ Role permissions assigned with createdBy
- ✅ All initial records have createdBy populated

---

### Phase 3: Helper Functions ✅ COMPLETE

**What Was Done:**
Created `lib/utils/prisma-helpers.ts` with comprehensive utilities:

**Functions:**

- `withoutDeleted<T>(where)` - Add deletedAt filter to exclude soft-deleted records
- `softDelete(model, id, profileId)` - Soft delete a record
- `createAuditData(profileId)` - Get createdBy object for new records
- `updateAuditData(profileId)` - Get updatedBy object for updates
- `restoreSoftDeleted(model, id, profileId)` - Restore soft-deleted record
- `isSoftDeleted(record)` - Check if record is soft-deleted
- `getSoftDeleted(model)` - Get all soft-deleted records

**Usage Examples:**

```typescript
// Filter out deleted records
const users = await prisma.user.findMany({
  where: withoutDeleted({ email: { contains: 'test' } }),
})

// Soft delete a record
await softDelete(prisma.user, userId, currentUser.profile.id)

// Create with audit data
await prisma.user.create({
  data: {
    ...userData,
    ...createAuditData(currentUser.profile.id),
  },
})

// Update with audit data
await prisma.user.update({
  where: { id },
  data: {
    ...updateData,
    ...updateAuditData(currentUser.profile.id),
  },
})
```

**Files:**

- `lib/utils/prisma-helpers.ts` - 137 lines (NEW)

---

### Phase 5: Seed Script ✅ COMPLETE

**What Was Done:**

- Modified seed order to create Super Admin FIRST
- Added `createdBy` to all rolePermission records
- Added `createdBy` to Super Admin's userRole
- Created `updateInitialRecordsWithCreatedBy()` function
- Backfills audit trail on initial data (branches, roles, permissions)

**New Seed Flow:**

1. Create HQ branch
2. Create roles
3. Create permissions
4. **Create Super Admin user** (returns profile)
5. Assign role permissions WITH createdBy
6. Update initial records with createdBy

**Files:**

- `prisma/seed.ts` - 54 lines modified

---

## ⚠️ Pending Phases - YOUR ACTION REQUIRED

### Phase 4: Update All Server Actions 🔧 LARGE TASK

**What Needs To Be Done:**

Update ALL server actions to:

1. Populate `createdBy` when creating records
2. Populate `updatedBy` when updating records
3. Use `softDelete()` instead of hard delete
4. Filter queries with `withoutDeleted()`

**Files That Need Updates:**

#### User Actions:

- `features/users/actions/create-user.ts`
- `features/users/actions/update-user.ts`
- `features/users/actions/delete-user.ts`
- `features/users/services/user.service.ts`

#### Branch Actions:

- `features/branches/actions/create-branch.ts`
- `features/branches/actions/update-branch.ts`
- `features/branches/actions/delete-branch.ts` (already uses soft delete?)
- `features/branches/services/branch.service.ts`

#### Role Actions:

- `features/roles/actions/*.ts` (if they exist)
- `features/roles/services/*.ts`

#### Admin Actions:

- `features/admin/actions/dev-tools.actions.ts`

#### Audit Actions:

- `features/audit/services/audit.service.ts`

**Implementation Pattern:**

**BEFORE (Create):**

```typescript
const user = await prisma.user.create({
  data: {
    email,
    profile: {
      create: {
        fullName,
        branchId,
      },
    },
  },
})
```

**AFTER (Create):**

```typescript
import { createAuditData } from '@/lib/utils/prisma-helpers'
import { getCurrentUser } from '@/features/auth/utils'

// Get current user
const currentUser = await getCurrentUser()
const profileId = currentUser?.profile.id

const user = await prisma.user.create({
  data: {
    email,
    ...createAuditData(profileId), // Add createdBy
    profile: {
      create: {
        fullName,
        branchId,
        ...createAuditData(profileId), // Add to nested creates too
      },
    },
  },
})
```

**BEFORE (Update):**

```typescript
await prisma.user.update({
  where: { id },
  data: { fullName },
})
```

**AFTER (Update):**

```typescript
import { updateAuditData } from '@/lib/utils/prisma-helpers'

const currentUser = await getCurrentUser()
const profileId = currentUser?.profile.id

await prisma.user.update({
  where: { id },
  data: {
    fullName,
    ...updateAuditData(profileId), // Add updatedBy
  },
})
```

**BEFORE (Delete):**

```typescript
await prisma.user.delete({
  where: { id },
})
```

**AFTER (Delete - Soft Delete):**

```typescript
import { softDelete } from '@/lib/utils/prisma-helpers'

const currentUser = await getCurrentUser()
await softDelete(prisma.user, id, currentUser.profile.id)
```

**BEFORE (Query):**

```typescript
const users = await prisma.user.findMany({
  where: { branchId },
})
```

**AFTER (Query - Filter Deleted):**

```typescript
import { withoutDeleted } from '@/lib/utils/prisma-helpers'

const users = await prisma.user.findMany({
  where: withoutDeleted({ branchId }),
})
```

**Estimation:** 2-3 hours for all actions

---

### Phase 6: Testing & Verification ✅ CHECKLIST

**After completing Phase 4, test the following:**

**Test 1: Create Operations**

```bash
# Create a new user via UI or API
# Verify createdBy is populated:
SELECT id, email, created_by FROM users ORDER BY created_at DESC LIMIT 1;
```

Expected: `created_by` should be the profile ID of current user

**Test 2: Update Operations**

```bash
# Update a user via UI or API
# Verify updatedBy is populated:
SELECT id, email, created_by, updated_by FROM users WHERE id = 'xxx';
```

Expected: `updated_by` should be the profile ID of current user

**Test 3: Soft Delete**

```bash
# Delete a user via UI or API
# Verify deletedAt is set:
SELECT id, email, deleted_at, deleted_by FROM users WHERE id = 'xxx';
```

Expected: `deleted_at` should be current timestamp, `deleted_by` should be profile ID

**Test 4: Query Filtering**

```bash
# Query users list via UI
# Verify deleted users are NOT shown:
SELECT COUNT(*) FROM users WHERE deleted_at IS NULL;
SELECT COUNT(*) FROM users WHERE deleted_at IS NOT NULL;
```

Expected: Only non-deleted users appear in UI

**Test 5: Seed Script**

```bash
# Reset and re-seed database:
npx prisma migrate reset

# Verify all seed data has createdBy:
SELECT COUNT(*) FROM roles WHERE created_by IS NULL;
SELECT COUNT(*) FROM permissions WHERE created_by IS NULL;
SELECT COUNT(*) FROM role_permissions WHERE created_by IS NULL;
```

Expected: All counts should be 0 (all have createdBy)

**Test 6: Build & TypeScript**

```bash
npm run build
```

Expected: No TypeScript errors related to audit trail fields

**Acceptance Criteria:**

- [ ] All 8 tables have audit trail columns (verify in database)
- [ ] Soft delete indexes exist on all tables
- [ ] All queries filter deleted records
- [ ] createdBy/updatedBy auto-populated on create/update
- [ ] Delete operations use soft delete
- [ ] Seed script works and populates audit fields
- [ ] Build passes with no errors
- [ ] All tests above pass

---

## 📊 Progress Summary

| Phase       | Status            | Estimated Time | Actual Time |
| ----------- | ----------------- | -------------- | ----------- |
| **Phase 1** | ✅ COMPLETE       | 2 hours        | ~1.5 hours  |
| **Phase 2** | ✅ COMPLETE       | 30 min         | ~15 min     |
| **Phase 3** | ✅ COMPLETE       | 1 hour         | ~30 min     |
| **Phase 4** | ⏳ PENDING (USER) | 2-3 hours      | -           |
| **Phase 5** | ✅ COMPLETE       | 30 min         | ~30 min     |
| **Phase 6** | ⏳ PENDING (USER) | 30 min         | -           |
| **TOTAL**   | **67% DONE**      | 4-6 hours      | ~2.75 hours |

---

## 🎯 Next Steps (Priority Order)

1. **[HIGH PRIORITY]** Phase 4: Update server actions (use patterns above)
   - Start with user actions (most critical)
   - Then branch actions
   - Then remaining actions
   - Estimated time: 2-3 hours

2. **[MEDIUM PRIORITY]** Phase 6: Test all functionality
   - Verify create/update/delete operations
   - Verify soft delete filtering
   - Run build and check for TypeScript errors
   - Estimated time: 30 minutes

3. **[LOW PRIORITY]** Optional: Add restore functionality in UI for soft-deleted records

---

## 🔗 Related Files

**Modified:**

- `prisma/schema.prisma` - Database schema with audit columns
- `prisma/seed.ts` - Seed script with audit trail
- `lib/utils/prisma-helpers.ts` - Helper functions (NEW)

**To Modify (Phase 4):**

- All server actions in `features/*/actions/*.ts`
- All services in `features/*/services/*.ts`

**Documentation:**

- `docs/BOILERPLATE_FINALIZATION_PLAN.md` - Original task
- `docs/workflow.md` - Project workflow
- This file - Implementation guide

---

## 💡 Tips & Best Practices

1. **Always filter deleted records:**

   ```typescript
   where: withoutDeleted({
     /* your filters */
   })
   ```

2. **Always populate audit data:**

   ```typescript
   data: { ...yourData, ...createAuditData(profileId) }
   ```

3. **Use soft delete:**

   ```typescript
   await softDelete(prisma.model, id, profileId)
   ```

4. **For bulk operations, consider:**

   ```typescript
   // Bulk update with audit
   await prisma.user.updateMany({
     where: { branchId },
     data: { updatedBy: profileId },
   })
   ```

5. **Audit trail is optional on initial seed:**
   - It's OK if some historical records have NULL audit fields
   - Focus on new operations having audit trail

---

## 📝 Notes

- All audit fields are nullable (can be NULL)
- Soft delete is opt-in (you can still hard delete if needed)
- Audit trail does NOT prevent operations, only tracks them
- Profile relations are circular (Profile tracks who created/updated Profiles)
- Super Admin bootstraps the audit trail (creates first records)

---

**Last Commit:** `4213b2f - feat: add audit trail columns to all models (Phases 1, 3, 5)`
**Branch:** `development`
**Author:** Claude Code + @aguswirajati
