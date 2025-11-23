# 🎯 BRANCH MANAGEMENT BOILERPLATE - FINALIZATION PLAN

**Project:** Next.js Branch Management Boilerplate
**Current Score:** 68/100
**Target Score:** 88/100 (Release-ready)
**Timeline:** 4 weeks (50-70 hours)
**Status:** Planning Phase

---

## 📊 EXECUTIVE SUMMARY

### Current State

- **Strengths:** Solid RBAC, branch hierarchy, audit logging, real-time updates, E2E tests
- **Gaps:** Documentation, theme system, developer experience tools, security hardening
- **Verdict:** Excellent foundation, needs finishing touches

### Goal

Transform from working project → production-ready, reusable boilerplate

### Success Criteria

- [ ] Readiness score ≥ 85/100
- [ ] New developer can setup in < 30 minutes
- [ ] Complete documentation (README, API, deployment)
- [ ] Theme toggle functional
- [ ] Consistent code formatting
- [ ] Security headers configured
- [ ] All P0 tasks completed

---

## 📅 4-WEEK TIMELINE OVERVIEW

| Week       | Focus                  | Tasks      | Score Target | Hours  |
| ---------- | ---------------------- | ---------- | ------------ | ------ |
| **Week 1** | Critical Fixes         | 9 P0 tasks | 75/100       | 18-25h |
| **Week 2** | Essential Features     | 5 P1 tasks | 82/100       | 18-24h |
| **Week 3** | Quality & Polish       | 4 P2 tasks | 88/100       | 12-16h |
| **Week 4** | Documentation & Launch | 4 tasks    | Release ✅   | 8-12h  |

**Total:** 56-77 hours

---

## 🔴 WEEK 1: CRITICAL FIXES (P0)

**Goal:** Fix blocking issues, reach 75/100 score
**Time:** 12-16 hours

### Task 1.1: Create Environment Template ⚡

**Priority:** P0 (BLOCKER)
**Time:** 10 minutes
**Impact:** HIGH - Users can't setup without this

**Current State:** `.env` exists but no template
**Problem:** New users don't know what variables to configure

**Action Items:**

- [ ] Create `.env.example` file
- [ ] Add all required variables with placeholders
- [ ] Add comments explaining each variable
- [ ] Document in README

**Template Structure:**

```bash
# Database
DATABASE_URL="postgresql://..."

# Supabase
NEXT_PUBLIC_SUPABASE_URL="https://xxx.supabase.co"
NEXT_PUBLIC_SUPABASE_ANON_KEY="eyJxxx..."
SUPABASE_SERVICE_ROLE_KEY="eyJxxx..."

# Supabase Storage (optional)
NEXT_PUBLIC_SUPABASE_STORAGE_URL="https://xxx.supabase.co/storage/v1"

# App (optional)
NEXT_PUBLIC_APP_URL="http://localhost:3000"
```

**Acceptance Criteria:**

- [ ] File exists at root
- [ ] All variables documented
- [ ] No sensitive values included
- [ ] README references it

---

### Task 1.2: Implement Theme System (Dark/Light) 🌓

**Priority:** P0 (CRITICAL)
**Time:** 2-3 hours
**Impact:** HIGH - Expected feature in modern apps

**Current State:**

- ✅ `next-themes` package installed
- ✅ Dark mode CSS variables configured
- ❌ ThemeProvider not in layout
- ❌ No toggle component

**Action Items:**

**Step 1: Setup Provider (30 min)**

- [ ] Import ThemeProvider in `app/layout.tsx`
- [ ] Wrap children with provider
- [ ] Configure attribute="class" and defaultTheme="system"

```typescript
// app/layout.tsx
import { ThemeProvider } from 'next-themes'

export default function RootLayout({ children }) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body>
        <ThemeProvider attribute="class" defaultTheme="system" enableSystem>
          {children}
        </ThemeProvider>
      </body>
    </html>
  )
}
```

**Step 2: Create Theme Toggle Component (1 hour)**

- [ ] Create `components/theme-toggle.tsx`
- [ ] Use Sun/Moon icons from lucide-react
- [ ] Add system/light/dark options
- [ ] Style with shadcn/ui Button + DropdownMenu

**Step 3: Add to Header (30 min)**

- [ ] Import in dashboard layout
- [ ] Place in header next to user menu
- [ ] Test theme switching
- [ ] Verify persistence

**Step 4: Test Dark Mode (30 min)**

- [ ] Check all pages render correctly
- [ ] Verify colors use theme variables
- [ ] Test system preference detection
- [ ] Test persistence across sessions

**Acceptance Criteria:**

- [ ] Theme toggle visible in header
- [ ] Light/dark/system modes work
- [ ] Preference persists on reload
- [ ] All pages respect theme
- [ ] No flash of unstyled content

---

### Task 1.3: Add Error Boundaries 🛡️

**Priority:** P0 (CRITICAL)
**Time:** 2 hours
**Impact:** HIGH - Prevents app crashes

**Current State:** No error boundaries (uncaught errors crash app)

**Action Items:**

**Step 1: Global Error Boundary (1 hour)**

- [ ] Create `app/error.tsx` (app-level)
- [ ] Add error UI with retry button
- [ ] Log errors to console
- [ ] Add error tracking hook (optional)

```typescript
// app/error.tsx
'use client'

import { useEffect } from 'react'
import { Button } from '@/components/ui/button'

export default function Error({
  error,
  reset,
}: {
  error: Error & { digest?: string }
  reset: () => void
}) {
  useEffect(() => {
    console.error('App error:', error)
    // TODO: Log to error tracking service (Sentry, etc.)
  }, [error])

  return (
    <div className="flex min-h-screen flex-col items-center justify-center">
      <h2 className="mb-4 text-2xl font-bold">Something went wrong!</h2>
      <Button onClick={reset}>Try again</Button>
    </div>
  )
}
```

**Step 2: Feature-level Error Boundaries (1 hour)**

- [ ] Add `error.tsx` to critical routes:
  - `app/(dashboard)/users/error.tsx`
  - `app/(dashboard)/branches/error.tsx`
  - `app/(dashboard)/admin/error.tsx`
- [ ] Customize error messages per feature
- [ ] Add navigation back to safety

**Acceptance Criteria:**

- [ ] Errors don't crash entire app
- [ ] User sees friendly error message
- [ ] Errors logged for debugging
- [ ] Reset functionality works

---

### Task 1.4: Setup Prettier + Git Hooks (Husky) 🎨

**Priority:** P0 (CRITICAL)
**Time:** 1 hour
**Impact:** MEDIUM - Code consistency

**Current State:** No Prettier, no git hooks

**Action Items:**

**Step 1: Install Dependencies (5 min)**

```bash
pnpm add -D prettier husky lint-staged
npx husky init
```

**Step 2: Configure Prettier (15 min)**

- [ ] Create `.prettierrc.json`

```json
{
  "semi": false,
  "singleQuote": true,
  "tabWidth": 2,
  "trailingComma": "es5",
  "printWidth": 100,
  "plugins": ["prettier-plugin-tailwindcss"]
}
```

- [ ] Create `.prettierignore`

```
node_modules
.next
dist
build
coverage
*.lock
*.log
```

**Step 3: Setup Git Hooks (20 min)**

- [ ] Configure `.husky/pre-commit`:

```bash
npx lint-staged
```

- [ ] Configure `lint-staged` in `package.json`:

```json
"lint-staged": {
  "*.{js,jsx,ts,tsx}": ["eslint --fix", "prettier --write"],
  "*.{json,md,mdx}": ["prettier --write"]
}
```

**Step 4: Format Existing Code (20 min)**

- [ ] Run `pnpm prettier --write .`
- [ ] Fix any ESLint issues
- [ ] Commit formatted code

**Acceptance Criteria:**

- [ ] Prettier formats on save (VS Code)
- [ ] Pre-commit hook runs on commit
- [ ] Code is consistently formatted
- [ ] Build still passes

---

### Task 1.5: Add Loading States & Skeletons 💫

**Priority:** P0 (CRITICAL)
**Time:** 3-4 hours
**Impact:** MEDIUM - User experience

**Current State:** Skeleton component exists but not used consistently

**Action Items:**

**Step 1: Create Loading UI Components (1 hour)**

- [ ] `components/loading/table-skeleton.tsx`
- [ ] `components/loading/form-skeleton.tsx`
- [ ] `components/loading/card-skeleton.tsx`
- [ ] `components/loading/page-skeleton.tsx`

**Step 2: Add loading.tsx Files (2 hours)**

- [ ] `app/(dashboard)/loading.tsx` (dashboard main)
- [ ] `app/(dashboard)/users/loading.tsx`
- [ ] `app/(dashboard)/branches/loading.tsx`
- [ ] `app/(dashboard)/admin/loading.tsx`
- [ ] `app/(dashboard)/audit-logs/loading.tsx`

**Step 3: Add Suspense Boundaries (1 hour)**

- [ ] Wrap async components in Suspense
- [ ] Add fallback skeletons
- [ ] Test loading states

**Acceptance Criteria:**

- [ ] All routes show loading UI
- [ ] Skeletons match actual content layout
- [ ] No flash of empty content
- [ ] Smooth transitions

---

### Task 1.6: Fix Permission Constants Bug 🐛

**Priority:** P0 (BLOCKER)
**Time:** 30 minutes
**Impact:** LOW - But technically incorrect

**Current State:** References non-existent 'tickets' and 'reports' tables

**File:** `lib/rbac/permissions.ts` (lines 149-198)

**Action Items:**

- [ ] Remove `TICKET_PERMISSIONS` constant
- [ ] Remove `REPORT_PERMISSIONS` constant
- [ ] Remove from `ALL_PERMISSIONS` array
- [ ] Update permission seeding script
- [ ] Run `pnpm prisma db seed` to verify
- [ ] Update tests if needed

**Acceptance Criteria:**

- [ ] No references to tickets/reports
- [ ] Seed script works
- [ ] Tests pass
- [ ] Permission matrix doesn't show them

---

### Task 1.7: Extend Tables with Audit Trail & Soft Delete 🗄️

**Priority:** P0 (CRITICAL)
**Time:** 4-6 hours
**Impact:** HIGH - Database consistency & ERP integration prep

**Current State:** Current tables missing comprehensive audit trail pattern
**Requirement:** ERP integration requires audit columns on ALL tables

**Action Items:**

**Step 1: Update Prisma Schema (2 hours)**
Reference: `docs/CLI_IMPLEMENTATION_GUIDE.md` line 380-397

- [ ] Add audit trail columns to ALL existing models:

  ```prisma
  // Mandatory Audit Trail (ALL tables)
  createdBy   String?   @map("created_by")
  updatedBy   String?   @map("updated_by")
  deletedBy   String?   @map("deleted_by")
  createdAt   DateTime  @default(now()) @map("created_at")
  updatedAt   DateTime  @updatedAt @map("updated_at")
  deletedAt   DateTime? @map("deleted_at")

  // Relations
  createdByProfile Profile? @relation("ModelCreatedBy", fields: [createdBy], references: [id])
  updatedByProfile Profile? @relation("ModelUpdatedBy", fields: [updatedBy], references: [id])
  deletedByProfile Profile? @relation("ModelDeletedBy", fields: [deletedBy], references: [id])

  // Mandatory Soft Delete Index
  @@index([deletedAt])
  ```

- [ ] Apply to these models:
  - profiles (extend existing)
  - branches (extend existing)
  - roles (add audit columns)
  - permissions (add audit columns)
  - userRoles (add audit columns)
  - rolePermissions (add audit columns)
  - auditLogs (has some, standardize)

**Step 2: Generate & Run Migration (30 min)**

- [ ] Run `npx prisma migrate dev --name add_audit_trail_to_all_tables`
- [ ] Verify migration SQL
- [ ] Apply to database
- [ ] Verify columns added

**Step 3: Update Application Code (2-3 hours)**

- [ ] Update all server actions to populate createdBy/updatedBy
- [ ] Implement soft delete helper functions:

  ```typescript
  // lib/prisma-helpers.ts
  export function withoutDeleted<T>(where: T): T & { deletedAt: null } {
    return { ...where, deletedAt: null }
  }

  export async function softDelete(model: any, id: string, userId: string) {
    return model.update({
      where: { id },
      data: { deletedBy: userId, deletedAt: new Date() },
    })
  }
  ```

- [ ] Update all queries to filter `deletedAt: null`
- [ ] Update delete actions to use soft delete
- [ ] Update TypeScript types

**Step 4: Update Seed Script (30 min)**

- [ ] Populate createdBy/updatedBy in seed data
- [ ] Use Super Admin ID as creator
- [ ] Test seed script runs successfully

**Step 5: Test Audit Trail (30 min)**

- [ ] Create test user → verify createdBy populated
- [ ] Update test user → verify updatedBy populated
- [ ] Delete test user → verify deletedAt set
- [ ] Query users → verify deleted users excluded
- [ ] Check audit_logs table → verify all tracked

**Acceptance Criteria:**

- [ ] All 8 tables have audit trail columns
- [ ] Soft delete indexes on all tables
- [ ] All queries filter deleted records
- [ ] createdBy/updatedBy auto-populated
- [ ] Delete operations use soft delete
- [ ] Seed script works with new columns
- [ ] Build passes, no TypeScript errors

---

### Task 1.8: Implement Branch Depth Validation 🌳

**Priority:** P0 (CRITICAL)
**Time:** 2-3 hours
**Impact:** MEDIUM - Prevent infinite hierarchy

**Current State:** No depth limit on branch hierarchy (potential for infinite nesting)
**Requirement:** Configurable maximum branch depth for stability

**Action Items:**

**Step 1: Add Configuration (15 min)**

- [ ] Add to `.env.example`:
  ```bash
  # Branch Hierarchy Configuration
  # Maximum depth for branch hierarchy (prevents infinite nesting)
  # Default: 5 levels (HQ → Region → Branch → Sub-Branch → Team)
  MAX_BRANCH_DEPTH="5"
  ```
- [ ] Add to actual `.env` with default value `5`
- [ ] Create config file `lib/config/branch.config.ts`:
  ```typescript
  export const BRANCH_CONFIG = {
    MAX_DEPTH: parseInt(process.env.MAX_BRANCH_DEPTH || '5', 10),
  }
  ```

**Step 2: Create Depth Calculation Utility (1 hour)**

- [ ] Create `lib/utils/branch-hierarchy.ts`:

  ```typescript
  /**
   * Calculate depth of a branch in hierarchy
   * Recursively traverses parent chain
   */
  export async function calculateBranchDepth(branchId: string | null): Promise<number> {
    if (!branchId) return 0

    const branch = await prisma.branch.findUnique({
      where: { id: branchId },
      select: { parentId: true },
    })

    if (!branch?.parentId) return 1

    return 1 + (await calculateBranchDepth(branch.parentId))
  }

  /**
   * Validate branch depth doesn't exceed limit
   */
  export async function validateBranchDepth(
    parentId: string | null
  ): Promise<{ valid: boolean; depth: number; maxDepth: number }> {
    const depth = await calculateBranchDepth(parentId)
    const maxDepth = BRANCH_CONFIG.MAX_DEPTH

    return {
      valid: depth < maxDepth,
      depth: depth + 1, // +1 for new branch
      maxDepth,
    }
  }
  ```

**Step 3: Add Validation to Branch Actions (1 hour)**

- [ ] Update `features/branches/actions/branch.actions.ts`:

  ```typescript
  export async function createBranchAction(input: CreateBranchInput) {
    // ... existing permission checks ...

    // NEW: Validate branch depth
    const depthCheck = await validateBranchDepth(input.parentId)
    if (!depthCheck.valid) {
      return {
        success: false,
        error: `Maximum branch depth (${depthCheck.maxDepth}) exceeded. Current depth would be ${depthCheck.depth}.`,
      }
    }

    // ... continue with creation ...
  }

  export async function updateBranchAction(id: string, input: UpdateBranchInput) {
    // ... existing checks ...

    // NEW: If changing parent, validate depth
    if (input.parentId !== undefined) {
      const depthCheck = await validateBranchDepth(input.parentId)
      if (!depthCheck.valid) {
        return {
          success: false,
          error: `Maximum branch depth (${depthCheck.maxDepth}) exceeded. Moving this branch would create depth ${depthCheck.depth}.`,
        }
      }
    }

    // ... continue with update ...
  }
  ```

**Step 4: Add UI Feedback (30 min)**

- [ ] Update branch form to show current depth
- [ ] Show warning when approaching max depth
- [ ] Disable parent selection when at max depth
- [ ] Add tooltip explaining depth limit

**Step 5: Add Validation Tests (30 min)**

- [ ] Test creating branch at max depth fails
- [ ] Test creating branch under max depth succeeds
- [ ] Test moving branch exceeding depth fails
- [ ] Test depth calculation accuracy
- [ ] Test with MAX_BRANCH_DEPTH=0 (unlimited)

**Acceptance Criteria:**

- [ ] MAX_BRANCH_DEPTH config in .env.example
- [ ] Branch depth calculated correctly
- [ ] Create branch validates depth
- [ ] Update branch validates depth
- [ ] User-friendly error messages
- [ ] UI shows current depth
- [ ] Setting to 0 disables limit
- [ ] Tests pass

---

### Task 1.9: Write Comprehensive README 📖

**Priority:** P0 (BLOCKER)
**Time:** 4-6 hours
**Impact:** CRITICAL - First impression

**Current State:** Generic Next.js README (37 lines)

**Action Items:**

**Section 1: Project Overview (30 min)**

- [ ] Add project logo/banner
- [ ] Write compelling description
- [ ] List key features with emojis
- [ ] Add demo link/screenshots
- [ ] Add badges (build status, version, license)

**Section 2: Features Deep Dive (1 hour)**

- [ ] Authentication & Authorization
- [ ] RBAC System (with diagram)
- [ ] Branch Management (with hierarchy example)
- [ ] Audit Logging (with examples)
- [ ] Real-time Updates
- [ ] File Upload
- [ ] Admin Dev Tools
- [ ] Testing Infrastructure

**Section 3: Tech Stack (30 min)**

- [ ] Frontend: Next.js 16, React, TypeScript, Tailwind
- [ ] Backend: Next.js Server Actions, Prisma
- [ ] Database: PostgreSQL (Supabase)
- [ ] Auth: Supabase Auth
- [ ] Storage: Supabase Storage
- [ ] Testing: Playwright
- [ ] UI: shadcn/ui
- [ ] Deployment: Vercel

**Section 4: Prerequisites (15 min)**

- [ ] Node.js 18+
- [ ] pnpm (or npm)
- [ ] PostgreSQL (or Supabase account)
- [ ] Git

**Section 5: Installation (1 hour)**

- [ ] Clone repository
- [ ] Install dependencies
- [ ] Setup environment variables (reference .env.example)
- [ ] Setup Supabase project
- [ ] Run migrations
- [ ] Seed database
- [ ] Start dev server
- [ ] Default credentials
- [ ] Troubleshooting common issues

**Section 6: Project Structure (1 hour)**

```
nextjs-branch-boilerplate/
├── app/                    # Next.js app directory
│   ├── (auth)/            # Auth routes (login, register)
│   └── (dashboard)/       # Protected dashboard routes
├── components/            # Reusable UI components
│   ├── ui/               # shadcn/ui components
│   └── [feature]/        # Feature-specific components
├── features/             # Feature modules
│   ├── auth/            # Authentication
│   ├── users/           # User management
│   ├── branches/        # Branch management
│   ├── roles/           # Role management
│   ├── audit/           # Audit logging
│   └── admin/           # Admin tools
├── lib/                  # Shared utilities
│   ├── rbac/            # RBAC system
│   └── hooks/           # Custom hooks
├── prisma/              # Database schema & migrations
└── docs/                # Documentation
```

**Section 7: Key Concepts (1 hour)**

- [ ] RBAC System (roles, permissions, scopes)
- [ ] Permission Scopes (OWN, BRANCH, REGION, ALL)
- [ ] Branch Hierarchy (HQ → Branch → Sub-branch)
- [ ] Audit Logging (automatic tracking)
- [ ] Server Actions Pattern
- [ ] Real-time Updates (Supabase Realtime)

**Section 8: Usage Guide (30 min)**

- [ ] Creating users
- [ ] Managing branches
- [ ] Assigning roles
- [ ] Using dev tools
- [ ] Running tests

**Section 9: Testing (30 min)**

- [ ] Running E2E tests
- [ ] Writing new tests
- [ ] Test coverage

**Section 10: Deployment (30 min)**

- [ ] Vercel deployment steps
- [ ] Environment variables
- [ ] Database setup
- [ ] Post-deployment checklist

**Section 11: Contributing (15 min)**

- [ ] Contribution guidelines
- [ ] Code style
- [ ] PR process
- [ ] Issue reporting

**Section 12: License & Credits (15 min)**

- [ ] License type (MIT recommended)
- [ ] Credits (shadcn/ui, Vercel, Supabase)
- [ ] Author info

**Acceptance Criteria:**

- [ ] README is 500+ lines
- [ ] All sections complete
- [ ] Screenshots included
- [ ] Setup instructions tested
- [ ] Links work
- [ ] Markdown renders correctly

---

### Week 1 Summary

**Tasks Completed:** 9 P0 tasks
**Time Invested:** 18-25 hours
**Score Improvement:** 68 → 75 (+7 points)

**Deliverables:**

- ✅ .env.example template
- ✅ Functional theme toggle
- ✅ Error boundaries
- ✅ Prettier + git hooks
- ✅ Loading states
- ✅ Clean permission constants
- ✅ **Audit trail on ALL tables (ERP-ready)**
- ✅ **Branch depth validation**
- ✅ Comprehensive README

**Result:** Project is now **usable as boilerplate** and **ERP-integration ready**

---

## 🟡 WEEK 2: ESSENTIAL FEATURES (P1)

**Goal:** Add production-critical features, reach 82/100 score
**Time:** 18-24 hours

### Task 2.1: Create Deployment Guide 🚀

**Priority:** P1 (ESSENTIAL)
**Time:** 2-3 hours
**Impact:** HIGH - Users need to deploy

**Action Items:**

**Create `docs/DEPLOYMENT.md` with:**

- [ ] Vercel deployment (step-by-step)
- [ ] Environment variables checklist
- [ ] Supabase project setup
- [ ] Database migration guide
- [ ] Storage bucket configuration
- [ ] Domain setup (optional)
- [ ] Post-deployment verification
- [ ] Troubleshooting
- [ ] Rollback procedures

**Acceptance Criteria:**

- [ ] Someone can deploy following the guide
- [ ] All steps documented
- [ ] Screenshots included
- [ ] Common issues covered

**Time:** 2-3 hours

---

### Task 2.2: Document All Server Actions (API Reference) 📚

**Priority:** P1 (ESSENTIAL)
**Time:** 4-6 hours
**Impact:** HIGH - Developers need API docs

**Action Items:**

**Create `docs/API_REFERENCE.md` with:**

**For each server action, document:**

- Function signature
- Input schema (Zod)
- Output schema
- Permission requirements
- Usage example
- Error responses
- Related actions

**Actions to document:**

- Auth actions (login, register, logout)
- User actions (create, read, update, delete)
- Branch actions (create, read, update, delete, hierarchy)
- Role actions (create, read, update, delete)
- Permission actions (read, update)
- Audit log actions (read)
- Upload actions (avatar, logo)
- Dev tools actions (seed, reset, permission matrix)

**Format:**

````markdown
### createUserAction

**Location:** `features/users/actions/user.actions.ts`

**Description:** Creates a new user with profile and role assignments

**Permissions Required:**

- `users:create:ALL` (Super Admin / Regional Manager)
- `users:create:BRANCH` (Branch Manager - same branch only)

**Input Schema:**

```typescript
{
  email: string,
  password: string,
  fullName: string,
  phone?: string,
  branchId: string,
  roleIds: string[]
}
```
````

**Output:**

```typescript
ActionResult<{ userId: string }>
```

**Usage:**

```typescript
const result = await createUserAction(formData)
```

**Errors:**

- Email already exists
- Invalid branch ID
- Permission denied
- Role level validation failed

````

**Acceptance Criteria:**
- [ ] All server actions documented
- [ ] Examples provided
- [ ] Permissions clear
- [ ] Error cases covered

**Time:** 4-6 hours

---

### Task 2.3: Configure Security Headers 🔒
**Priority:** P1 (ESSENTIAL)
**Time:** 1-2 hours
**Impact:** MEDIUM - Security best practice

**Action Items:**

**Update `next.config.ts`:**
```typescript
const nextConfig = {
  headers: async () => [
    {
      source: '/(.*)',
      headers: [
        {
          key: 'X-Frame-Options',
          value: 'DENY'
        },
        {
          key: 'X-Content-Type-Options',
          value: 'nosniff'
        },
        {
          key: 'Referrer-Policy',
          value: 'strict-origin-when-cross-origin'
        },
        {
          key: 'Permissions-Policy',
          value: 'camera=(), microphone=(), geolocation=()'
        },
        {
          key: 'X-XSS-Protection',
          value: '1; mode=block'
        }
      ]
    }
  ]
}
````

**Tasks:**

- [ ] Add security headers to next.config.ts
- [ ] Test headers with securityheaders.com
- [ ] Document in README
- [ ] Add CSP (Content Security Policy) if needed

**Acceptance Criteria:**

- [ ] Headers present in response
- [ ] Security scan passes
- [ ] No broken functionality

**Time:** 1-2 hours

---

### Task 2.4: Implement Rate Limiting ⏱️

**Priority:** P1 (ESSENTIAL)
**Time:** 2-3 hours
**Impact:** MEDIUM - Prevent abuse

**Current State:** No rate limiting (vulnerable to brute force)

**Action Items:**

**Step 1: Install Dependencies**

```bash
pnpm add @upstash/ratelimit @upstash/redis
```

**Step 2: Setup Rate Limiter**

- [ ] Create `lib/rate-limit.ts`
- [ ] Configure limits (e.g., 10 req/min for login)
- [ ] Create middleware helper

**Step 3: Apply to Critical Routes**

- [ ] Login action (10 req/10min per IP)
- [ ] Register action (5 req/hour per IP)
- [ ] Password reset (3 req/hour per email)
- [ ] Create user (20 req/min per user)

**Step 4: Add User Feedback**

- [ ] Return rate limit errors
- [ ] Show "Too many requests" message
- [ ] Include retry-after header

**Acceptance Criteria:**

- [ ] Rate limits enforced
- [ ] User-friendly error messages
- [ ] Headers indicate limits
- [ ] Documented in API reference

**Time:** 2-3 hours

---

### Task 2.5: Implement Notification System 🔔

**Priority:** P1 (ESSENTIAL)
**Time:** 10-12 hours
**Impact:** HIGH - Expected feature

**Current State:** Plan exists but not implemented

**Reference:** `docs/future/notification-system-plan.md`

**Action Items:**

**Phase 1: Database Schema (1 hour)**

- [ ] Add notifications table to Prisma schema
- [ ] Run migration
- [ ] Seed sample notifications

**Phase 2: Backend (3 hours)**

- [ ] Create notification service
- [ ] Create notification actions (read, mark as read, delete)
- [ ] Add permission checks
- [ ] Create notification generator helpers

**Phase 3: Real-time Integration (2 hours)**

- [ ] Setup Supabase Realtime for notifications
- [ ] Create useNotifications hook
- [ ] Handle real-time delivery

**Phase 4: UI Components (4 hours)**

- [ ] Create bell icon with unread badge
- [ ] Create notification dropdown
- [ ] Create full notifications page
- [ ] Add empty states
- [ ] Add loading states

**Phase 5: Notification Triggers (2 hours)**

- [ ] New user created → Notify admins
- [ ] Role changed → Notify user
- [ ] Branch created → Notify regional managers
- [ ] Permission changed → Notify affected users
- [ ] Audit log critical events → Notify super admins

**Acceptance Criteria:**

- [ ] Bell icon in header with badge
- [ ] Dropdown shows recent notifications
- [ ] Full page lists all notifications
- [ ] Real-time delivery works
- [ ] Mark as read functionality
- [ ] Notification preferences (future)

**Time:** 10-12 hours

---

### Week 2 Summary

**Tasks Completed:** 5 P1 tasks
**Time Invested:** 18-24 hours
**Score Improvement:** 75 → 82 (+7 points)

**Deliverables:**

- ✅ Deployment guide
- ✅ API documentation
- ✅ Security headers
- ✅ Rate limiting
- ✅ Notification system

**Result:** Project is **production-ready** with security

---

## 🟢 WEEK 3: QUALITY & POLISH (P2)

**Goal:** Professional polish, reach 88/100 score
**Time:** 12-16 hours

### Task 3.1: Add Unit Tests 🧪

**Priority:** P2 (QUALITY)
**Time:** 8-10 hours
**Impact:** MEDIUM - Code confidence

**Current State:** Only E2E tests exist

**Action Items:**

**Step 1: Setup Testing Framework (1 hour)**

- [ ] Install Vitest: `pnpm add -D vitest @vitejs/plugin-react`
- [ ] Configure `vitest.config.ts`
- [ ] Add test scripts to package.json
- [ ] Setup test utilities

**Step 2: Test RBAC Functions (3 hours)**

- [ ] Test `hasPermission()` - all scope combinations
- [ ] Test `canAccessBranch()` - hierarchy logic
- [ ] Test `checkRoleLevel()` - level validation
- [ ] Test permission inheritance
- [ ] Test edge cases

**Step 3: Test Services (3 hours)**

- [ ] Test audit service (create, read)
- [ ] Test upload service (avatar, logo)
- [ ] Test permission service
- [ ] Mock Supabase client

**Step 4: Test Utilities (2 hours)**

- [ ] Test validation schemas (Zod)
- [ ] Test helper functions
- [ ] Test custom hooks (if extractable)

**Step 5: Add Coverage Report (1 hour)**

- [ ] Configure coverage in vitest.config
- [ ] Add coverage script
- [ ] Aim for 70%+ coverage on critical code
- [ ] Add coverage badge to README

**Acceptance Criteria:**

- [ ] 50+ unit tests
- [ ] RBAC logic fully tested
- [ ] Services tested with mocks
- [ ] Tests run in CI
- [ ] Coverage > 70%

**Time:** 8-10 hours

---

### Task 3.2: Add Performance Monitoring 📊

**Priority:** P2 (QUALITY)
**Time:** 2-3 hours
**Impact:** LOW - Nice to have

**Action Items:**

**Option A: Vercel Analytics (Easiest)**

- [ ] Install `@vercel/analytics`
- [ ] Add to root layout
- [ ] Enable in Vercel dashboard
- [ ] Document in README

**Option B: Sentry (Most Comprehensive)**

- [ ] Install `@sentry/nextjs`
- [ ] Configure `sentry.client.config.ts`
- [ ] Configure `sentry.server.config.ts`
- [ ] Add error tracking
- [ ] Add performance monitoring
- [ ] Document in README

**Acceptance Criteria:**

- [ ] Analytics integrated
- [ ] Errors tracked
- [ ] Performance metrics visible
- [ ] Privacy compliant
- [ ] Documented

**Time:** 2-3 hours

---

### Task 3.3: Add Email Service Integration 📧

**Priority:** P2 (QUALITY)
**Time:** 4-6 hours
**Impact:** MEDIUM - Common need

**Action Items:**

**Step 1: Choose Provider**

- [ ] Resend (recommended - modern, simple)
- [ ] SendGrid (alternative)
- [ ] Postmark (alternative)

**Step 2: Setup Email Service (2 hours)**

- [ ] Install email SDK
- [ ] Create email service (`lib/email.ts`)
- [ ] Add email templates
- [ ] Configure SMTP/API credentials

**Step 3: Create Email Templates (2 hours)**

- [ ] Welcome email (new user)
- [ ] Password reset
- [ ] Role change notification
- [ ] Account suspended
- [ ] Weekly digest (optional)

**Step 4: Integrate with Actions (2 hours)**

- [ ] Send welcome on user creation
- [ ] Send reset link on password reset
- [ ] Send notification on role change
- [ ] Add email to notification system

**Acceptance Criteria:**

- [ ] Email service configured
- [ ] Templates created
- [ ] Emails sent on key events
- [ ] Unsubscribe link included
- [ ] Documented

**Time:** 4-6 hours

---

### Task 3.4: Setup VS Code Workspace 💻

**Priority:** P2 (DX)
**Time:** 1 hour
**Impact:** LOW - Developer experience

**Action Items:**

**Create `.vscode/settings.json`:**

```json
{
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  "editor.codeActionsOnSave": {
    "source.fixAll.eslint": true
  },
  "typescript.tsdk": "node_modules/typescript/lib",
  "typescript.enablePromptUseWorkspaceTsdk": true
}
```

**Create `.vscode/extensions.json`:**

```json
{
  "recommendations": [
    "esbenp.prettier-vscode",
    "dbaeumer.vscode-eslint",
    "bradlc.vscode-tailwindcss",
    "prisma.prisma",
    "ms-playwright.playwright"
  ]
}
```

**Create `.vscode/launch.json`:**

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Next.js: debug server-side",
      "type": "node-terminal",
      "request": "launch",
      "command": "pnpm dev"
    }
  ]
}
```

**Acceptance Criteria:**

- [ ] VS Code settings committed
- [ ] Extensions recommended
- [ ] Debug config works
- [ ] Documented in README

**Time:** 1 hour

---

### Week 3 Summary

**Tasks Completed:** 4 P2 tasks
**Time Invested:** 12-16 hours
**Score Improvement:** 82 → 88 (+6 points)

**Deliverables:**

- ✅ Unit tests (70%+ coverage)
- ✅ Performance monitoring
- ✅ Email integration
- ✅ VS Code workspace

**Result:** Project is **polished and professional**

---

## 🎉 WEEK 4: DOCUMENTATION & LAUNCH

**Goal:** Final polish and release
**Time:** 8-12 hours

### Task 4.1: Add Legal & Contributing Docs ⚖️

**Priority:** P1 (ESSENTIAL)
**Time:** 1 hour

**Action Items:**

**Create `LICENSE`:**

- [ ] Choose license (MIT recommended)
- [ ] Add to root
- [ ] Include copyright year + author

**Create `CONTRIBUTING.md`:**

- [ ] Contribution guidelines
- [ ] Code style guide
- [ ] PR process
- [ ] Issue templates
- [ ] Code of conduct

**Create `CHANGELOG.md`:**

- [ ] Version 1.0.0 initial release
- [ ] List major features
- [ ] Follow Keep a Changelog format

**Acceptance Criteria:**

- [ ] License chosen
- [ ] Contributing guide complete
- [ ] Changelog initialized

**Time:** 1 hour

---

### Task 4.2: Create Architecture Diagrams 📐

**Priority:** P1 (ESSENTIAL)
**Time:** 2-3 hours

**Action Items:**

**Update `docs/architecture.md` with:**

**Diagrams to create:**

- [ ] System architecture diagram (Mermaid)
- [ ] Database schema diagram (dbdiagram.io)
- [ ] RBAC flow diagram
- [ ] Branch hierarchy diagram
- [ ] Authentication flow
- [ ] Real-time update flow

**Tools:**

- Mermaid (for inline diagrams)
- dbdiagram.io (for database ERD)
- Excalidraw (for hand-drawn style)

**Acceptance Criteria:**

- [ ] All diagrams created
- [ ] Embedded in architecture.md
- [ ] Clear and professional
- [ ] Accessible (alt text)

**Time:** 2-3 hours

---

### Task 4.3: Setup Storybook (Optional) 📖

**Priority:** P2 (QUALITY)
**Time:** 6-8 hours
**Impact:** LOW - For component library showcase

**Action Items:**

**Step 1: Install Storybook**

```bash
npx storybook@latest init
```

**Step 2: Configure for Next.js 16**

- [ ] Update .storybook/main.ts
- [ ] Configure Tailwind CSS
- [ ] Setup shadcn/ui imports

**Step 3: Write Stories**

- [ ] Button variants
- [ ] Form components
- [ ] Card layouts
- [ ] Navigation components
- [ ] Data tables

**Step 4: Deploy Storybook**

- [ ] Build storybook
- [ ] Deploy to Chromatic or Vercel
- [ ] Add link to README

**Acceptance Criteria:**

- [ ] Storybook runs locally
- [ ] 20+ component stories
- [ ] Deployed and accessible
- [ ] Documented

**Time:** 6-8 hours (OPTIONAL - can skip)

---

### Task 4.4: Create Video Tutorial 🎥

**Priority:** P3 (MARKETING)
**Time:** 2-3 hours
**Impact:** MEDIUM - User acquisition

**Action Items:**

**Create 10-15 minute video:**

- [ ] Project overview
- [ ] Setup walkthrough
- [ ] Key features demo
- [ ] RBAC system explanation
- [ ] Deployment process

**Platform:** YouTube, Vimeo, or Loom

**Script:**

1. Introduction (1 min)
2. Setup process (3 min)
3. Features walkthrough (5 min)
4. Customization guide (3 min)
5. Deployment (2 min)
6. Conclusion + links (1 min)

**Acceptance Criteria:**

- [ ] Video recorded
- [ ] Uploaded to platform
- [ ] Link in README
- [ ] Clear audio + video

**Time:** 2-3 hours (OPTIONAL)

---

### Task 4.5: Final Quality Checklist ✅

**Priority:** P0 (CRITICAL)
**Time:** 2-3 hours

**Pre-Release Checklist:**

**Code Quality:**

- [ ] All tests pass
- [ ] No console.errors in production
- [ ] No TODO/FIXME comments
- [ ] No commented-out code
- [ ] TypeScript strict mode errors = 0
- [ ] ESLint warnings = 0
- [ ] Build succeeds
- [ ] No unused dependencies

**Documentation:**

- [ ] README complete
- [ ] API docs complete
- [ ] Deployment guide complete
- [ ] Architecture docs complete
- [ ] All links work
- [ ] Screenshots up-to-date

**Functionality:**

- [ ] Login works
- [ ] Logout works
- [ ] User CRUD works
- [ ] Branch CRUD works
- [ ] Role CRUD works
- [ ] Permissions work correctly
- [ ] Audit logs record properly
- [ ] File upload works
- [ ] Real-time updates work
- [ ] Theme toggle works
- [ ] Notifications work
- [ ] Dev tools work

**Security:**

- [ ] Environment variables not committed
- [ ] Security headers configured
- [ ] Rate limiting works
- [ ] RBAC enforced on all actions
- [ ] SQL injection protected (Prisma)
- [ ] XSS protected (React)
- [ ] CSRF protected (Next.js default)

**Performance:**

- [ ] Lighthouse score > 90
- [ ] First paint < 2s
- [ ] No memory leaks
- [ ] Images optimized
- [ ] Bundle size reasonable

**Deployment:**

- [ ] Deploys successfully to Vercel
- [ ] Database migrations work
- [ ] Environment variables set
- [ ] Domain configured (if applicable)

**Time:** 2-3 hours

---

### Week 4 Summary

**Tasks Completed:** 4-5 tasks
**Time Invested:** 8-12 hours
**Score:** 88-92/100 (RELEASE READY!)

**Deliverables:**

- ✅ Legal docs (LICENSE, CONTRIBUTING)
- ✅ Architecture diagrams
- ✅ Storybook (optional)
- ✅ Video tutorial (optional)
- ✅ Final QA passed

**Result:** 🎉 **READY FOR RELEASE!**

---

## 📋 COMPLETE TASK CHECKLIST

### Week 1: Critical Fixes (P0) - 18-25 hours

- [x] 1.1 Create .env.example (10 min) ✅ COMPLETED
- [ ] 1.2 Implement theme system (2-3 hrs)
- [ ] 1.3 Add error boundaries (2 hrs)
- [ ] 1.4 Setup Prettier + Husky (1 hr)
- [ ] 1.5 Add loading states (3-4 hrs)
- [ ] 1.6 Fix permission constants (30 min)
- [ ] 1.7 Extend tables with audit trail & soft delete (4-6 hrs) 🆕
- [ ] 1.8 Implement branch depth validation (2-3 hrs) 🆕
- [ ] 1.9 Write comprehensive README (4-6 hrs)

### Week 2: Essential Features (P1) - 18-24 hours

- [ ] 2.1 Create deployment guide (2-3 hrs)
- [ ] 2.2 Document server actions (4-6 hrs)
- [ ] 2.3 Configure security headers (1-2 hrs)
- [ ] 2.4 Implement rate limiting (2-3 hrs)
- [ ] 2.5 Implement notification system (10-12 hrs)

### Week 3: Quality & Polish (P2) - 12-16 hours

- [ ] 3.1 Add unit tests (8-10 hrs)
- [ ] 3.2 Add performance monitoring (2-3 hrs)
- [ ] 3.3 Add email integration (4-6 hrs)
- [ ] 3.4 Setup VS Code workspace (1 hr)

### Week 4: Launch (P1) - 8-12 hours

- [ ] 4.1 Add legal & contributing docs (1 hr)
- [ ] 4.2 Create architecture diagrams (2-3 hrs)
- [ ] 4.3 Setup Storybook - OPTIONAL (6-8 hrs)
- [ ] 4.4 Create video tutorial - OPTIONAL (2-3 hrs)
- [ ] 4.5 Final quality checklist (2-3 hrs)

**TOTAL:** 56-77 hours over 4 weeks

---

## 🎯 PRIORITY ADJUSTMENT GUIDE

### If Time is Limited (2 weeks instead of 4)

**MUST DO (Minimum Viable Boilerplate):**

- Week 1 P0 tasks (except comprehensive README - do basic)
- Task 2.1: Deployment guide
- Task 2.3: Security headers
- Task 4.1: License + Contributing
- Task 4.5: Final QA

**Total:** 20-25 hours

**CAN SKIP:**

- Notification system (add later)
- Unit tests (E2E is enough for now)
- Email integration
- Storybook
- Video tutorial

---

### If Time is Abundant (6 weeks)

**ADD THESE:**

- P3: Internationalization (i18n)
- P3: Advanced analytics dashboard
- P3: Multi-tenancy preparation
- P3: Mobile app (React Native)
- P3: Chrome extension
- P3: CLI tool for project setup

---

## 📊 TRACKING PROGRESS

### Score Tracking

| Milestone         | Score   | Status         |
| ----------------- | ------- | -------------- |
| **Initial State** | 68/100  | ✅ Assessed    |
| **After Week 1**  | 75/100  | ⏳ In Progress |
| **After Week 2**  | 82/100  | ⏳ Pending     |
| **After Week 3**  | 88/100  | ⏳ Pending     |
| **After Week 4**  | 90+/100 | ⏳ Pending     |
| **Release Ready** | 85+/100 | 🎯 Goal        |

---

### Time Tracking

**Planned:**

- Week 1: 18-25 hours
- Week 2: 18-24 hours
- Week 3: 12-16 hours
- Week 4: 8-12 hours
- **Total:** 56-77 hours

**Actual:** (Update as you go)

- Week 1: \_\_\_ hours
- Week 2: \_\_\_ hours
- Week 3: \_\_\_ hours
- Week 4: \_\_\_ hours
- **Total:** \_\_\_ hours

---

## 🚀 NEXT STEPS

1. **Review this plan** - Adjust priorities based on your needs
2. **Create GitHub Project** - Track tasks in GitHub Projects
3. **Start Week 1** - Begin with P0 critical tasks
4. **Daily standup** - Review progress daily
5. **Weekly review** - Assess score improvement

---

## 📝 NOTES & ADJUSTMENTS

_(Use this space to document any changes to the plan)_

**Date:** \***\*\_\_\_\*\***
**Change:** \***\*\_\_\_\*\***
**Reason:** \***\*\_\_\_\*\***

---

**Plan Version:** 1.0
**Created:** 2025-11-23
**Status:** Ready for Review
**Next Review:** After Week 1 completion

---

**Remember:** This is a GUIDE, not a strict schedule. Adjust as needed based on:

- Your available time
- Discovered issues
- Changing priorities
- User feedback

**The goal is a production-ready boilerplate, not perfection!**
