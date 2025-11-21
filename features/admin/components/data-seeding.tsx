'use client';

import { useState } from 'react';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Button } from '@/components/ui/button';
import { toast } from 'sonner';
import { seedSampleDataAction } from '../actions';

export function DataSeeding() {
  const [seeding, setSeeding] = useState(false);

  const handleSeedData = async () => {
    if (!confirm('Deploy sample test data? This will add users and branches to the database.')) {
      return;
    }

    setSeeding(true);
    try {
      const result = await seedSampleDataAction();
      toast.success(result.message || 'Sample data seeded successfully');
      toast.info('Test password for all users: test1234');
    } catch (error) {
      toast.error('Failed to seed data');
    } finally {
      setSeeding(false);
    }
  };

  return (
    <Card>
      <CardHeader>
        <CardTitle>🌱 Seed Sample Data</CardTitle>
        <CardDescription>
          Deploy complete test dataset for development and testing
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="space-y-2">
          <h4 className="font-semibold">This will create:</h4>
          <ul className="list-disc list-inside space-y-1 text-sm text-muted-foreground">
            <li><strong>1 General Manager:</strong> gm@test.com</li>
            <li><strong>Branches:</strong> Malang (MLG), Jogja (JOG), Sub Jogja (SJOG)</li>
            <li><strong>Branch Managers:</strong> bm_mlg@test.com, bm_jog@test.com</li>
            <li><strong>Staff Admins:</strong> sa_mlg@test.com, sa_jog@test.com, sa_sjog@test.com</li>
            <li><strong>Technicians:</strong> tech_mlg@test.com, tech_jog@test.com</li>
            <li><strong>Regular Users:</strong> user_mlg@test.com, user_jog@test.com</li>
          </ul>
        </div>

        <div className="bg-yellow-50 border border-yellow-200 rounded-md p-4">
          <p className="text-sm">
            <strong>Password for all test users:</strong> <code className="bg-yellow-100 px-2 py-1 rounded">test1234</code>
          </p>
        </div>

        <div className="bg-blue-50 border border-blue-200 rounded-md p-4">
          <p className="text-sm text-blue-900">
            ℹ️ This will <strong>ADD</strong> data to the existing database. It won't delete anything.
          </p>
        </div>

        <Button onClick={handleSeedData} disabled={seeding} className="w-full" size="lg">
          {seeding ? 'Seeding Data...' : '🌱 Deploy Sample Data'}
        </Button>
      </CardContent>
    </Card>
  );
}
