import Link from 'next/link';
import { getCurrentUser } from '@/features/auth/utils';
import { logout } from '@/features/auth/actions';
import { Button } from '@/components/ui/button';
import { redirect } from 'next/navigation';
import { RoleType } from '@/lib/generated/prisma';

export default async function DashboardLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  const user = await getCurrentUser();

  if (!user) {
    redirect('/login');
  }

  return (
    <div className="min-h-screen bg-background">
      {/* Header */}
      <header className="border-b">
        <div className="container mx-auto px-4 py-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-8">
              <Link href="/" className="text-xl font-bold">
                RepairShop
              </Link>
              <nav className="flex gap-4">
                <Link
                  href="/users"
                  className="text-sm font-medium hover:text-primary transition-colors"
                >
                  Users
                </Link>
                <Link
                  href="/branches"
                  className="text-sm font-medium hover:text-primary transition-colors"
                >
                  Branches
                </Link>
                <Link
                  href="/audit-logs"
                  className="text-sm font-medium hover:text-primary transition-colors"
                >
                  Audit Logs
                </Link>
                {user.profile.userRoles.some(ur => ur.role.type === RoleType.SUPER_ADMIN) && (
                  <Link
                    href="/admin/dev-tools"
                    className="text-sm font-medium hover:text-primary transition-colors text-orange-600"
                  >
                    Dev Tools
                  </Link>
                )}
              </nav>
            </div>
            <div className="flex items-center gap-4">
              <div className="text-sm">
                <p className="font-medium">{user.profile.fullName}</p>
                <p className="text-muted-foreground text-xs">
                  {user.profile.branch.name}
                </p>
              </div>
              <form action={logout}>
                <Button type="submit" variant="outline" size="sm">
                  Logout
                </Button>
              </form>
            </div>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="container mx-auto px-4 py-8">{children}</main>
    </div>
  );
}
