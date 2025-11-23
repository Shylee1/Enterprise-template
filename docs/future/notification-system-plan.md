# User Notification System - Implementation Plan

**Status:** 📋 Planned (Not Started)
**Priority:** Medium
**Estimated Time:** 10-12 hours
**Complexity:** Medium-High

---

## Overview

Implement a comprehensive real-time notification system with in-app notifications, bell icon with badge, dropdown preview, and full notification management page.

---

## Features

### Core Features

- ✅ In-app notifications (bell icon with unread badge)
- ✅ Real-time delivery using Supabase Realtime
- ✅ Notification types: INFO, SUCCESS, WARNING, ERROR
- ✅ Notification categories: SYSTEM, USER_ACTION, AUDIT, SECURITY, BRANCH, ROLE
- ✅ Read/unread status tracking
- ✅ Notification list view with filtering
- ✅ Mark as read/unread
- ✅ Delete individual notifications
- ✅ Clear all notifications
- ✅ Toast notifications for new items

### Optional Features

- ⭐ Notification preferences (enable/disable by type/category)
- ⭐ Email notifications
- ⭐ Push notifications
- ⭐ Notification scheduling
- ⭐ Auto-delete old notifications (30+ days)

---

## Database Schema Design

### New Enums

```prisma
enum NotificationType {
  INFO
  SUCCESS
  WARNING
  ERROR
}

enum NotificationCategory {
  SYSTEM
  USER_ACTION
  AUDIT
  SECURITY
  BRANCH
  ROLE
}
```

### Notifications Table

```prisma
model Notification {
  id          String               @id @default(uuid())
  userId      String               @map("user_id")
  type        NotificationType
  category    NotificationCategory
  title       String
  message     String
  metadata    Json?                // Additional data (e.g., resource ID, action)
  isRead      Boolean              @default(false) @map("is_read")
  readAt      DateTime?            @map("read_at")
  createdAt   DateTime             @default(now()) @map("created_at")

  // Relations
  user        User                 @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@index([userId])
  @@index([isRead])
  @@index([createdAt])
  @@map("notifications")
}
```

### Add to User Model

```prisma
model User {
  // ... existing fields
  notifications  Notification[]
}
```

---

## File Structure

```
features/notifications/
├── actions/
│   ├── get-notifications.ts          # Fetch paginated notifications
│   ├── mark-as-read.ts                # Mark single notification as read
│   ├── mark-all-as-read.ts            # Mark all as read
│   ├── delete-notification.ts         # Delete single notification
│   ├── clear-all-notifications.ts     # Clear all notifications
│   └── index.ts                       # Export all actions
├── services/
│   ├── notification.service.ts        # Create notification logic
│   └── index.ts                       # Export services
├── components/
│   ├── notification-bell.tsx          # Bell icon with badge (header)
│   ├── notification-dropdown.tsx      # Dropdown with recent notifications
│   ├── notification-list.tsx          # Full notification list page
│   ├── notification-item.tsx          # Single notification display
│   ├── notification-filters.tsx       # Filter by type/category
│   └── notification-preferences.tsx   # User preferences (optional)
├── hooks/
│   ├── useRealtimeNotifications.ts    # Real-time notification updates
│   └── index.ts                       # Export hooks
├── types/
│   └── index.ts                       # TypeScript types
└── lib/
    └── notification-triggers.ts       # Helper functions to trigger notifications

app/(dashboard)/notifications/
└── page.tsx                           # Full notification list page

lib/hooks/
└── index.ts                           # Add notification hook export
```

---

## Implementation Plan

### Phase 1: Database Setup (30 minutes)

**Tasks:**

1. Add `NotificationType` and `NotificationCategory` enums to `prisma/schema.prisma`
2. Add `Notification` model with indexes
3. Add `notifications` relation to `User` model
4. Run migration: `npx prisma migrate dev --name add_notifications_table`
5. Verify migration success in Supabase

**Files:**

- `prisma/schema.prisma`

---

### Phase 2: Service Layer (1 hour)

**Create:** `features/notifications/services/notification.service.ts`

**Functions:**

```typescript
// Core functions
createNotification(data: CreateNotificationInput): Promise<Notification>
createBulkNotifications(userIds: string[], data: NotificationData): Promise<void>
getNotifications(userId: string, params: FilterParams): Promise<PaginatedNotifications>
getUnreadCount(userId: string): Promise<number>

// Update functions
markAsRead(notificationId: string, userId: string): Promise<void>
markAllAsRead(userId: string): Promise<void>

// Delete functions
deleteNotification(notificationId: string, userId: string): Promise<void>
clearAllNotifications(userId: string): Promise<void>
```

**Create:** `features/notifications/lib/notification-triggers.ts`

**Helper functions:**

```typescript
notifyUserCreated(userId: string, createdBy: string): Promise<void>
notifyUserUpdated(userId: string, changes: object): Promise<void>
notifyBranchChange(userId: string, branchName: string): Promise<void>
notifyRoleChange(userId: string, roleName: string): Promise<void>
notifySecurityAlert(userId: string, message: string): Promise<void>
notifySystemMessage(userIds: string[], message: string): Promise<void>
```

**Files:**

- `features/notifications/services/notification.service.ts`
- `features/notifications/lib/notification-triggers.ts`
- `features/notifications/types/index.ts`

---

### Phase 3: Server Actions (1 hour)

**Create actions in:** `features/notifications/actions/`

1. **get-notifications.ts**
   - Fetch paginated notifications
   - Support filtering by type, category, read status
   - Sort by createdAt DESC

2. **mark-as-read.ts**
   - Mark single notification as read
   - Update readAt timestamp
   - Return success/error

3. **mark-all-as-read.ts**
   - Mark all user notifications as read
   - Bulk update
   - Return count updated

4. **delete-notification.ts**
   - Delete single notification
   - Verify ownership
   - Return success/error

5. **clear-all-notifications.ts**
   - Delete all user notifications
   - Optional: keep unread
   - Return count deleted

6. **index.ts**
   - Export all actions

**Files:**

- `features/notifications/actions/get-notifications.ts`
- `features/notifications/actions/mark-as-read.ts`
- `features/notifications/actions/mark-all-as-read.ts`
- `features/notifications/actions/delete-notification.ts`
- `features/notifications/actions/clear-all-notifications.ts`
- `features/notifications/actions/index.ts`

---

### Phase 4: Real-time Hook (1 hour)

**Create:** `features/notifications/hooks/useRealtimeNotifications.ts`

**Features:**

```typescript
export function useRealtimeNotifications() {
  const [unreadCount, setUnreadCount] = useState(0)

  useEffect(() => {
    // Subscribe to notifications table
    const channel = supabase
      .channel('notifications')
      .on(
        'postgres_changes',
        {
          event: 'INSERT',
          schema: 'public',
          table: 'notifications',
          filter: `user_id=eq.${userId}`,
        },
        payload => {
          // Update unread count
          setUnreadCount(prev => prev + 1)

          // Show toast notification
          toast.info(payload.new.title, {
            description: payload.new.message,
          })

          // Trigger refresh callback
          onNotificationReceived?.(payload.new)
        }
      )
      .subscribe()

    return () => {
      supabase.removeChannel(channel)
    }
  }, [userId])

  return { unreadCount, refresh }
}
```

**Pattern:** Follow existing `useRealtimeUsers.ts` and `useRealtimeBranches.ts` patterns

**Files:**

- `features/notifications/hooks/useRealtimeNotifications.ts`
- `features/notifications/hooks/index.ts`
- `lib/hooks/index.ts` (add export)

---

### Phase 5: Header UI - Bell & Dropdown (2 hours)

#### 5.1 Create NotificationBell Component

**File:** `features/notifications/components/notification-bell.tsx`

**Features:**

- Bell icon from lucide-react
- Badge with unread count (hide if 0)
- Popover trigger
- Use `useRealtimeNotifications` hook
- Loading state
- Click opens dropdown

**UI Components:**

- `<Button variant="ghost" size="icon">`
- `<Bell className="h-5 w-5" />`
- `<Badge>` for unread count
- `<Popover>` wrapper

#### 5.2 Create NotificationDropdown Component

**File:** `features/notifications/components/notification-dropdown.tsx`

**Features:**

- Show last 5 notifications
- ScrollArea for overflow
- "Mark all as read" button
- "View all" link to `/notifications`
- Empty state ("No notifications")
- Loading state

**UI Components:**

- `<PopoverContent>`
- `<ScrollArea>`
- `<Button>` for actions
- `<Separator>` between notifications

#### 5.3 Create NotificationItem Component

**File:** `features/notifications/components/notification-item.tsx`

**Features:**

- Icon based on type (Info, CheckCircle, AlertTriangle, XCircle)
- Title (bold)
- Message (truncate if long)
- Timestamp (relative: "2 minutes ago")
- Unread indicator (blue dot)
- Click to mark as read
- Delete button (X icon, hover to show)

**Props:**

```typescript
interface NotificationItemProps {
  notification: Notification
  compact?: boolean
  onRead?: () => void
  onDelete?: () => void
}
```

#### 5.4 Integrate into Dashboard Layout

**File:** `app/(dashboard)/layout.tsx`

**Changes:**

- Import `<NotificationBell />`
- Add to header (next to user info)
- Wrap in Suspense boundary

**Location in header:**

```
[Logo] [Nav Links] ... [NotificationBell] [User Dropdown] [Logout]
```

**Files:**

- `features/notifications/components/notification-bell.tsx`
- `features/notifications/components/notification-dropdown.tsx`
- `features/notifications/components/notification-item.tsx`
- `app/(dashboard)/layout.tsx`

---

### Phase 6: Full Notification Page (1.5 hours)

#### 6.1 Create NotificationList Component

**File:** `features/notifications/components/notification-list.tsx`

**Features:**

- Fetch notifications with pagination
- useRealtimeNotifications integration
- Filter buttons (All, Unread, Read)
- Table layout with columns:
  - Type icon
  - Title & Message
  - Category badge
  - Timestamp
  - Actions (Mark read, Delete)
- Bulk actions:
  - "Mark all as read" button
  - "Clear all" button (with confirmation)
- Pagination controls
- Loading skeleton
- Empty state

**UI Components:**

- `<Card>`
- `<Table>`
- `<Button>`
- `<Badge>`
- `<Pagination>`

#### 6.2 Create NotificationFilters Component

**File:** `features/notifications/components/notification-filters.tsx`

**Features:**

- Filter by read status (All, Unread, Read)
- Filter by type (All, Info, Success, Warning, Error)
- Filter by category (All, System, User Action, Audit, Security, Branch, Role)
- Optional: Date range picker
- Optional: Search by title/message

**UI Components:**

- `<Tabs>` for quick filters
- `<Select>` for dropdowns
- `<Input>` for search

#### 6.3 Create Notification Page

**File:** `app/(dashboard)/notifications/page.tsx`

**Features:**

- Server component
- Fetch initial notifications
- Render `<NotificationList />`
- Page title: "Notifications"
- Breadcrumb navigation

**Structure:**

```typescript
export default async function NotificationsPage() {
  const user = await getCurrentUser();
  const initialNotifications = await getNotifications(user.id, {
    page: 1,
    limit: 20
  });

  return (
    <div className="container mx-auto py-6">
      <h1 className="text-3xl font-bold mb-6">Notifications</h1>
      <NotificationList initialData={initialNotifications} />
    </div>
  );
}
```

#### 6.4 Add to Navigation

**File:** `app/(dashboard)/layout.tsx`

**Changes:**

- Add "Notifications" link to navigation menu
- Highlight active when on `/notifications`

**Files:**

- `features/notifications/components/notification-list.tsx`
- `features/notifications/components/notification-filters.tsx`
- `app/(dashboard)/notifications/page.tsx`
- `app/(dashboard)/layout.tsx`

---

### Phase 7: Integration with Existing Features (2 hours)

#### 7.1 User Actions Integration

**Files to modify:**

- `features/users/actions/create-user.ts`
- `features/users/actions/update-user.ts`
- `features/users/actions/delete-user.ts`

**Notifications to add:**

**create-user.ts:**

```typescript
// After user creation
await notifyUserCreated(user.id, currentUser.name)
```

**update-user.ts:**

```typescript
// If role changed
if (oldRole !== newRole) {
  await notifyRoleChange(userId, newRole.name)
}

// If branch changed
if (oldBranch !== newBranch) {
  await notifyBranchChange(userId, newBranch.name)
}
```

**delete-user.ts:**

```typescript
// Notify admins that user was deleted
await notifySystemMessage(adminUserIds, `User ${user.name} was deleted`)
```

#### 7.2 Branch Actions Integration

**Files to modify:**

- `features/branches/actions/create-branch.ts`
- `features/branches/actions/update-branch.ts`
- `features/branches/actions/delete-branch.ts`

**Notifications to add:**

**create-branch.ts:**

```typescript
// Notify branch manager
await createNotification({
  userId: branchManagerId,
  type: 'INFO',
  category: 'BRANCH',
  title: 'New Branch Created',
  message: `You have been assigned to ${branch.name}`,
})
```

**update-branch.ts:**

```typescript
// Notify all branch users of changes
await createBulkNotifications(branchUserIds, {
  type: 'INFO',
  category: 'BRANCH',
  title: 'Branch Updated',
  message: `${branch.name} has been updated`,
})
```

**delete-branch.ts:**

```typescript
// Notify affected users
await createBulkNotifications(branchUserIds, {
  type: 'WARNING',
  category: 'BRANCH',
  title: 'Branch Deleted',
  message: `${branch.name} has been deleted. Contact admin for reassignment.`,
})
```

#### 7.3 Auth Actions Integration

**Files to modify:**

- `features/auth/actions/register.ts`
- `features/auth/actions/login.ts` (optional)

**Notifications to add:**

**register.ts:**

```typescript
// Welcome notification
await createNotification({
  userId: user.id,
  type: 'SUCCESS',
  category: 'SYSTEM',
  title: 'Welcome to RepairShop',
  message: 'Your account has been created successfully',
})
```

**login.ts (optional):**

```typescript
// Security: Notify on new device login
if (isNewDevice) {
  await createNotification({
    userId: user.id,
    type: 'WARNING',
    category: 'SECURITY',
    title: 'New Device Login',
    message: `Login from ${deviceInfo}`,
  })
}
```

#### 7.4 Audit Logging Integration (Optional)

**Files to modify:**

- `features/audit/services/audit.service.ts`

**Notifications to add:**

```typescript
// For critical audit events
if (action === AuditAction.DELETE && resource === 'users') {
  // Notify super admins
  await notifySystemMessage(superAdminIds, {
    type: 'WARNING',
    category: 'AUDIT',
    title: 'User Deleted',
    message: `User ${resourceId} was deleted by ${currentUser.name}`,
  })
}
```

**Files:**

- `features/users/actions/*.ts` (3 files)
- `features/branches/actions/*.ts` (3 files)
- `features/auth/actions/*.ts` (2 files)
- `features/audit/services/audit.service.ts` (optional)

---

### Phase 8: Notification Preferences (1 hour, Optional)

#### 8.1 Database Schema

**Add to schema.prisma:**

```prisma
model NotificationPreference {
  id              String               @id @default(uuid())
  userId          String               @unique @map("user_id")
  enabledTypes    NotificationType[]   @default([INFO, SUCCESS, WARNING, ERROR])
  enabledCategories NotificationCategory[] @default([SYSTEM, USER_ACTION, AUDIT, SECURITY, BRANCH, ROLE])
  emailNotifications Boolean           @default(false) @map("email_notifications")
  createdAt       DateTime             @default(now()) @map("created_at")
  updatedAt       DateTime             @updatedAt @map("updated_at")

  // Relations
  user            User                 @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@map("notification_preferences")
}

// Add to User model
model User {
  // ... existing fields
  notificationPreferences NotificationPreference?
}
```

**Run migration:**

```bash
npx prisma migrate dev --name add_notification_preferences
```

#### 8.2 Create Preferences Component

**File:** `features/notifications/components/notification-preferences.tsx`

**Features:**

- Toggle switches for each notification type
- Toggle switches for each category
- Toggle for email notifications (future)
- Save button
- Success toast on save

**UI:**

```
Notification Preferences

Notification Types:
[ ] Info
[ ] Success
[ ] Warning
[ ] Error

Notification Categories:
[ ] System Messages
[ ] User Actions
[ ] Audit Logs
[ ] Security Alerts
[ ] Branch Updates
[ ] Role Changes

Other Settings:
[ ] Email Notifications (Coming soon)

[Save Preferences]
```

#### 8.3 Update Service Logic

**File:** `features/notifications/services/notification.service.ts`

**Add preference check:**

```typescript
export async function createNotification(data: CreateNotificationInput) {
  // Check user preferences
  const prefs = await getUserPreferences(data.userId)

  if (!prefs.enabledTypes.includes(data.type)) {
    return // Skip notification
  }

  if (!prefs.enabledCategories.includes(data.category)) {
    return // Skip notification
  }

  // Create notification
  await prisma.notification.create({ data })
}
```

#### 8.4 Add Preferences Page

**File:** `app/(dashboard)/notifications/preferences/page.tsx`

**Structure:**

```typescript
export default async function PreferencesPage() {
  const user = await getCurrentUser();
  const preferences = await getUserPreferences(user.id);

  return (
    <div className="container mx-auto py-6">
      <h1 className="text-3xl font-bold mb-6">Notification Preferences</h1>
      <NotificationPreferences initialData={preferences} />
    </div>
  );
}
```

**Files:**

- `prisma/schema.prisma`
- `features/notifications/components/notification-preferences.tsx`
- `features/notifications/services/notification.service.ts`
- `app/(dashboard)/notifications/preferences/page.tsx`

---

### Phase 9: Testing & Polish (1 hour)

#### 9.1 Manual Testing Checklist

**Database:**

- [ ] Migration runs successfully
- [ ] Indexes are created
- [ ] Foreign keys work correctly

**Service Layer:**

- [ ] Create single notification
- [ ] Create bulk notifications
- [ ] Fetch notifications with pagination
- [ ] Get unread count
- [ ] Mark single as read
- [ ] Mark all as read
- [ ] Delete single notification
- [ ] Clear all notifications

**Real-time:**

- [ ] New notifications appear instantly
- [ ] Unread count updates in real-time
- [ ] Toast notifications appear
- [ ] Multiple browser tabs sync

**UI - Bell & Dropdown:**

- [ ] Bell icon displays unread badge
- [ ] Badge hides when count is 0
- [ ] Dropdown shows last 5 notifications
- [ ] "View all" link works
- [ ] "Mark all as read" button works
- [ ] Empty state shows correctly

**UI - Full Page:**

- [ ] Notifications load with pagination
- [ ] Filters work (All, Unread, Read)
- [ ] Type filter works
- [ ] Category filter works
- [ ] Mark as read button works
- [ ] Delete button works
- [ ] Clear all works (with confirmation)
- [ ] Pagination works

**Integration:**

- [ ] User creation sends notification
- [ ] User update sends notification
- [ ] Branch change sends notification
- [ ] Role change sends notification
- [ ] Welcome message on registration

**Preferences (if implemented):**

- [ ] Toggle switches work
- [ ] Save button works
- [ ] Preferences are respected
- [ ] Disabled types don't create notifications

#### 9.2 UI Polish

**Loading States:**

- Add skeleton loaders for:
  - Notification list
  - Dropdown content
  - Unread count
- Use Suspense boundaries

**Empty States:**

- "No notifications" with icon
- "No unread notifications"
- "All caught up!" message

**Error Handling:**

- Toast error on failed actions
- Retry button on fetch errors
- Graceful fallback for real-time errors

**Responsive Design:**

- Mobile: Full-width dropdown
- Tablet: Adjust notification item layout
- Desktop: Optimal width for dropdown (400px)

**Animations:**

- Fade in new notifications
- Slide out deleted notifications
- Badge number animation
- Smooth dropdown open/close

**Accessibility:**

- ARIA labels for bell icon
- Keyboard navigation in dropdown
- Screen reader announcements
- Focus management

#### 9.3 Performance

**Database:**

- [x] Indexes on userId, isRead, createdAt (already in schema)
- [ ] Consider composite index: (userId, isRead, createdAt)

**Queries:**

- Limit dropdown to 5 notifications
- Paginate full list (20 per page)
- Use cursor-based pagination for better performance

**Real-time:**

- Single channel per user
- Unsubscribe on component unmount
- Debounce rapid updates

**Auto-cleanup (Optional):**

```sql
-- Delete notifications older than 30 days
DELETE FROM notifications
WHERE created_at < NOW() - INTERVAL '30 days';
```

**Schedule:** Create cron job or background task

---

### Phase 10: Documentation (30 minutes)

#### 10.1 Update workflow.md

**Add to "Completed Features" section:**

```markdown
12. User Notification System

- Real-time notifications with Supabase
- Bell icon with unread badge
- Dropdown with recent notifications
- Full notification page with filters
- Mark as read/unread functionality
- Integration with user, branch, auth actions
- Optional: Notification preferences
```

#### 10.2 Create Notification Guide

**File:** `docs/notifications.md`

**Content:**

````markdown
# Notification System Guide

## Overview

The notification system provides real-time in-app notifications...

## Triggering Notifications

### Basic Usage

```typescript
import { createNotification } from '@/features/notifications/services'

await createNotification({
  userId: user.id,
  type: 'SUCCESS',
  category: 'USER_ACTION',
  title: 'Profile Updated',
  message: 'Your profile has been updated successfully',
  metadata: { userId: user.id, action: 'update' },
})
```
````

### Bulk Notifications

```typescript
import { createBulkNotifications } from '@/features/notifications/services'

await createBulkNotifications(userIds, {
  type: 'INFO',
  category: 'SYSTEM',
  title: 'Maintenance Notice',
  message: 'System maintenance scheduled for...',
})
```

### Helper Functions

```typescript
import {
  notifyUserCreated,
  notifyBranchChange,
  notifyRoleChange,
} from '@/features/notifications/lib/notification-triggers'

await notifyUserCreated(userId, createdByName)
await notifyBranchChange(userId, newBranchName)
await notifyRoleChange(userId, newRoleName)
```

## Notification Types

- **INFO:** General information
- **SUCCESS:** Successful actions
- **WARNING:** Important warnings
- **ERROR:** Error notifications

## Notification Categories

- **SYSTEM:** System-wide messages
- **USER_ACTION:** User-related actions
- **AUDIT:** Audit log events
- **SECURITY:** Security alerts
- **BRANCH:** Branch updates
- **ROLE:** Role changes

## Real-time Integration

Notifications are delivered in real-time using Supabase Realtime...

## Best Practices

1. Use appropriate type and category
2. Keep titles short (< 50 chars)
3. Keep messages concise (< 200 chars)
4. Include relevant metadata
5. Don't spam users with too many notifications

````

#### 10.3 API Reference

**Add to guide:**
```markdown
## API Reference

### createNotification(data)
Creates a single notification.

**Parameters:**
- `userId` (string): Target user ID
- `type` (NotificationType): Notification type
- `category` (NotificationCategory): Notification category
- `title` (string): Notification title
- `message` (string): Notification message
- `metadata` (object, optional): Additional data

**Returns:** Promise<Notification>

### getNotifications(userId, params)
Fetches paginated notifications.

**Parameters:**
- `userId` (string): User ID
- `params` (object):
  - `page` (number): Page number
  - `limit` (number): Items per page
  - `type` (string, optional): Filter by type
  - `category` (string, optional): Filter by category
  - `isRead` (boolean, optional): Filter by read status

**Returns:** Promise<PaginatedNotifications>
````

**Files:**

- `workflow.md`
- `docs/notifications.md`

---

## Technical Requirements

### Prerequisites

- ✅ Prisma ORM configured
- ✅ Supabase configured with Realtime enabled
- ✅ shadcn/ui components installed
- ✅ Existing auth system working
- ✅ Server Actions pattern established

### Dependencies (Already Installed)

- `@prisma/client`
- `@supabase/supabase-js`
- `@supabase/ssr`
- `react-hook-form`
- `zod`
- `sonner` (toast notifications)
- `lucide-react` (icons)
- `date-fns` (date formatting)

### No New Dependencies Required

All required packages are already installed in the project.

---

## Testing Strategy

### Unit Tests (Optional)

```typescript
// Test notification service
describe('notification.service', () => {
  it('should create notification', async () => {
    const notification = await createNotification({...});
    expect(notification.userId).toBe(userId);
  });

  it('should mark notification as read', async () => {
    await markAsRead(notificationId, userId);
    const notification = await getNotification(notificationId);
    expect(notification.isRead).toBe(true);
  });
});
```

### Integration Tests

```typescript
// Test real-time updates
describe('useRealtimeNotifications', () => {
  it('should update unread count on new notification', async () => {
    // Create notification
    // Verify hook updates
  })
})
```

### E2E Tests with Playwright

```typescript
test('notification bell shows unread count', async ({ page }) => {
  await page.goto('/')

  // Create notification via API

  // Verify bell shows badge
  const badge = page.locator('[data-testid="notification-badge"]')
  await expect(badge).toHaveText('1')
})

test('mark notification as read', async ({ page }) => {
  await page.goto('/notifications')

  // Click notification
  await page.click('[data-testid="notification-item"]')

  // Verify marked as read
  await expect(page.locator('[data-testid="unread-indicator"]')).not.toBeVisible()
})
```

---

## Performance Considerations

### Database Optimization

- **Indexes:** userId, isRead, createdAt (composite)
- **Pagination:** Cursor-based for large datasets
- **Archival:** Auto-delete notifications > 30 days old

### Real-time Optimization

- **Single Channel:** One subscription per user
- **Selective Listening:** Filter by userId server-side
- **Debouncing:** Prevent rapid UI updates

### Caching (Optional)

- Cache unread count (Redis)
- Invalidate on new notification
- TTL: 1 minute

### Bundle Size

- Notification components: ~15KB
- Real-time hook: ~5KB
- Total impact: Minimal (~20KB gzipped)

---

## Security Considerations

### Authorization

- ✅ Users can only see their own notifications
- ✅ Users can only mark read/delete their own notifications
- ✅ Server-side validation on all actions

### SQL Injection

- ✅ Prisma provides parameterized queries
- ✅ No raw SQL in notification system

### XSS Prevention

- ⚠️ Sanitize notification title and message
- ⚠️ Validate metadata JSON structure
- ⚠️ Escape HTML in notification display

### Rate Limiting (Optional)

- Limit notification creation (100/hour per user)
- Prevent spam/abuse
- Implement in service layer

---

## Rollout Strategy

### Phase 1: Core (MVP)

- Database setup
- Service layer
- Server actions
- Real-time hook
- Bell icon with dropdown
- Basic notification page

**Timeline:** 6 hours
**Goal:** Functional notification system

### Phase 2: Enhanced UI

- Full notification page with filters
- Pagination
- Bulk actions
- Polish & animations

**Timeline:** 2 hours
**Goal:** Production-ready UI

### Phase 3: Integration

- Connect to existing features
- User actions
- Branch actions
- Auth actions

**Timeline:** 2 hours
**Goal:** System-wide notifications

### Phase 4: Optional Features

- Notification preferences
- Email notifications
- Push notifications
- Auto-cleanup

**Timeline:** 2-4 hours
**Goal:** Advanced features

---

## Success Metrics

### Technical Metrics

- **Real-time Latency:** < 1 second from creation to display
- **Page Load Time:** < 100ms impact on dashboard
- **Database Queries:** < 50ms for notification fetch
- **Unread Count Query:** < 10ms

### User Experience Metrics

- **Notification Visibility:** 100% of notifications delivered
- **Read Rate:** > 70% of notifications marked as read
- **Click-through Rate:** > 30% of notifications clicked
- **User Satisfaction:** Positive feedback on usefulness

---

## Future Enhancements

### Email Notifications

- Send email for important notifications
- User preference to enable/disable
- Email templates with notification content
- Queue system (Bull/Redis)

### Push Notifications

- Browser push notifications
- Service worker setup
- Push subscription management
- User opt-in required

### Notification Channels

- SMS notifications (Twilio)
- Slack integration
- Webhook notifications

### Advanced Features

- Notification scheduling (send at specific time)
- Notification templates
- Notification analytics dashboard
- Notification history export

### Mobile App

- React Native mobile app
- Push notifications via Firebase
- Sync with web notifications

---

## Troubleshooting

### Issue: Real-time notifications not working

**Solution:**

- Check Supabase Realtime is enabled in project settings
- Verify subscription is active (check console logs)
- Ensure userId filter is correct
- Check browser console for errors

### Issue: Unread count not updating

**Solution:**

- Verify `isRead` field is being updated
- Check if real-time subscription includes UPDATE events
- Force refresh by calling `getUnreadCount()`

### Issue: Notifications not appearing

**Solution:**

- Check user has notifications in database
- Verify userId matches logged-in user
- Check notification service is creating notifications correctly
- Review server logs for errors

### Issue: Performance degradation

**Solution:**

- Add indexes if missing
- Implement cursor-based pagination
- Enable auto-cleanup for old notifications
- Consider caching unread count

---

## Maintenance

### Regular Tasks

- **Weekly:** Review notification metrics
- **Monthly:** Analyze notification read rates
- **Quarterly:** Clean up old notifications (30+ days)
- **Yearly:** Review and update notification categories

### Monitoring

- Track notification creation rate
- Monitor real-time connection health
- Alert on failed notification delivery
- Dashboard for notification analytics

---

## Estimated Effort Summary

| Phase               | Tasks                      | Time      | Complexity |
| ------------------- | -------------------------- | --------- | ---------- |
| 1. Database Setup   | Schema, migration          | 30 min    | Low        |
| 2. Service Layer    | Services, triggers         | 1 hour    | Medium     |
| 3. Server Actions   | CRUD actions               | 1 hour    | Low        |
| 4. Real-time Hook   | Supabase subscription      | 1 hour    | Medium     |
| 5. Header UI        | Bell, dropdown, item       | 2 hours   | Medium     |
| 6. Full Page        | List, filters, pagination  | 1.5 hours | Medium     |
| 7. Integration      | User, branch, auth actions | 2 hours   | High       |
| 8. Preferences      | Optional feature           | 1 hour    | Low        |
| 9. Testing & Polish | Manual testing, UI polish  | 1 hour    | Medium     |
| 10. Documentation   | Workflow, guide, API docs  | 30 min    | Low        |

**Total Time:** 10-12 hours
**Total Complexity:** Medium-High

---

## Getting Started

When ready to implement, start with:

1. **Create GitHub Issue:**

   ```bash
   gh issue create --title "[P2] User Notification System" \
     --label "p2-medium,feature" \
     --body "Implement real-time notification system. See docs/future/notification-system-plan.md"
   ```

2. **Create Feature Branch:**

   ```bash
   git checkout -b feature/notification-system
   ```

3. **Begin Phase 1:**
   - Open `prisma/schema.prisma`
   - Add enums and Notification model
   - Run migration

4. **Follow Plan:**
   - Complete each phase sequentially
   - Test thoroughly after each phase
   - Commit frequently with clear messages

---

**Plan Created:** 2025-11-21
**Status:** Ready for Implementation
**Next Step:** Create GitHub issue and begin Phase 1
