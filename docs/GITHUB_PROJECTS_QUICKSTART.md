# GitHub Projects Quick Start

## Option 1: Automated Setup (Recommended)

### Using PowerShell (Windows):

1. Open **PowerShell** or **Windows Terminal**
2. Navigate to the project directory:
   ```powershell
   cd C:\Users\ADMIN\Documents\GitHub\nextjs_repairshop
   ```
3. Run the setup script:
   ```powershell
   .\scripts\setup-github-projects.ps1
   ```

This will automatically:
- ✅ Create all labels (p0-critical, p1-high, p2-medium, feature, bug, etc.)
- ✅ Create 6 GitHub Issues (2 completed P0 tasks + 4 pending tasks)
- ✅ Close completed P0 issues

---

## Option 2: Manual Setup (Web Interface)

### Step 1: Create Labels

Go to: https://github.com/aguswirajati/nextjs_repairshop/labels

Click "New label" and create these:

| Name | Color | Description |
|------|-------|-------------|
| p0-critical | #d73a4a | Critical priority - must be done ASAP |
| p1-high | #ff9800 | High priority - important features |
| p2-medium | #ffd700 | Medium priority - nice to have |
| feature | #28a745 | New feature or enhancement |
| bug | #d73a4a | Bug fix |
| docs | #0366d6 | Documentation update |
| security | #b60205 | Security-related |
| enhancement | #6f42c1 | Enhancement to existing feature |

### Step 2: Create Issues

Go to: https://github.com/aguswirajati/nextjs_repairshop/issues/new

Create these 6 issues (copy from `docs/github-projects-setup.md`):

1. **[P0] GitHub Repository Setup** ✅ (create and close immediately)
2. **[P0] Password Hashing Implementation** ✅ (create and close immediately)
3. **[P1] GitHub Projects Integration** (keep open)
4. **[P1] Audit Logging System** (keep open)
5. **[P2] File Upload with Supabase Storage** (keep open)
6. **[P2] Real-time Updates with Supabase** (keep open)

### Step 3: Create Project Board

1. Go to: https://github.com/aguswirajati/nextjs_repairshop/projects
2. Click **"New project"**
3. Choose **"Board"** template
4. Name it: **"Development Roadmap"**
5. Click **"Create"**

### Step 4: Add Issues to Project

1. Open your Project board
2. Click **"+ Add item"** in the "Todo" column
3. Search for each issue and add it
4. Drag closed issues to "Done" column
5. Keep open issues in "Todo" column

### Step 5: Enable Automation

1. Click the **⋯** menu on your Project
2. Go to **"Settings"** → **"Workflows"**
3. Enable:
   - ✅ Auto-add to project
   - ✅ Item closed → Move to Done
   - ✅ Item reopened → Move to Todo

---

## Verify Setup

✅ Check you have:
- [ ] All 10 labels created
- [ ] 6 issues created (2 closed, 4 open)
- [ ] Project board with 4 columns
- [ ] All issues added to project
- [ ] Automation enabled

View your setup:
- **Issues:** https://github.com/aguswirajati/nextjs_repairshop/issues
- **Projects:** https://github.com/aguswirajati/nextjs_repairshop/projects
- **Labels:** https://github.com/aguswirajati/nextjs_repairshop/labels

---

## Daily Workflow

### When starting a task:
```bash
# 1. Move issue to "In Progress" in Project board
# 2. Assign yourself to the issue
# 3. Create a feature branch
git checkout -b feat/task-name

# 4. Start coding
```

### When completing a task:
```bash
# 1. Commit changes
git add .
git commit -m "feat: implement X (#IssueNumber)"

# 2. Push to GitHub
git push origin feat/task-name

# 3. Create Pull Request
gh pr create --title "feat: implement X" --body "Closes #IssueNumber"

# 4. After PR is merged, issue will auto-close and move to Done
```

### Update workflow.md:
```bash
npm run workflow done "Task Name"
```

---

## Quick Commands

```bash
# View all issues
gh issue list

# View specific issue
gh issue view 3

# Close issue
gh issue close 3 --comment "✅ Completed"

# Reopen issue
gh issue reopen 3

# View project
gh project list --owner aguswirajati
```

---

## Next Steps

After setup is complete:

1. ✅ Review all issues and priorities
2. ✅ Start with Issue #3 (GitHub Projects Integration)
3. ✅ Move it to "In Progress"
4. ✅ Complete the remaining setup tasks
5. ✅ Close Issue #3
6. ✅ Move to Issue #4 (Audit Logging)

---

**Need help?** See full documentation in `docs/github-projects-setup.md`
