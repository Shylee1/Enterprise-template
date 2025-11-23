import { getCurrentUser } from '@/features/auth/utils'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'

export default async function DashboardPage() {
  const user = await getCurrentUser()

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-3xl font-bold">Dashboard</h1>
        <p className="text-muted-foreground">Welcome back, {user?.profile.fullName}</p>
      </div>

      <div className="grid grid-cols-1 gap-6 md:grid-cols-2 lg:grid-cols-3">
        <Card>
          <CardHeader>
            <CardTitle>Your Profile</CardTitle>
            <CardDescription>Personal information</CardDescription>
          </CardHeader>
          <CardContent>
            <dl className="space-y-2">
              <div>
                <dt className="text-muted-foreground text-sm font-medium">Email</dt>
                <dd className="text-sm">{user?.email}</dd>
              </div>
              <div>
                <dt className="text-muted-foreground text-sm font-medium">Branch</dt>
                <dd className="text-sm">{user?.profile.branch.name}</dd>
              </div>
              <div>
                <dt className="text-muted-foreground text-sm font-medium">Role</dt>
                <dd className="text-sm">
                  {user?.profile.userRoles[0]?.role.name || 'No role assigned'}
                </dd>
              </div>
            </dl>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Quick Stats</CardTitle>
            <CardDescription>System overview</CardDescription>
          </CardHeader>
          <CardContent>
            <p className="text-muted-foreground text-sm">Statistics coming soon...</p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>Recent Activity</CardTitle>
            <CardDescription>Latest updates</CardDescription>
          </CardHeader>
          <CardContent>
            <p className="text-muted-foreground text-sm">Activity log coming soon...</p>
          </CardContent>
        </Card>
      </div>
    </div>
  )
}
