import { PrismaClient, RoleType, PermissionScope, BranchType, UserStatus } from '../lib/generated/prisma';

const prisma = new PrismaClient();

async function seedRoles() {
  console.log('🔐 Seeding roles...');

  const roles = [
    {
      name: 'Super Admin',
      type: RoleType.SUPER_ADMIN,
      level: 1,
      description: 'Full system access, can manage everything across all branches',
    },
    {
      name: 'Regional Manager',
      type: RoleType.REGIONAL_MANAGER,
      level: 2,
      description: 'Can manage multiple branches in a region',
    },
    {
      name: 'Branch Manager',
      type: RoleType.BRANCH_MANAGER,
      level: 3,
      description: 'Can manage own branch and sub-branches',
    },
    {
      name: 'Admin Staff',
      type: RoleType.ADMIN_STAFF,
      level: 4,
      description: 'Administrative tasks within branch',
    },
    {
      name: 'Technician',
      type: RoleType.TECHNICIAN,
      level: 5,
      description: 'Technical work and repairs',
    },
    {
      name: 'User',
      type: RoleType.USER,
      level: 6,
      description: 'Basic user access',
    },
  ];

  for (const role of roles) {
    await prisma.role.upsert({
      where: { type: role.type },
      update: {},
      create: role,
    });
  }

  console.log('✅ Roles seeded successfully');
}

async function seedPermissions() {
  console.log('🔑 Seeding permissions...');

  const resources = ['users', 'branches', 'roles', 'permissions', 'tickets', 'reports'];
  const actions = ['create', 'read', 'update', 'delete'];
  const scopes = [PermissionScope.OWN, PermissionScope.BRANCH, PermissionScope.REGION, PermissionScope.ALL];

  const permissions = [];

  // Generate all permission combinations
  for (const resource of resources) {
    for (const action of actions) {
      for (const scope of scopes) {
        permissions.push({
          resource,
          action,
          scope,
          description: `${action} ${resource} in ${scope.toLowerCase()} scope`,
        });
      }
    }
  }

  for (const permission of permissions) {
    await prisma.permission.upsert({
      where: {
        resource_action_scope: {
          resource: permission.resource,
          action: permission.action,
          scope: permission.scope,
        },
      },
      update: {},
      create: permission,
    });
  }

  console.log(`✅ ${permissions.length} permissions seeded successfully`);
}

async function seedRolePermissions() {
  console.log('🔗 Assigning permissions to roles...');

  // Get all roles and permissions
  const superAdmin = await prisma.role.findUnique({ where: { type: RoleType.SUPER_ADMIN } });
  const regionalManager = await prisma.role.findUnique({ where: { type: RoleType.REGIONAL_MANAGER } });
  const branchManager = await prisma.role.findUnique({ where: { type: RoleType.BRANCH_MANAGER } });
  const adminStaff = await prisma.role.findUnique({ where: { type: RoleType.ADMIN_STAFF } });
  const technician = await prisma.role.findUnique({ where: { type: RoleType.TECHNICIAN } });
  const user = await prisma.role.findUnique({ where: { type: RoleType.USER } });

  // Super Admin - ALL scope for everything
  if (superAdmin) {
    const allPermissions = await prisma.permission.findMany({
      where: { scope: PermissionScope.ALL },
    });

    for (const permission of allPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: superAdmin.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: superAdmin.id,
          permissionId: permission.id,
        },
      });
    }
  }

  // Regional Manager - REGION scope
  if (regionalManager) {
    const regionPermissions = await prisma.permission.findMany({
      where: {
        scope: { in: [PermissionScope.REGION, PermissionScope.BRANCH, PermissionScope.OWN] },
        resource: { in: ['users', 'branches', 'tickets', 'reports'] },
      },
    });

    for (const permission of regionPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: regionalManager.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: regionalManager.id,
          permissionId: permission.id,
        },
      });
    }
  }

  // Branch Manager - BRANCH scope
  if (branchManager) {
    const branchPermissions = await prisma.permission.findMany({
      where: {
        scope: { in: [PermissionScope.BRANCH, PermissionScope.OWN] },
        resource: { in: ['users', 'branches', 'tickets', 'reports'] },
      },
    });

    for (const permission of branchPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: branchManager.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: branchManager.id,
          permissionId: permission.id,
        },
      });
    }
  }

  // Admin Staff - BRANCH scope (limited)
  if (adminStaff) {
    const adminPermissions = await prisma.permission.findMany({
      where: {
        scope: { in: [PermissionScope.BRANCH, PermissionScope.OWN] },
        resource: { in: ['tickets', 'reports'] },
      },
    });

    for (const permission of adminPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: adminStaff.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: adminStaff.id,
          permissionId: permission.id,
        },
      });
    }
  }

  // Technician - OWN scope
  if (technician) {
    const techPermissions = await prisma.permission.findMany({
      where: {
        scope: PermissionScope.OWN,
        resource: { in: ['tickets'] },
      },
    });

    for (const permission of techPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: technician.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: technician.id,
          permissionId: permission.id,
        },
      });
    }
  }

  // User - OWN scope (read only)
  if (user) {
    const userPermissions = await prisma.permission.findMany({
      where: {
        scope: PermissionScope.OWN,
        action: 'read',
        resource: { in: ['tickets'] },
      },
    });

    for (const permission of userPermissions) {
      await prisma.rolePermission.upsert({
        where: {
          roleId_permissionId: {
            roleId: user.id,
            permissionId: permission.id,
          },
        },
        update: {},
        create: {
          roleId: user.id,
          permissionId: permission.id,
        },
      });
    }
  }

  console.log('✅ Role permissions assigned successfully');
}

async function seedBranches() {
  console.log('🏢 Seeding branches...');

  const hqBranch = await prisma.branch.upsert({
    where: { code: 'HQ' },
    update: {},
    create: {
      name: 'Headquarters',
      code: 'HQ',
      type: BranchType.HEADQUARTERS,
      address: 'Main Office Address',
      phone: '+62-21-1234567',
      email: 'hq@repairshop.com',
      isActive: true,
    },
  });

  console.log('✅ HQ branch created:', hqBranch.name);
}

async function seedSuperAdmin() {
  console.log('👤 Seeding super admin user...');

  // Create user
  const user = await prisma.user.upsert({
    where: { email: 'admin@repairshop.com' },
    update: {},
    create: {
      email: 'admin@repairshop.com',
    },
  });

  // Get HQ branch
  const hqBranch = await prisma.branch.findUnique({
    where: { code: 'HQ' },
  });

  if (!hqBranch) {
    throw new Error('HQ branch not found');
  }

  // Create profile
  const profile = await prisma.profile.upsert({
    where: { userId: user.id },
    update: {},
    create: {
      userId: user.id,
      fullName: 'Super Administrator',
      phone: '+62-812-3456-7890',
      status: UserStatus.ACTIVE,
      branchId: hqBranch.id,
    },
  });

  // Get Super Admin role
  const superAdminRole = await prisma.role.findUnique({
    where: { type: RoleType.SUPER_ADMIN },
  });

  if (!superAdminRole) {
    throw new Error('Super Admin role not found');
  }

  // Assign role to user
  await prisma.userRole.upsert({
    where: {
      profileId_roleId: {
        profileId: profile.id,
        roleId: superAdminRole.id,
      },
    },
    update: {},
    create: {
      profileId: profile.id,
      roleId: superAdminRole.id,
    },
  });

  console.log('✅ Super admin user created:', user.email);
  console.log('   Password will be set via Supabase Auth');
}

async function main() {
  console.log('🌱 Starting database seeding...\n');

  try {
    await seedBranches();
    await seedRoles();
    await seedPermissions();
    await seedRolePermissions();
    await seedSuperAdmin();

    console.log('\n✨ Database seeding completed successfully!');
  } catch (error) {
    console.error('❌ Error seeding database:', error);
    throw error;
  }
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
