# 🏢 Branch Management Boilerplate

> **⚠️ Development Status:** This project is under active development. Full documentation and features coming soon.

A production-ready Next.js boilerplate for building multi-branch SaaS applications with comprehensive RBAC, audit logging, and real-time collaboration features.

## ✨ Features

- 🔐 **Authentication & Authorization** - Supabase Auth with Row-Level Security
- 👥 **Role-Based Access Control (RBAC)** - 6 role levels with 96 granular permissions
- 🌳 **Branch Hierarchy Management** - Organizational structure with HQ → Branch → Sub-Branch
- 📊 **Audit Logging** - Complete audit trail for all CRUD operations
- 🔄 **Real-time Updates** - Live data synchronization across users (Supabase Realtime)
- 📁 **File Upload** - Avatar and logo uploads with Supabase Storage
- 🧪 **E2E Testing** - Automated tests with Playwright
- 🎨 **Modern UI** - Built with Next.js 16, TypeScript, Tailwind CSS, and shadcn/ui
- 🛠️ **Developer Tools** - Permission matrix, sample data seeding, database reset

## 🚀 Quick Start

### Prerequisites

- Node.js 18+ and npm/pnpm
- PostgreSQL database (or Supabase project)
- Supabase CLI (for local development)

### Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/aguswirajati/nextjs_repairshop.git
   cd nextjs_repairshop
   ```

2. **Install dependencies**

   ```bash
   npm install
   # or
   pnpm install
   ```

3. **Setup environment variables**

   ```bash
   # Copy the environment template
   cp .env.example .env

   # Edit .env and fill in your Supabase credentials
   # See .env.example for detailed instructions
   ```

4. **Setup database**

   ```bash
   # Generate Prisma client
   npx prisma generate

   # Run migrations
   npx prisma migrate dev

   # Seed initial data (creates Super Admin user)
   npx prisma db seed
   ```

5. **Run development server**

   ```bash
   npm run dev
   ```

   Open [http://localhost:3000](http://localhost:3000) and login with:
   - **Email:** `admin@repairshop.com`
   - **Password:** `Admin123!`

## 📁 Project Structure

```
├── app/                    # Next.js App Router
├── features/               # Feature modules (users, branches, auth, etc.)
├── lib/                    # Shared utilities, configs, and helpers
├── components/             # Reusable UI components
├── prisma/                 # Database schema and migrations
├── tests/                  # E2E tests (Playwright)
└── docs/                   # Documentation
```

## 🏗️ Architecture

This project follows a modular architecture with:

- **Server Components** (default) for static content
- **Server Actions** for mutations and data fetching
- **Service Layer** for business logic and database operations
- **Soft Delete Pattern** for all data (audit trail preservation)
- **Branch-Scoped Data** (single headquarters, not multi-tenant)

👉 **For detailed architecture documentation, see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**

## 🧪 Testing

```bash
# Run all E2E tests
npm test

# Run tests in UI mode
npm run test:ui

# Run tests in headed mode (watch browser)
npm run test:headed

# Debug tests
npm run test:debug
```

## 🛠️ Development

```bash
# Run development server
npm run dev

# Build for production
npm run build

# Start production server
npm start

# Run database migrations
npx prisma migrate dev

# Open Prisma Studio (database GUI)
npx prisma studio
```

## 🔧 Admin Dev Tools

Access developer tools at `/admin/dev-tools` (Super Admin only):

- **Permission Matrix** - Configure RBAC permissions
- **Sample Data Seeding** - Generate test users and branches
- **Database Reset** - Clean database (preserves Super Admin)

## 📚 Documentation

- [Architecture Documentation](docs/ARCHITECTURE.md) - System design and patterns
- [API Reference](docs/API.md) - Complete API documentation for all server actions and services
- [Security Guide](docs/SECURITY.md) - Security headers, authentication, RBAC, and best practices
- [Deployment Guide](docs/DEPLOYMENT.md) - Production deployment to Vercel and Supabase
- [Code Style Guide](docs/CODE_STYLE.md) - Code formatting and conventions
- [Audit Trail Guide](docs/AUDIT_TRAIL_IMPLEMENTATION_GUIDE.md) - Audit logging implementation
- [Workflow](docs/workflow.md) - Development progress and tasks

> **Note:** Contribution guidelines will be added in Week 3 of development.

## 🛡️ Security

- Password hashing with bcrypt (via Supabase Auth)
- Row-Level Security (RLS) at database level
- RBAC enforced on all routes and actions
- Soft delete pattern (data preservation)
- Audit trail for all operations
- Input validation with Zod

## 🗺️ Roadmap

### Week 1 (P0: Critical Fixes) ✅ COMPLETE

- [x] Fix branch hierarchy constraints
- [x] Create .env.example template
- [x] Write minimal README
- [x] Complete theme system (dark/light mode)
- [x] Add error boundaries
- [x] Setup code formatting

### Week 2 (Current - P1: Essential Features)

- [x] Deployment guide
- [x] API documentation
- [x] Security headers
- [x] Rate limiting
- [x] Notification system
- [x] Email integration (Phase 1: Welcome & Password Reset)

### Week 3 (P2: Quality & Polish)

- [ ] Dashboard Quick Stats (optional)
- [ ] Dashboard Recent Activity (optional)
- [ ] Notification System Polish
- [ ] Email Integration Phase 2 (Notification digests)
- [ ] Unit tests for critical paths
- [x] VS Code workspace config

### Week 4 (Documentation & Launch)

- [ ] Comprehensive README (full rewrite)
- [ ] API documentation polish
- [ ] Architecture diagrams
- [ ] Final QA and testing

## 📄 License

This project is licensed under the MIT License.

## 🤝 Contributing

Contributions are welcome! Please read the contributing guidelines (coming soon) before submitting PRs.

## 👥 Authors

- **Agus Wirajati** - [@aguswirajati](https://github.com/aguswirajati)
- **Claude Code** - AI pair programmer

---

**Built with:** Next.js 16 • TypeScript • Prisma • Supabase • Tailwind CSS • shadcn/ui

**Star this repo** if you find it useful! ⭐
