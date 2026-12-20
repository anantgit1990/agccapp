import { useQuery } from '@tanstack/react-query'
import { CameraOff, UserRound } from 'lucide-react'
import { useEffect, useMemo, type ReactNode } from 'react'
import { useLocation, useParams } from 'react-router'

import { Card, ErrorState, PageSpinner, Pill } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { formatDateTime, formatDob, formatPhone } from '@/lib/format'
import { keys } from '@/lib/queries'
import type { AgentProfile } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

import { PageHeader } from '../leads/shared'
import { agentStatusLabel, agentTone, entityTypeLabel, natureOfBusinessLabel, sourcingProductLabel } from './agentLabels'

/** An agent's empanelment details, for staff to check before approving. Text is selectable. */
export default function AgentProfilePage() {
  const { agentId = '' } = useParams()
  const name = (useLocation().state as { name?: string } | null)?.name
  const query = useQuery({
    queryKey: keys.agentProfile(agentId),
    queryFn: ({ signal }) => api.get<AgentProfile>(`/api/team/agents/${agentId}/profile`, undefined, signal),
  })
  usePageTitle(query.data?.aadhaar_name ?? name ?? t.agents)

  return (
    <div className="mx-auto max-w-4xl px-4 pb-8 sm:px-6">
      <PageHeader title={query.data?.aadhaar_name ?? name ?? t.agents} backTo="/agents" />
      {query.isPending ? (
        <PageSpinner />
      ) : query.isError ? (
        <ErrorState error={query.error} onRetry={() => query.refetch()} />
      ) : (
        <Profile p={query.data} agentId={agentId} />
      )}
    </div>
  )
}

function Profile({ p, agentId }: { p: AgentProfile; agentId: string }) {
  const comm = p.comm_address
  return (
    <div className="select-text">
      <div className="flex items-start gap-4">
        <Selfie agentId={agentId} hasSelfie={p.has_selfie} />
        <div className="min-w-0">
          <p className="text-xl font-bold">{p.aadhaar_name}</p>
          <p className="mt-1 font-semibold">{p.connector_code}</p>
          <p className="text-muted">{formatPhone(p.phone)}</p>
          <Pill tone={agentTone(p.status)} className="mt-2">
            {agentStatusLabel(p.status)}
          </Pill>
        </div>
      </div>
      <div className="mt-2 grid gap-x-4 md:grid-cols-2">
        <Section title={t.sectionAadhaar}>
          <Row label="Aadhaar" value={`XXXX XXXX ${p.aadhaar_last4}`} />
          <Row label={t.dobLabel} value={formatDob(p.date_of_birth)} />
          <Row label={t.addressLabel} value={p.aadhaar_address} />
          <Row
            label="Communication address"
            value={comm == null ? 'Same as Aadhaar' : [comm.line1, comm.line2, comm.city, comm.state, comm.pincode].filter(Boolean).join(', ')}
          />
        </Section>
        <Section title={t.sectionProfessional}>
          <Row label={t.emailLabel} value={p.email} />
          <Row label={t.natureOfBusiness} value={natureOfBusinessLabel(p.nature_of_business)} />
        </Section>
        <Section title={t.sectionPan}>
          <Row label={t.panNumber} value={p.pan} />
          <Row label={t.panName} value={p.pan_name} />
        </Section>
        <Section title={t.sectionEntity}>
          <Row label={t.entityType} value={entityTypeLabel(p.entity_type)} />
          {p.entity_name && <Row label={t.entityName} value={p.entity_name} />}
          <Row label="GST" value={p.gst_registered ? (p.gstin ?? '—') : t.no} />
        </Section>
        <Section title={t.sectionBank}>
          <Row label={t.accountNumber} value={p.bank_account_masked} />
          <Row label={t.bankName} value={p.bank_name} />
          <Row label={t.ifscLabel} value={p.ifsc} />
        </Section>
        <Section title={t.sectionSourcing}>
          <Row label={t.primaryProduct} value={sourcingProductLabel(p.primary_product)} />
          <Row label="Referral code" value={p.referral_code ?? '—'} />
          <Row label="Submitted" value={formatDateTime(p.submitted_at)} />
        </Section>
      </div>
    </div>
  )
}

function Selfie({ agentId, hasSelfie }: { agentId: string; hasSelfie: boolean }) {
  const query = useQuery({
    queryKey: ['agent-selfie', agentId],
    queryFn: ({ signal }) => api.blob(`/api/team/agents/${agentId}/selfie`, signal),
    enabled: hasSelfie,
    gcTime: 0,
  })
  const url = useMemo(() => (query.data ? URL.createObjectURL(query.data) : null), [query.data])
  useEffect(() => () => {
    if (url) URL.revokeObjectURL(url)
  }, [url])
  return (
    <div className="flex h-[140px] w-[120px] shrink-0 items-center justify-center overflow-hidden rounded-[14px] bg-[#edebf2]">
      {url ? (
        <img src={url} alt="Selfie" className="size-full object-cover" />
      ) : !hasSelfie || query.isError ? (
        <CameraOff className="size-10 text-black/40" aria-hidden />
      ) : (
        <UserRound className="size-10 text-black/40" aria-hidden />
      )}
    </div>
  )
}

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <Card as="section" className="mt-4 p-4">
      <h2 className="mb-2 text-[15px] font-bold">{title}</h2>
      <dl>{children}</dl>
    </Card>
  )
}

function Row({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex gap-3 py-1 text-sm">
      <dt className="w-[150px] shrink-0 text-black/55">{label}</dt>
      <dd className="min-w-0 flex-1 font-medium break-words">{value}</dd>
    </div>
  )
}
