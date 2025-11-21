'use client';

import { useEffect, useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { Switch } from '@/components/ui/switch';
import { toast } from 'sonner';
import { getRolePermissionsAction, updateRolePermissionsAction } from '../actions';

type RolePermission = {
  roleId: string;
  roleName: string;
  roleType: string;
  permissions: {
    id: string;
    resource: string;
    action: string;
    scope: string;
    enabled: boolean;
  }[];
};

export function PermissionMatrix() {
  const [roles, setRoles] = useState<RolePermission[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    fetchRolePermissions();
  }, []);

  const fetchRolePermissions = async () => {
    setLoading(true);
    try {
      const data = await getRolePermissionsAction();
      setRoles(data);
    } catch (error) {
      toast.error('Failed to load permissions');
    } finally {
      setLoading(false);
    }
  };

  const togglePermission = (roleId: string, permissionId: string) => {
    setRoles(prevRoles =>
      prevRoles.map(role =>
        role.roleId === roleId
          ? {
              ...role,
              permissions: role.permissions.map(perm =>
                perm.id === permissionId ? { ...perm, enabled: !perm.enabled } : perm
              ),
            }
          : role
      )
    );
  };

  const saveChanges = async () => {
    setSaving(true);
    try {
      await updateRolePermissionsAction(roles);
      toast.success('Permissions updated successfully');
    } catch (error) {
      toast.error('Failed to update permissions');
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return <Card><CardContent className="p-6">Loading permissions...</CardContent></Card>;
  }

  // Group permissions by resource
  const resources = Array.from(new Set(roles[0]?.permissions.map(p => p.resource) || []));

  return (
    <Card>
      <CardHeader>
        <CardTitle>Role & Permission Matrix</CardTitle>
        <CardDescription>
          Assign permissions to roles. Toggle switches to grant/revoke permissions.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-6">
        {resources.map(resource => (
          <div key={resource} className="space-y-4">
            <h3 className="text-lg font-semibold capitalize">📊 {resource}</h3>
            <div className="overflow-x-auto">
              <table className="w-full border-collapse">
                <thead>
                  <tr className="border-b">
                    <th className="text-left p-2">Role</th>
                    <th className="text-center p-2">Create</th>
                    <th className="text-center p-2">Read</th>
                    <th className="text-center p-2">Update</th>
                    <th className="text-center p-2">Delete</th>
                  </tr>
                </thead>
                <tbody>
                  {roles.map(role => (
                    <tr key={role.roleId} className="border-b">
                      <td className="p-2 font-medium">{role.roleName}</td>
                      {['create', 'read', 'update', 'delete'].map(action => {
                        const perm = role.permissions.find(
                          p => p.resource === resource && p.action === action
                        );
                        return (
                          <td key={action} className="text-center p-2">
                            {perm && (
                              <Switch
                                checked={perm.enabled}
                                onCheckedChange={() => togglePermission(role.roleId, perm.id)}
                              />
                            )}
                          </td>
                        );
                      })}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        ))}

        <Button onClick={saveChanges} disabled={saving} className="w-full">
          {saving ? 'Saving...' : 'Save Permission Changes'}
        </Button>
      </CardContent>
    </Card>
  );
}
