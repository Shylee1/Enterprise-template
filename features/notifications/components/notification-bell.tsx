'use client'

import { useState, useEffect } from 'react'
import { Bell } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/popover'
import { Badge } from '@/components/ui/badge'
import { NotificationList } from './notification-list'
import { getUnreadCountAction } from '../actions'
import { useRealtimeNotifications } from '../hooks'

interface NotificationBellProps {
  profileId: string
}

export function NotificationBell({ profileId }: NotificationBellProps) {
  const [unreadCount, setUnreadCount] = useState(0)
  const [open, setOpen] = useState(false)

  // Setup real-time notifications
  const { lastUpdate } = useRealtimeNotifications({
    profileId,
    onUpdate: () => {
      loadUnreadCount()
    },
  })

  useEffect(() => {
    loadUnreadCount()
  }, [lastUpdate])

  const loadUnreadCount = async () => {
    const count = await getUnreadCountAction()
    setUnreadCount(count)
  }

  const handleUpdate = () => {
    loadUnreadCount()
  }

  return (
    <Popover open={open} onOpenChange={setOpen}>
      <PopoverTrigger asChild>
        <Button variant="ghost" size="icon" className="relative">
          <Bell className="h-5 w-5" />
          {unreadCount > 0 && (
            <Badge
              variant="destructive"
              className="absolute -top-1 -right-1 flex h-5 w-5 items-center justify-center rounded-full p-0 text-xs"
            >
              {unreadCount > 99 ? '99+' : unreadCount}
            </Badge>
          )}
        </Button>
      </PopoverTrigger>
      <PopoverContent className="w-[400px] p-0" align="end">
        <NotificationList onUpdate={handleUpdate} />
      </PopoverContent>
    </Popover>
  )
}
