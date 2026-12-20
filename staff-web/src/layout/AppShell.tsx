import * as Dropdown from '@radix-ui/react-dropdown-menu'
import clsx from 'clsx'
import { BadgeCheck, FilePlus2, Inbox, LayoutDashboard, LogOut, Settings, WifiOff } from 'lucide-react'
import { useEffect, useState, type ReactNode } from 'react'
import { NavLink, Outlet, useLocation } from 'react-router'

import { useAuth, useMe } from '@/auth/AuthProvider'
import { AgLogo } from '@/components/Brand'
import { Avatar } from '@/components/ui'
import { t } from '@/i18n'
import { staffRoleLabel } from '@/lib/labels'

interface NavItem {
  to: string
  label: string
  icon: ReactNode
  end?: boolean
}

function useNavItems(): NavItem[] {
  const me = useMe()
  const items: NavItem[] = [
    { to: '/', label: t.dashboard, icon: <LayoutDashboard />, end: true },
    { to: '/leads', label: t.leadInbox, icon: <Inbox /> },
    { to: '/agents', label: t.agents, icon: <BadgeCheck /> },
    { to: '/leads/new', label: t.createLead, icon: <FilePlus2 />, end: true },
  ]
  // Configuration (master data) is for management (admin) staff only, as in the mobile app.
  if (me.staff_role === 'management') items.push({ to: '/configuration', label: t.configuration, icon: <Settings /> })
  return items
}

/** "Lead Inbox" stays highlighted on a lead, but not on Create Lead. */
function isLeadsActive(pathname: string) {
  return pathname.startsWith('/leads') && pathname !== '/leads/new'
}

export function AppShell() {
  const items = useNavItems()
  const { pathname } = useLocation()
  const online = useOnline()

  return (
    <div className="flex min-h-dvh">
      <a href="#main" className="sr-only z-50 rounded-lg bg-white px-3 py-2 focus:not-sr-only focus:fixed focus:top-2 focus:left-2">
        {t.skipToContent}
      </a>

      {/* Tablets and desktop: a side rail, labels shown when there is room. */}
      <aside className="sticky top-0 hidden h-dvh shrink-0 flex-col border-r border-line bg-white md:flex md:w-20 xl:w-60">
        <div className="flex items-center gap-2 px-3 py-5 xl:px-5">
          <AgLogo size={30} showName={false} />
          <span className="hidden text-sm leading-tight font-bold tracking-wider text-navy-dark xl:block">
            AG CAPITAL
            <br />
            CONNECT
          </span>
        </div>
        <nav aria-label={t.mainNavigation} className="flex flex-1 flex-col gap-1 px-2 xl:px-3">
          {items.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              className={({ isActive }) => {
                const active = item.to === '/leads' ? isLeadsActive(pathname) : isActive
                return clsx(
                  'group flex flex-col items-center gap-1 rounded-xl px-2 py-2 text-[11px] font-semibold transition-colors xl:flex-row xl:gap-3 xl:px-3 xl:py-2.5 xl:text-sm',
                  active ? 'bg-gold-light text-navy-dark' : 'text-muted hover:bg-page hover:text-navy',
                )
              }}
              aria-current={item.to === '/leads' && isLeadsActive(pathname) ? 'page' : undefined}
            >
              <span className="[&_svg]:size-5">{item.icon}</span>
              <span className="text-center xl:text-left">{item.label}</span>
            </NavLink>
          ))}
        </nav>
        <div className="border-t border-line p-2 xl:p-3">
          <AccountMenu />
        </div>
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        {/* Phones: a slim top bar with the account menu. */}
        <header className="sticky top-0 z-30 flex items-center justify-between border-b border-line bg-white/95 px-4 py-2 backdrop-blur md:hidden">
          <AgLogo size={24} showName={false} />
          <AccountMenu compact />
        </header>
        {!online && (
          <div role="status" className="flex items-center gap-2 bg-warning-bg px-4 py-2 text-sm text-warning">
            <WifiOff className="size-4" aria-hidden /> {t.offline}
          </div>
        )}
        <main id="main" tabIndex={-1} className="flex-1 pb-20 focus:outline-none md:pb-0">
          <Outlet />
        </main>
      </div>

      {/* Phones: bottom navigation bar. */}
      <nav
        aria-label={t.mainNavigation}
        className="fixed inset-x-0 bottom-0 z-30 flex border-t border-line bg-white pb-[env(safe-area-inset-bottom)] md:hidden"
      >
        {items.map((item) => (
          <NavLink
            key={item.to}
            to={item.to}
            end={item.end}
            className={({ isActive }) => {
              const active = item.to === '/leads' ? isLeadsActive(pathname) : isActive
              return clsx(
                'flex flex-1 flex-col items-center gap-0.5 py-2 text-[11px] font-semibold',
                active ? 'text-navy-dark' : 'text-muted',
              )
            }}
          >
            {({ isActive }) => {
              const active = item.to === '/leads' ? isLeadsActive(pathname) : isActive
              return (
                <>
                  <span className={clsx('rounded-full px-4 py-1 [&_svg]:size-5', active && 'bg-gold-light')}>{item.icon}</span>
                  <span className="max-w-full truncate px-1">{item.label}</span>
                </>
              )
            }}
          </NavLink>
        ))}
      </nav>
    </div>
  )
}

function AccountMenu({ compact = false }: { compact?: boolean }) {
  const me = useMe()
  const { logout } = useAuth()
  const name = me.full_name || me.email || me.phone || ''
  return (
    <Dropdown.Root>
      <Dropdown.Trigger
        className={clsx(
          'flex items-center gap-3 rounded-xl text-left transition-colors hover:bg-page',
          compact ? 'p-1' : 'w-full justify-center p-1.5 xl:justify-start xl:p-2',
        )}
        aria-label={t.account}
      >
        <Avatar name={name} size={compact ? 34 : 38} />
        {!compact && (
          <span className="hidden min-w-0 xl:block">
            <span className="block truncate text-sm font-bold">{name}</span>
            <span className="block truncate text-xs text-muted">{staffRoleLabel(me.staff_role)}</span>
          </span>
        )}
      </Dropdown.Trigger>
      <Dropdown.Portal>
        <Dropdown.Content
          align={compact ? 'end' : 'start'}
          side={compact ? 'bottom' : 'top'}
          sideOffset={6}
          className="z-50 min-w-56 animate-fade-in rounded-xl border border-line bg-white p-1.5 shadow-lg"
        >
          <div className="px-2.5 py-2">
            <p className="truncate text-sm font-bold">{name}</p>
            <p className="truncate text-xs text-muted">{me.email ?? me.phone}</p>
          </div>
          <Dropdown.Separator className="my-1 h-px bg-line" />
          <Dropdown.Item
            onSelect={() => void logout()}
            className="flex cursor-pointer items-center gap-2 rounded-lg px-2.5 py-2 text-sm font-semibold text-danger outline-none data-[highlighted]:bg-danger-bg"
          >
            <LogOut className="size-4" aria-hidden />
            {t.signOut}
          </Dropdown.Item>
        </Dropdown.Content>
      </Dropdown.Portal>
    </Dropdown.Root>
  )
}

function useOnline() {
  const [online, setOnline] = useState(() => navigator.onLine)
  useEffect(() => {
    const update = () => setOnline(navigator.onLine)
    window.addEventListener('online', update)
    window.addEventListener('offline', update)
    return () => {
      window.removeEventListener('online', update)
      window.removeEventListener('offline', update)
    }
  }, [])
  return online
}
