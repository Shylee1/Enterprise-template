# GitHub Projects Setup Guide

## Overview
This guide will help you set up GitHub Projects for tracking development tasks and syncing with the workflow.md file.

---

## Step 1: Create GitHub Project Board

### Option A: Via GitHub Web Interface (Recommended)

1. Go to your repository: https://github.com/aguswirajati/nextjs_repairshop
2. Click on the **"Projects"** tab
3. Click **"New project"**
4. Choose **"Board"** template
5. Name it: **"Development Roadmap"**
6. Click **"Create project"**

### Option B: Via GitHub CLI

```bash
# Create a new project
gh project create --owner aguswirajati --title "Development Roadmap" --format board
```

---

## Step 2: Setup Project Columns

Your board should have these columns (GitHub creates them by default):

1. **📋 Backlog** - Future tasks and ideas
2. **📝 Todo** - Ready to start
3. **🔄 In Progress** - Currently being worked on
4. **✅ Done** - Completed tasks

If you need to customize:
1. Click on the column header
2. Edit name and settings
3. Save changes

---

## Step 3: Create Labels

Go to: https://github.com/aguswirajati/nextjs_repairshop/labels

Create the following labels:

### Priority Labels
| Label | Color | Description |
|-------|-------|-------------|
| `p0-critical` | `#d73a4a` (Red) | Critical priority - must be done ASAP |
| `p1-high` | `#ff9800` (Orange) | High priority - important features |
| `p2-medium` | `#ffd700` (Yellow) | Medium priority - nice to have |

### Type Labels
| Label | Color | Description |
|-------|-------|-------------|
| `feature` | `#28a745` (Green) | New feature or enhancement |
| `bug` | `#d73a4a` (Red) | Bug fix |
| `docs` | `#0366d6` (Blue) | Documentation update |
| `security` | `#b60205` (Dark Red) | Security-related |
| `enhancement` | `#6f42c1` (Purple) | Enhancement to existing feature |

### Status Labels (Optional)
| Label | Color | Description |
|-------|-------|-------------|
| `blocked` | `#d73a4a` (Red) | Task is blocked |
| `needs-review` | `#ff9800` (Orange) | Needs code review |

### Via GitHub CLI:
```bash
# Priority labels
gh label create p0-critical --color d73a4a --description "Critical priority - must be done ASAP"
gh label create p1-high --color ff9800 --description "High priority - important features"
gh label create p2-medium --color ffd700 --description "Medium priority - nice to have"

# Type labels
gh label create feature --color 28a745 --description "New feature or enhancement"
gh label create bug --color d73a4a --description "Bug fix"
gh label create docs --color 0366d6 --description "Documentation update"
gh label create security --color b60205 --description "Security-related"
gh label create enhancement --color 6f42c1 --description "Enhancement to existing feature"

# Status labels
gh label create blocked --color d73a4a --description "Task is blocked"
gh label create needs-review --color ff9800 --description "Needs code review"
```

---

## Step 4: Create GitHub Issues from Workflow Tasks

### Completed Tasks (for reference)

**Issue #1: GitHub Repository Setup** ✅
```bash
gh issue create \
  --title "[P0] GitHub Repository Setup" \
  --label "p0-critical,feature,docs" \
  --body "**Status:** ✅ COMPLETED

## Description
Initialize Git repository, create GitHub remote, setup branch protection, and push initial codebase.

## Tasks Completed
- [x] Initialize git repository locally
- [x] Create .gitignore (exclude .env, node_modules, .next, .claude)
- [x] Create GitHub repository (private)
- [x] Add remote origin
- [x] Initial commit with all files
- [x] Push to master branch
- [x] Create development branch

## Acceptance Criteria
- ✅ Repository created on GitHub
- ✅ All code pushed to master branch
- ✅ .env files excluded from git
- ✅ Development branch created

**Completed:** 2025-11-10"
```

**Issue #2: Password Hashing Implementation** ✅
```bash
gh issue create \
  --title "[P0] Password Hashing Implementation" \
  --label "p0-critical,security,feature" \
  --body "**Status:** ✅ COMPLETED

## Description
Implement bcrypt password hashing for security. Previously passwords were stored in plain text.

## Tasks Completed
- [x] Install bcrypt: pnpm add bcrypt @types/bcrypt
- [x] Create password utility functions (hash, compare, validate)
- [x] Update register action to validate password strength
- [x] Update user creation to validate password strength
- [x] Update seed.ts to create Supabase Auth users
- [x] Test password hashing

## Files Modified
- \`lib/utils/password.ts\` (new)
- \`features/auth/actions/register.ts\`
- \`features/users/actions/create-user.ts\`
- \`prisma/seed.ts\`

## Security Impact
**HIGH** - Passwords now hashed with bcrypt via Supabase Auth

## Default Admin Credentials
- Email: admin@repairshop.com
- Password: Admin123!

**Completed:** 2025-11-10"
```

### Pending P1 Tasks

**Issue #3: GitHub Projects Integration**
```bash
gh issue create \
  --title "[P1] GitHub Projects Integration" \
  --label "p1-high,feature,docs" \
  --body "## Description
Setup GitHub Projects board for task management and sync with workflow.md.

## Tasks
- [ ] Create GitHub Project (Kanban board)
- [ ] Setup columns (Backlog, Todo, In Progress, Done)
- [ ] Create labels (P0, P1, P2, bug, feature, docs)
- [ ] Migrate tasks from workflow.md to GitHub Issues
- [ ] Link Issues to Project board
- [ ] Setup automation (move to \"In Progress\" when assigned)

## Files
- \`.github/workflows/sync-workflow.yml\` (optional automation)
- \`docs/github-projects-setup.md\`

## Acceptance Criteria
- [ ] GitHub Project board created
- [ ] All P0 tasks as Issues
- [ ] Issues linked to project
- [ ] Labels applied correctly

**Estimated Time:** 1 hour"
```

**Issue #4: Audit Logging System**
```bash
gh issue create \
  --title "[P1] Audit Logging System" \
  --label "p1-high,feature,security" \
  --body "## Description
Implement audit logging for all CRUD operations. Track who did what, when, and from where.

## Tasks
- [ ] Create AuditLog table in Prisma schema
- [ ] Create audit log service
- [ ] Add logging to all Server Actions
- [ ] Create audit log viewer UI (admin only)
- [ ] Add filters (user, action, date range)
- [ ] Add export functionality

## Files
- \`prisma/schema.prisma\` (add AuditLog model)
- \`features/audit/services/audit.service.ts\`
- \`features/audit/actions/get-audit-logs.ts\`
- \`features/audit/components/audit-log-table.tsx\`
- \`app/(dashboard)/audit-logs/page.tsx\`

## Schema
\`\`\`prisma
model AuditLog {
  id          String   @id @default(cuid())
  userId      String
  action      String   // CREATE, UPDATE, DELETE
  resource    String   // users, branches, etc
  resourceId  String
  changes     Json?    // Before/after values
  ipAddress   String?
  userAgent   String?
  createdAt   DateTime @default(now())

  user        User     @relation(fields: [userId], references: [id])
}
\`\`\`

## Acceptance Criteria
- [ ] All CRUD operations logged
- [ ] Audit logs visible to admins
- [ ] Can filter by user, action, date
- [ ] Changes tracked (before/after)

**Estimated Time:** 4 hours"
```

### Pending P2 Tasks

**Issue #5: File Upload with Supabase Storage**
```bash
gh issue create \
  --title "[P2] File Upload with Supabase Storage" \
  --label "p2-medium,feature" \
  --body "## Description
Upload user avatars and branch logos using Supabase Storage.

## Tasks
- [ ] Setup Supabase Storage buckets
- [ ] Create storage utility functions
- [ ] Implement avatar upload for users
- [ ] Implement logo upload for branches
- [ ] Create file upload component
- [ ] Add image optimization
- [ ] Handle file deletion on user/branch delete

## Files
- \`lib/supabase/storage.ts\`
- \`features/users/actions/upload-avatar.ts\`
- \`features/branches/actions/upload-logo.ts\`
- \`components/shared/file-upload.tsx\`

## Acceptance Criteria
- [ ] Users can upload avatars
- [ ] Branches can upload logos
- [ ] Images are optimized and resized
- [ ] Old files are cleaned up properly

**Estimated Time:** 3 hours"
```

**Issue #6: Real-time Updates with Supabase**
```bash
gh issue create \
  --title "[P2] Real-time Updates with Supabase" \
  --label "p2-medium,feature,enhancement" \
  --body "## Description
Implement real-time updates for collaborative features using Supabase Realtime.

## Features
- [ ] Real-time user list updates
- [ ] Real-time branch updates
- [ ] Real-time notifications
- [ ] Online/offline status indicators
- [ ] Toast notifications for real-time events

## Tasks
- [ ] Setup Supabase Realtime subscriptions
- [ ] Create real-time hooks
- [ ] Implement user presence
- [ ] Add notification system
- [ ] Handle reconnection logic

## Acceptance Criteria
- [ ] User list updates in real-time
- [ ] Branch changes reflect immediately
- [ ] Users see who's online
- [ ] Notifications work reliably

**Estimated Time:** 4 hours"
```

---

## Step 5: Link Issues to Project Board

### Via GitHub Web:
1. Open your Project board
2. Click **"+ Add item"**
3. Search for the issue number or title
4. Add each issue to the appropriate column

### Via GitHub CLI:
```bash
# Get project ID first
gh project list --owner aguswirajati

# Add issues to project (replace PROJECT_ID with actual ID)
gh project item-add PROJECT_ID --owner aguswirajati --url https://github.com/aguswirajati/nextjs_repairshop/issues/1
gh project item-add PROJECT_ID --owner aguswirajati --url https://github.com/aguswirajati/nextjs_repairshop/issues/2
# ... repeat for all issues
```

---

## Step 6: Setup Project Automation (Optional)

GitHub Projects has built-in automation:

1. Go to your Project settings
2. Click **"Workflows"**
3. Enable these automations:
   - **Auto-add to project:** New issues automatically added
   - **Item closed:** Move to Done when issue is closed
   - **Item reopened:** Move to Todo when issue is reopened
   - **Pull request merged:** Move to Done when PR is merged

---

## Step 7: Verify Setup

✅ Checklist:
- [ ] Project board created with 4 columns
- [ ] All labels created (priority + type)
- [ ] Issues created for completed P0 tasks (closed)
- [ ] Issues created for P1 tasks (open)
- [ ] Issues created for P2 tasks (open)
- [ ] All issues linked to project
- [ ] Automation enabled
- [ ] Documentation completed

---

## Maintenance

### Syncing workflow.md with GitHub Issues

When you complete a task:

1. **Update workflow.md:**
   ```bash
   npm run workflow done "Task Name"
   ```

2. **Close GitHub Issue:**
   ```bash
   gh issue close ISSUE_NUMBER --comment "✅ Completed"
   ```

3. **Commit changes:**
   ```bash
   git add docs/workflow.md
   git commit -m "docs: mark [task name] as complete"
   git push
   ```

### Adding New Tasks

1. Add to workflow.md first
2. Create corresponding GitHub Issue
3. Link to Project board
4. Apply appropriate labels

---

## Quick Reference Commands

```bash
# View all issues
gh issue list

# View project
gh project list --owner aguswirajati

# Create new issue
gh issue create --title "Title" --label "p1-high,feature" --body "Description"

# Close issue
gh issue close ISSUE_NUMBER

# Reopen issue
gh issue reopen ISSUE_NUMBER

# View issue
gh issue view ISSUE_NUMBER
```

---

## Next Steps

After setup:
1. Review all issues and priorities
2. Assign issues to yourself
3. Start working on highest priority tasks
4. Keep Project board updated as you work
5. Use commit messages like: `feat: implement X (#IssueNumber)`

---

**Created:** 2025-11-10
**Last Updated:** 2025-11-10
