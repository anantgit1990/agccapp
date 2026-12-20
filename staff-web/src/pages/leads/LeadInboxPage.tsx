import clsx from 'clsx'
import { Clock, Filter, Inbox, MousePointerClick, RefreshCw, Search, X } from 'lucide-react'
import { useEffect, useState } from 'react'
import { Link, Outlet, useLocation, useMatch, useSearchParams } from 'react-router'

import { Avatar, EmptyState, ErrorState, IconButton, PageSpinner, Pill } from '@/components/ui'
import { t } from '@/i18n'
import { formatPhone, inrCompact } from '@/lib/format'
import { leadStatusLabel, leadTone, requirementLabel, slaLabel, slaTone, stageLabel, stageTone, timeAgo } from '@/lib/labels'
import { useCases, type InboxFilters } from '@/lib/queries'
import type { CaseSummary } from '@/lib/types'
import { useMediaQuery } from '@/lib/useMediaQuery'
import { usePageTitle } from '@/lib/usePageTitle'

const STATUS_TABS = [null, 'new', 'contacted', 'qualified'] as const

const BUCKET_LABELS: Record<string, string> = {
  new_leads: t.newLeads,
  under_assessment: t.underAssessment,
  verification_pending: t.verificationPending,
  submitted: t.submittedToLenders,
  approved: t.approved,
  disbursed: t.disbursed,
}

/**
 * Lead inbox (team screen 15): status tabs, search and the dashboard's filters, all kept in
 * the URL. On wide screens the selected lead opens beside the list.
 */
export default function LeadInboxPage() {
  usePageTitle(t.leadInbox)
  const [params, setParams] = useSearchParams()
  const location = useLocation()
  const detail = useMatch('/leads/:caseId')
  const twoPane = useMediaQuery('(min-width: 1100px)')

  const status = params.get('status')
  const bucket = params.get('bucket')
  const sla = params.get('sla')
  const mine = params.get('mine') === '1'
  const q = params.get('q') ?? ''

  const [search, setSearch] = useState(q)
  // Debounce typing into the URL (and so into the query).
  useEffect(() => {
    const id = setTimeout(() => {
      if (search.trim() !== q) update({ q: search.trim() || null })
    }, 350)
    return () => clearTimeout(id)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [search])

  function update(changes: Record<string, string | null>) {
    setParams(
      (prev) => {
        const next = new URLSearchParams(prev)
        for (const [k, v] of Object.entries(changes)) {
          if (v === null) next.delete(k)
          else next.set(k, v)
        }
        return next
      },
      { replace: true },
    )
  }

  const filters: InboxFilters = {
    lead_status: status ?? undefined,
    bucket: bucket ?? undefined,
    sla: sla ?? undefined,
    mine: mine || undefined,
    search: q || undefined,
  }
  const query = useCases(filters)

  const filterLabel = bucket ? BUCKET_LABELS[bucket] : sla ? slaLabel(sla) : mine ? t.assignedToMe : null
  const selectedId = detail?.params.caseId
  const search_ = location.search

  // Narrow screens: a lead takes the whole page.
  if (!twoPane && selectedId) return <Outlet context={{ backTo: `/leads${search_}` }} />

  const list = (
    <div className="flex h-full min-h-0 flex-col">
      <div className="flex items-center gap-2 px-4 pt-5 pb-3 sm:px-6">
        <h1 className="flex-1 text-[22px] font-extrabold">{t.leadInbox}</h1>
        <IconButton label={t.refresh} onClick={() => query.refetch()} disabled={query.isFetching}>
          <RefreshCw className={clsx('size-5', query.isFetching && 'animate-spin')} />
        </IconButton>
      </div>
      <div className="px-4 sm:px-6">
        <label className="relative block">
          <span className="sr-only">{t.searchLeads}</span>
          <Search className="pointer-events-none absolute top-1/2 left-3 size-5 -translate-y-1/2 text-muted" aria-hidden />
          <input
            type="search"
            value={search}
            maxLength={80}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={t.searchLeads}
            className="h-11 w-full rounded-xl border border-line bg-white pr-3 pl-10 text-[15px] focus:border-navy focus:ring-1 focus:ring-navy focus:outline-none"
          />
        </label>
      </div>
      <div role="tablist" aria-label={t.leadStatusTitle} className="flex gap-2 overflow-x-auto px-4 py-3 sm:px-6">
        {STATUS_TABS.map((s) => {
          const selected = status === s
          return (
            <button
              key={s ?? 'all'}
              role="tab"
              aria-selected={selected}
              onClick={() => update({ status: s })}
              className={clsx(
                'shrink-0 rounded-full border px-3.5 py-1.5 text-sm font-semibold transition-colors',
                selected ? 'border-navy bg-navy text-white' : 'border-line bg-white text-navy hover:bg-page',
              )}
            >
              {s === null ? t.all : leadStatusLabel(s)}
            </button>
          )
        })}
      </div>
      {filterLabel && (
        <div className="px-4 pb-2 sm:px-6">
          <span className="inline-flex items-center gap-1.5 rounded-full border border-line bg-white py-1 pr-1 pl-3 text-sm font-semibold">
            <Filter className="size-4 text-muted" aria-hidden />
            {filterLabel}
            <button
              onClick={() => update({ bucket: null, sla: null, mine: null })}
              className="rounded-full p-1 hover:bg-page"
              aria-label={`${t.clearFilter}: ${filterLabel}`}
            >
              <X className="size-4" />
            </button>
          </span>
        </div>
      )}
      <div className="min-h-0 flex-1 overflow-y-auto px-4 pb-6 sm:px-6" aria-busy={query.isFetching}>
        {query.isPending ? (
          <PageSpinner />
        ) : query.isError ? (
          <ErrorState error={query.error} onRetry={() => query.refetch()} />
        ) : query.data.length === 0 ? (
          <EmptyState icon={<Inbox />} message={t.noLeads} />
        ) : (
          <>
            <p className="sr-only" role="status">
              {t.leadsCount(query.data.length)}
            </p>
            <ul className="flex flex-col gap-2.5">
              {query.data.map((c) => (
                <li key={c.id}>
                  <LeadTile lead={c} to={`/leads/${c.id}${search_}`} selected={twoPane && c.id === selectedId} />
                </li>
              ))}
            </ul>
          </>
        )}
      </div>
    </div>
  )

  if (!twoPane) return <div className="mx-auto max-w-3xl">{list}</div>

  // Wide screens: the list and the selected lead side by side, each scrolling on its own.
  return (
    <div className="flex h-dvh">
      <div className={clsx('shrink-0 border-r border-line', 'w-[420px] 2xl:w-[480px]')}>{list}</div>
      <div className="min-w-0 flex-1 overflow-y-auto">
        {selectedId ? (
          <Outlet context={{ embedded: true }} />
        ) : (
          <div className="flex h-full items-center justify-center">
            <EmptyState icon={<MousePointerClick />} message={t.selectLeadToView} />
          </div>
        )}
      </div>
    </div>
  )
}

export function LeadTile({ lead: c, to, selected }: { lead: CaseSummary; to: string; selected?: boolean }) {
  const source = c.agent_name ? t.viaAgent(c.agent_name) : t.direct
  const name = c.customer_name || formatPhone(c.customer_phone)
  return (
    <Link
      to={to}
      aria-current={selected ? 'true' : undefined}
      className={clsx(
        'flex gap-3 rounded-2xl border p-3.5 transition',
        selected ? 'border-gold bg-gold-light' : 'border-line bg-white hover:border-navy/30 hover:shadow-sm',
      )}
    >
      <Avatar name={c.customer_name} size={40} />
      <div className="min-w-0 flex-1">
        <p className="truncate text-[15px] font-extrabold">{name}</p>
        <p className="font-semibold">{[c.amount != null ? inrCompact(c.amount) : null, requirementLabel(c.requirement)].filter(Boolean).join(' · ')}</p>
        <p className="text-[12.5px] text-muted">{[c.city, source, timeAgo(c.created_at)].filter(Boolean).join(' · ')}</p>
        <div className="mt-2 flex flex-wrap gap-1.5">
          <Pill tone={stageTone(c.stage)}>{stageLabel(c.stage)}</Pill>
          {(c.sla_state === 'breached' || c.sla_state === 'due_today') && (
            <Pill tone={slaTone(c.sla_state)} icon={<Clock className="size-3" aria-hidden />}>
              {slaLabel(c.sla_state)}
            </Pill>
          )}
        </div>
      </div>
      <div className="shrink-0">
        <Pill tone={leadTone(c.lead_status)}>{leadStatusLabel(c.lead_status)}</Pill>
      </div>
    </Link>
  )
}
