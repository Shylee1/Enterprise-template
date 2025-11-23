# Architecture Documentation

## System Overview

Multi-branch SaaS platform dengan branch hierarchy dan RBAC system.

### Core Components

```
┌─────────────────────────────────────┐
│     Next.js App (Frontend)          │
│  - Server Components (default)      │
│  - Client Components (interactive)  │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│    Server Actions Layer             │
│  - Input validation (Zod)           │
│  - Business logic orchestration     │
│  - Auth/Permission checking         │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│    Service Layer                    │
│  - Pure business logic              │
│  - Domain rules                     │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│    Prisma ORM                       │
│  - Type-safe queries                │
│  - Transactions                     │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│    Supabase PostgreSQL              │
│  - Row-Level Security (RLS)         │
│  - Auth & User Management           │
└─────────────────────────────────────┘
```

## Database Schema

### Core Tables

- **users** - User accounts (Supabase Auth)
- **profiles** - Extended user data
- **branches** - Organization hierarchy
- **roles** - Role definitions
- **permissions** - Permission definitions
- **user_roles** - User-Role mapping
- **role_permissions** - Role-Permission mapping

### Relationships

```
users 1──────* profiles
profiles *──────* roles (via user_roles)
roles *──────* permissions (via role_permissions)
profiles *──────1 branches
branches 1──────* branches (self-referencing, parent_id)
```

## RBAC Model

### Role Hierarchy

```
Super Admin (level 1)
    ↓
Regional Manager (level 2)
    ↓
Branch Manager (level 3)
    ↓
Admin Staff (level 4)
    ↓
Technician (level 5)
    ↓
User (level 6)
```

### Permission Format

`{resource}:{action}:{scope}`

Examples:

- `users:create:own`
- `users:read:branch`
- `branches:update:all`

### Access Control

- Higher role level = more access
- Branch hierarchy determines data visibility
- HQ sees all branches
- Branch sees own + children
- Sub-branch sees only own data

## Branch Hierarchy

```
Headquarters (HQ)
├── Branch A
│   ├── Sub-branch A1
│   └── Sub-branch A2
└── Branch B
    └── Sub-branch B1
```

### Data Access Rules

- **HQ users**: Access all branches
- **Branch users**: Access own branch + sub-branches
- **Sub-branch users**: Access only own sub-branch

## Security Layers

1. **Next.js Middleware** - Route protection
2. **Server Actions** - Input validation & auth check
3. **Service Layer** - Business rules enforcement
4. **Prisma** - Type safety
5. **Supabase RLS** - Database-level security

## Development Workflow

1. Define types/schemas (Zod + TypeScript)
2. Create Prisma schema
3. Generate migration
4. Create service layer
5. Create Server Actions
6. Create UI components
7. Test & validate
