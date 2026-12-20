import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import clsx from 'clsx'
import { BadgeCheck, ChevronRight, RefreshCw } from 'lucide-react'
import { Link, useSearchParams } from 'react-router'
import { toast } from 'sonner'

import { Avatar, Button, EmptyState, ErrorState, IconButton, PageSpinner, Pill } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { formatPhone } from '@/lib/format'
import { keys } from '@/lib/queries'
import type { SessionUser } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

import { agentStatusLabel, agentTone } from './agentLabels'

const FILTERS = [null, 'pending', 'active', 'suspended'] as const

/** Connectors (agents): approve new sign-ups after checking their empanelment details. */
export default function AgentsPage() {
  usePageTitle(t.agents)
  const [params, setParams] = useSearchParams()
  const status = params.get('status')
  const queryClient = useQueryClient()
  const query = useQuery({
    queryKey: [...keys.agents, status],
    queryFn: ({ signal }) => api.get<SessionUser[]>('/api/team/agents', { status }, signal),
    placeholderData: (prev) => prev,
  })
  const setStatus = useMutation({
    mutationFn: ({ id, status }: { id: string; status: 'active' | 'suspended' }) => api.post<SessionUser>(`/api/team/agents/${id}/status`, { status }),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: keys.agents })
      void queryClient.invalidateQueries({ queryKey: keys.dashboard })
    },
    onError: (e) => toast.error(e.message),
  })

  return (
    <div className="mx-auto max-w-7xl px-4 py-5 sm:px-6 lg:px-8">
      <div className="flex items-center gap-2">
        <h1 className="flex-1 text-[22px] font-extrabold">{t.agents}</h1>
        <IconButton label={t.refresh} onClick={() => query.refetch()} disabled={query.isFetching}>
          <RefreshCw className={clsx('size-5', query.isFetching && 'animate-spin')} />
        </IconButton>
      </div>
      <div role="tablist" className="flex gap-2 overflow-x-auto py-3">
        {FILTERS.map((f) => (
          <button
            key={f ?? 'all'}
            role="tab"
            aria-selected={status === f}
            onClick={() => setParams(f ? { status: f } : {}, { replace: true })}
            className={clsx(
              'shrink-0 rounded-full border px-3.5 py-1.5 text-sm font-semibold transition-colors',
              status === f ? 'border-navy bg-navy text-white' : 'border-line bg-white text-navy hover:bg-page',
            )}
          >
            {f === null ? t.all : agentStatusLabel(f)}
          </button>
        ))}
      </div>
      {query.isPending ? (
        <PageSpinner />
      ) : query.isError ? (
        <ErrorState error={query.error} onRetry={() => query.refetch()} />
      ) : query.data.length === 0 ? (
        <EmptyState icon={<BadgeCheck />} message={t.noAgentsYet} />
      ) : (
        <ul className="grid gap-3 md:grid-cols-2 2xl:grid-cols-3">
          {query.data.map((a) => {
            const name = a.full_name || a.phone || a.email || ''
            const busy = setStatus.isPending && setStatus.variables?.id === a.id
            return (
              <li key={a.id} className="flex items-center gap-3 rounded-2xl border border-line bg-white p-3.5">
                <Link to={`/agents/${a.id}`} state={{ name }} className="flex min-w-0 flex-1 items-center gap-3 rounded-xl">
                  <Avatar name={name} size={40} />
                  <span className="min-w-0 flex-1">
                    <span className="block truncate font-bold">{name}</span>
                    <span className="block text-sm text-muted">{formatPhone(a.phone)}</span>
                    <Pill tone={agentTone(a.status)} className="mt-1.5">
                      {agentStatusLabel(a.status)}
                    </Pill>
                  </span>
                  <ChevronRight className="size-4 shrink-0 text-muted" aria-hidden />
                </Link>
                {a.status === 'active' ? (
                  <Button variant="outline" size="sm" busy={busy} onClick={() => setStatus.mutate({ id: a.id, status: 'suspended' })}>
                    {t.suspend}
                  </Button>
                ) : (
                  <Button variant="primary" size="sm" busy={busy} onClick={() => setStatus.mutate({ id: a.id, status: 'active' })}>
                    {a.status === 'pending' ? t.approve : t.reactivate}
                  </Button>
                )}
              </li>
            )
          })}
        </ul>
      )}
    </div>
  )
}
