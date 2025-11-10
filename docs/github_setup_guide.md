# GitHub Integration Setup Guide

## Step 1: Create Automation Script

### 1.1 Create workflow script
```bash
# Create scripts folder
mkdir -p scripts

# Create workflow.ts
touch scripts/workflow.ts

# Copy the TypeScript automation script to scripts/workflow.ts
```

### 1.2 Update package.json
```json
{
  "scripts": {
    "workflow": "tsx scripts/workflow.ts"
  },
  "devDependencies": {
    "tsx": "^4.7.0"
  }
}
```

### 1.3 Install dependencies
```bash
npm install -D tsx
```

### 1.4 Test the script
```bash
npm run workflow status
npm run workflow next
```

---

## Step 2: Initialize Git Repository

### 2.1 Create .gitignore
```bash
# Create .gitignore
cat > .gitignore << 'EOF'
# Dependencies
node_modules/
.pnp
.pnp.js

# Testing
coverage/

# Next.js
.next/
out/
build/
dist/

# Environment variables
.env
.env*.local
.env.production

# Debug
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Claude CLI
.claude/

# Prisma
prisma/dev.db
prisma/dev.db-journal

# Misc
*.log
.vercel
EOF
```

### 2.2 Initialize git
```bash
git init
git add .
git commit -m "feat: initial project setup with auth, rbac, users, branches"
```

---

## Step 3: Create GitHub Repository

### Option A: Using GitHub CLI (Recommended)
```bash
# Install GitHub CLI if not installed
# macOS: brew install gh
# Windows: winget install GitHub.cli

# Login
gh auth login

# Create repository (private)
gh repo create multi-branch-saas \
  --private \
  --source=. \
  --remote=origin \
  --description="Multi-branch SaaS platform with RBAC" \
  --push

# Or create public
gh repo create multi-branch-saas \
  --public \
  --source=. \
  --remote=origin \
  --push
```

### Option B: Manual (via GitHub.com)
1. Go to https://github.com/new
2. Repository name: `multi-branch-saas`
3. Choose Private/Public
4. **DO NOT** initialize with README, .gitignore, or license
5. Click "Create repository"
6. Run these commands:
```bash
git remote add origin https://github.com/YOUR_USERNAME/multi-branch-saas.git
git branch -M main
git push -u origin main
```

---

## Step 4: Setup Branch Protection

### 4.1 Via GitHub CLI
```bash
gh api repos/:owner/:repo/branches/main/protection \
  --method PUT \
  --field required_status_checks='{"strict":true,"contexts":[]}' \
  --field enforce_admins=true \
  --field required_pull_request_reviews='{"required_approving_review_count":1}' \
  --field restrictions=null
```

### 4.2 Via GitHub Web (Easier)
1. Go to repository → Settings → Branches
2. Click "Add rule"
3. Branch name pattern: `main`
4. Enable:
   - ✅ Require a pull request before merging
   - ✅ Require approvals (1)
   - ✅ Dismiss stale pull request approvals
   - ✅ Require status checks to pass
5. Save changes

---

## Step 5: Create Development Branch

```bash
git checkout -b development
git push -u origin development
```

---

## Step 6: Setup GitHub Projects

### 6.1 Create Project Board
1. Go to repository → Projects → New project
2. Choose "Board" template
3. Name: "Multi-Branch SaaS Development"
4. Click "Create"

### 6.2 Setup Columns
Default columns are good:
- 📋 Backlog
- 🏗️ Todo  
- 🔄 In Progress
- ✅ Done

### 6.3 Create Labels
Go to Issues → Labels → New label:

```
Priority Labels:
- p0-critical (Red #d73a4a)
- p1-high (Orange #ff9800)
- p2-medium (Yellow #ffd700)

Type Labels:
- feature (Green #28a745)
- bug (Red #d73a4a)
- docs (Blue #0366d6)
- enhancement (Purple #6f42c1)

Status Labels:
- not-started (Gray #6c757d)
- in-progress (Blue #0366d6)
- blocked (Red #d73a4a)
- needs-review (Orange #ff9800)

Special Labels:
- workflow-task (Teal #20c997)
- security (Red #d73a4a)
- good-first-issue (Green #7057ff)
```

---

## Step 7: Setup GitHub Actions (Optional)

### 7.1 Create workflow directory
```bash
mkdir -p .github/workflows
```

### 7.2 Create sync workflow
Copy the `sync-workflow.yml` content to `.github/workflows/sync-workflow.yml`

### 7.3 Commit and push
```bash
git add .github/
git commit -m "feat: add GitHub Actions workflow sync"
git push
```

---

## Step 8: Create Initial Issues from Workflow

### Manual Method:
1. Go to Issues → New issue
2. Create issues for P0 tasks:
   - **[P0] GitHub Repository Setup**
   - **[P0] Password Hashing Implementation**
3. Add labels: `p0-critical`, `workflow-task`, `not-started`
4. Link to Project board

### Automated Method (After GitHub Action setup):
```bash
# Push workflow.md to trigger sync
git add docs/workflow.md
git commit -m "docs: update workflow"
git push

# Action will automatically create/update issues
```

---

## Step 9: Update README

Create/update `README.md`:

```markdown
# Multi-Branch SaaS Platform

Enterprise-grade management system with multi-branch support and RBAC.

## 🚀 Quick Start

### Prerequisites
- Node.js 20+
- PostgreSQL 14+ (via Supabase)
- pnpm/npm

### Setup
1. Clone repository:
   \`\`\`bash
   git clone https://github.com/YOUR_USERNAME/multi-branch-saas.git
   cd multi-branch-saas
   \`\`\`

2. Install dependencies:
   \`\`\`bash
   npm install
   \`\`\`

3. Setup environment variables:
   \`\`\`bash
   cp .env.example .env.local
   # Edit .env.local with your Supabase credentials
   \`\`\`

4. Setup database:
   \`\`\`bash
   npx prisma generate
   npx prisma db push
   npm run db:seed
   \`\`\`

5. Run development server:
   \`\`\`bash
   npm run dev
   \`\`\`

6. Open http://localhost:3000

### Default Admin Account
- Email: admin@example.com
- Password: Admin123!

## 📚 Documentation

- [Architecture](docs/architecture.md)
- [Project Overview](docs/01_project_overview.md)
- [Workflow](docs/workflow.md)

## 🛠️ Tech Stack

- Next.js 16 (App Router)
- TypeScript
- Supabase (Auth + Database)
- Prisma ORM
- shadcn/ui + Tailwind CSS
- React Hook Form + Zod

## 📋 Workflow Management

```bash
# Check current status
npm run workflow status

# Mark task done
npm run workflow done "Task Name"

# Get next task
npm run workflow next

# Save checkpoint
npm run workflow checkpoint
```

## 🤝 Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## 📄 License

MIT License - see [LICENSE](LICENSE) for details.
```

---

## Step 10: Verify Setup

### 10.1 Check Git
```bash
git remote -v
git branch -a
git log --oneline -5
```

### 10.2 Check GitHub
- ✅ Repository created
- ✅ Code pushed to main
- ✅ Development branch exists
- ✅ .env files not in repository
- ✅ README visible
- ✅ Projects board created
- ✅ Labels created
- ✅ Issues created (optional)

### 10.3 Test Workflow Script
```bash
npm run workflow status
# Should show current task

npm run workflow next
# Should show next task
```

---

## 🎉 You're Done!

Your project is now:
- ✅ Version controlled with Git
- ✅ Hosted on GitHub
- ✅ Protected with branch rules
- ✅ Tracked with GitHub Projects
- ✅ Automated with workflow scripts

### Next Steps:
1. Mark "GitHub Repository Setup" as done:
   ```bash
   npm run workflow done "GitHub Repository Setup"
   ```

2. Start next task (Password Hashing):
   ```bash
   npm run workflow next
   ```

3. Create feature branch:
   ```bash
   git checkout -b feat/password-hashing
   ```

---

## Troubleshooting

### Issue: Permission denied (publickey)
**Solution:** Setup SSH keys
```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
cat ~/.ssh/id_ed25519.pub
# Add to GitHub → Settings → SSH Keys
```

### Issue: .env files in git
**Solution:** Remove from git
```bash
git rm --cached .env.local
git commit -m "fix: remove .env from git"
git push
```

### Issue: GitHub CLI not found
**Solution:** Install gh
```bash
# macOS
brew install gh

# Windows
winget install GitHub.cli

# Linux
curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
```

### Issue: Workflow script not running
**Solution:** Install tsx
```bash
npm install -D tsx
```
