import clsx from 'clsx'
import {
  ChevronRight,
  ClipboardCheck,
  Gauge,
  RefreshCw,
  Send,
  Sparkles,
  ThumbsUp,
  UserCheck,
  UserRoundCheck,
  Wallet,
  type LucideIcon,
} from 'lucide-react'
import { Link } from 'react-router'

import { useMe } from '@/auth/AuthProvider'
import { Avatar, Card, ErrorState, IconButton, PageSpinner, Pill, SectionHeader } from '@/components/ui'
import { t } from '@/i18n'
import { slaLabel, staffRoleLabel } from '@/lib/labels'
import { useDashboard } from '@/lib/queries'
import type { TeamDashboard } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

const tiles: { label: string; key: keyof TeamDashboard & string; icon: LucideIcon }[] = [
  { label: t.newLeads, key: 'new_leads', icon: Sparkles },
  { label: t.underAssessment, key: 'under_assessment', icon: Gauge },
  { label: t.verificationPending, key: 'verification_pending', icon: ClipboardCheck },
  { label: t.submittedToLenders, key: 'submitted', icon: Send },
  { label: t.approved, key: 'approved', icon: ThumbsUp },
  { label: t.disbursed, key: 'disbursed', icon: Wallet },
]

const slaRows = [
  { state: 'breached', key: 'sla_breached', dot: 'bg-danger' },
  { state: 'due_today', key: 'due_today', dot: 'bg-warning' },
  { state: 'on_track', key: 'on_track', dot: 'bg-success' },
] as const

/** Team dashboard: pipeline tiles and priority cases, each opening the filtered Lead Inbox. */
export function DashboardPage() {
  usePageTitle(t.dashboard)
  const me = useMe()
  const query = useDashboard()
  const name = me.full_name || me.phone || me.email || ''

  return (
    <div className="mx-auto max-w-7xl px-4 py-5 sm:px-6 lg:px-8">
      <div className="flex items-center gap-3">
        <Avatar name={name} />
        <div className="min-w-0 flex-1">
          <h1 className="truncate text-[19px] font-extrabold">{t.welcomeName(name)}</h1>
          <Pill tone="gold" className="mt-1">
            {staffRoleLabel(me.staff_role)}
          </Pill>
        </div>
        <IconButton label={t.refresh} onClick={() => query.refetch()} disabled={query.isFetching}>
          <RefreshCw className={clsx('size-5', query.isFetching && 'animate-spin')} />
        </IconButton>
      </div>

      {query.isPending ? (
        <PageSpinner />
      ) : query.isError ? (
        <ErrorState error={query.error} onRetry={() => query.refetch()} />
      ) : (
        <div className="grid gap-x-6 xl:grid-cols-5">
          <section className="xl:col-span-3" aria-labelledby="ops-heading">
            <SectionHeader id="ops-heading" title={t.operationsDashboard} />
            <ul className="grid grid-cols-2 gap-3 sm:grid-cols-3">
              {tiles.map(({ label, key, icon: Icon }) => (
                <li key={key}>
                  <Link
                    to={`/leads?bucket=${key}`}
                    className="group flex h-full flex-col rounded-2xl border border-line bg-white p-4 transition hover:border-navy/30 hover:shadow-sm"
                  >
                    <span className="flex items-start gap-2">
                      <span className="flex-1 text-[12.5px] text-muted">{label}</span>
                      <Icon className="size-[18px] text-gold" aria-hidden />
                    </span>
                    <span className="mt-3 text-[26px] font-extrabold text-navy-dark tabular-nums">{query.data[key]}</span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>

          <section className="xl:col-span-2" aria-labelledby="priority-heading">
            <SectionHeader id="priority-heading" title={t.priorityCases} />
            <Card>
              <ul className="divide-y divide-line">
                {slaRows.map(({ state, key, dot }) => (
                  <li key={state}>
                    <Row to={`/leads?sla=${state}`} label={slaLabel(state)} value={query.data[key]} leading={<span className={clsx('size-3.5 rounded-full', dot)} aria-hidden />} />
                  </li>
                ))}
              </ul>
            </Card>
            <Card className="mt-3">
              <ul className="divide-y divide-line">
                <li>
                  <Row to="/leads?mine=1" label={t.assignedToMe} value={query.data.assigned_to_me} leading={<UserRoundCheck className="size-5 text-navy" aria-hidden />} />
                </li>
                <li>
                  <Row to="/agents?status=pending" label={t.agentsAwaitingApproval} value={query.data.pending_agents} leading={<UserCheck className="size-5 text-navy" aria-hidden />} />
                </li>
              </ul>
            </Card>
          </section>
        </div>
      )}
    </div>
  )
}

function Row({ to, label, value, leading }: { to: string; label: string; value: number; leading: React.ReactNode }) {
  return (
    <Link to={to} className="flex items-center gap-4 px-4 py-3.5 transition-colors first:rounded-t-2xl last:rounded-b-2xl hover:bg-page">
      <span className="flex w-5 justify-center">{leading}</span>
      <span className="flex-1 font-medium">{label}</span>
      <span className="text-base font-extrabold tabular-nums">{value}</span>
      <ChevronRight className="size-4 text-muted" aria-hidden />
    </Link>
  )
}
