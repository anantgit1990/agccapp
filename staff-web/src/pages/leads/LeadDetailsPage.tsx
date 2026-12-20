import * as Tabs from '@radix-ui/react-tabs'
import { ChartNoAxesGantt, Gauge, Landmark, Send, UserRoundCheck } from 'lucide-react'
import { useState } from 'react'
import { Link, useOutletContext, useParams } from 'react-router'

import { useMe } from '@/auth/AuthProvider'
import { Button, Card, InfoRow, ScoreGauge, SectionHeader } from '@/components/ui'
import { t } from '@/i18n'
import { formatDate, formatDateTime, formatPhone, inr } from '@/lib/format'
import {
  applicantTypeLabel,
  businessTypeLabel,
  cibilBandLabel,
  industryLabel,
  leadStatusLabel,
  purposeLabel,
  readinessParamLabel,
  riskFlagLabel,
} from '@/lib/labels'
import { api } from '@/lib/api'
import { useCaseAction } from '@/lib/queries'
import type { CaseDetail, LeadStatus } from '@/lib/types'

import { CaseHeader, CaseLoader, DocumentReviewList, EventTimeline, PageHeader } from './shared'

interface OutletCtx {
  embedded?: boolean
  backTo?: string
}

/** One lead with Overview, Documents, Credit and Activity tabs (team screen 16). */
export default function LeadDetailsPage() {
  const { caseId = '' } = useParams()
  const ctx = useOutletContext<OutletCtx | undefined>()
  return (
    <CaseLoader caseId={caseId} title={t.leadDetails}>
      {(c) => <LeadDetails key={c.id} c={c} embedded={!!ctx?.embedded} backTo={ctx?.backTo ?? '/leads'} />}
    </CaseLoader>
  )
}

function LeadDetails({ c, embedded, backTo }: { c: CaseDetail; embedded: boolean; backTo: string }) {
  const [tab, setTab] = useState('overview')
  const primary =
    c.stage === 'assessment' && c.permissions.assessment
      ? { label: t.startAssessment, to: `/leads/${c.id}/assessment` }
      : c.stage === 'verification' && c.permissions.verification
        ? { label: t.openVerification, to: `/leads/${c.id}/verification` }
        : { label: t.caseOperations, to: `/leads/${c.id}/operations` }

  return (
    <div className="flex min-h-full flex-col">
      <div className="mx-auto w-full max-w-3xl flex-1 px-4 sm:px-6">
        <PageHeader
          title={c.customer_name || formatPhone(c.customer_phone)}
          backTo={embedded ? undefined : backTo}
          actions={
            <Link
              to={`/leads/${c.id}/operations`}
              className="flex size-10 items-center justify-center rounded-full text-navy hover:bg-navy/5"
              aria-label={t.caseOperations}
              title={t.caseOperations}
            >
              <ChartNoAxesGantt className="size-5" />
            </Link>
          }
        />
        <Tabs.Root value={tab} onValueChange={setTab}>
          <Tabs.List aria-label={t.leadDetails} className="flex gap-1 overflow-x-auto border-b border-line">
            {[
              ['overview', t.overview],
              ['documents', t.documents],
              ['credit', t.credit],
              ['activity', t.activityTab],
            ].map(([value, label]) => (
              <Tabs.Trigger
                key={value}
                value={value!}
                className="shrink-0 border-b-2 border-transparent px-4 py-2.5 text-sm font-bold text-muted transition-colors hover:text-navy data-[state=active]:border-gold data-[state=active]:text-navy"
              >
                {label}
              </Tabs.Trigger>
            ))}
          </Tabs.List>
          <div className="py-4 select-text">
            <CaseHeader c={c} />
            <div className="mt-4">
              <Tabs.Content value="overview">
                <OverviewTab c={c} />
              </Tabs.Content>
              <Tabs.Content value="documents">
                <DocumentsTab c={c} />
              </Tabs.Content>
              <Tabs.Content value="credit">
                <CreditTab c={c} />
              </Tabs.Content>
              <Tabs.Content value="activity">
                <ActivityTab c={c} />
              </Tabs.Content>
            </div>
          </div>
        </Tabs.Root>
      </div>
      {/* Docked at the bottom so it stays reachable however long the tab is. */}
      <div className="sticky bottom-16 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:px-6">
        <div className="mx-auto max-w-3xl">
          <Link
            to={primary.to}
            className="flex h-12 w-full items-center justify-center rounded-xl bg-navy font-semibold text-white transition-colors hover:bg-navy-light"
          >
            {primary.label}
          </Link>
        </div>
      </div>
    </div>
  )
}

function OverviewTab({ c }: { c: CaseDetail }) {
  const me = useMe()
  const action = useCaseAction(c.id)
  const p = c.profile
  const isBusiness = p.applicant_type === 'business' || p.applicant_type === 'company'
  const vintage = p.year_established == null ? null : new Date().getFullYear() - p.year_established
  return (
    <>
      <Card className="px-4 py-3">
        <h2 className="mb-1.5 text-[15px] font-extrabold">{t.customerSummary}</h2>
        <dl>
          <InfoRow label={t.applicantTypeLabel} value={applicantTypeLabel(p.applicant_type)} />
          {isBusiness && (
            <>
              <InfoRow label={t.businessName} value={p.business_name ?? '—'} />
              <InfoRow label={t.businessTypeLabel} value={businessTypeLabel(p.business_type)} />
              <InfoRow label={t.industry} value={p.industry == null ? '—' : industryLabel(p.industry)} />
              <InfoRow label={t.vintage} value={vintage == null ? '—' : t.years(vintage)} />
              <InfoRow label={t.annualTurnover} value={p.annual_turnover == null ? '—' : inr(p.annual_turnover)} />
            </>
          )}
          {c.purpose && <InfoRow label={t.purposeOfFunding} value={purposeLabel(c.purpose)} />}
          <InfoRow
            label={t.mobileNumberLabel}
            value={c.customer_phone ? <a href={`tel:${c.customer_phone}`} className="underline-offset-2 hover:underline">{formatPhone(c.customer_phone)}</a> : '—'}
          />
          <InfoRow label={t.emailLabel} value={p.email ? <a href={`mailto:${p.email}`} className="underline-offset-2 hover:underline">{p.email}</a> : '—'} />
          <InfoRow label={t.source} value={c.agent_name ? t.viaAgent(c.agent_name) : t.direct} />
          <InfoRow label={t.assignedTo} value={c.assigned_name ?? t.unassigned} />
          {c.notes && <InfoRow label={t.customerNotes} value={<span className="whitespace-pre-line">{c.notes}</span>} />}
        </dl>
      </Card>
      {c.assigned_to !== me.id && (
        <Button
          variant="outline"
          className="mt-3"
          block
          icon={<UserRoundCheck className="size-5" />}
          busy={action.isPending}
          onClick={() => action.mutate({ run: () => api.post(`/api/team/cases/${c.id}/assign`, { user_id: me.id }) })}
        >
          {t.assignToMe}
        </Button>
      )}
      {c.permissions.lead && (
        <>
          <SectionHeader title={t.leadStatusTitle} />
          <div role="radiogroup" aria-label={t.leadStatusTitle} className="flex flex-wrap gap-2">
            {(['new', 'contacted', 'qualified', 'not_qualified'] as LeadStatus[]).map((s) => {
              const selected = c.lead_status === s
              return (
                <button
                  key={s}
                  role="radio"
                  aria-checked={selected}
                  disabled={action.isPending || selected}
                  onClick={() => action.mutate({ run: () => api.post(`/api/team/cases/${c.id}/lead-status`, { lead_status: s }) })}
                  className={
                    selected
                      ? 'rounded-full border border-navy bg-navy px-4 py-2 text-sm font-semibold text-white'
                      : 'rounded-full border border-line bg-white px-4 py-2 text-sm font-semibold text-navy hover:bg-page disabled:opacity-60'
                  }
                >
                  {leadStatusLabel(s)}
                </button>
              )
            })}
          </div>
        </>
      )}
    </>
  )
}

function DocumentsTab({ c }: { c: CaseDetail }) {
  const action = useCaseAction(c.id)
  return (
    <DocumentReviewList
      items={c.documents}
      canReview={!!c.permissions.verification}
      busy={action.isPending}
      onReview={(doc, status, note) =>
        action.mutateAsync({ run: () => api.post(`/api/team/documents/${doc.id}/review`, { status, note }) }).catch(() => undefined)
      }
    />
  )
}

function CreditTab({ c }: { c: CaseDetail }) {
  const r = c.readiness
  return (
    <div className="flex flex-col gap-3">
      <Card className="flex flex-wrap items-center gap-4 p-4">
        <ScoreGauge score={r.score} size={130} />
        <div className="min-w-40 flex-1">
          <h2 className="font-extrabold">{t.creditReadiness}</h2>
          <ul className="mt-1 text-[13px]">
            {Object.entries(r.parameters).map(([k, v]) => (
              <li key={k}>
                {readinessParamLabel(k)}: <span className="font-semibold tabular-nums">{v}</span>
              </li>
            ))}
          </ul>
        </div>
      </Card>
      <Card className="px-4 pt-3 pb-2">
        <h2 className="font-extrabold">{t.customerChecks}</h2>
        <dl>
          <InfoRow
            label={t.cibilScore}
            value={c.credit_score == null ? t.cibilNotFetched : c.credit_score.score == null ? cibilBandLabel('no_history') : `${c.credit_score.score} · ${formatDate(c.credit_score.fetched_at)}`}
          />
          <InfoRow
            label={t.abbShort}
            value={
              c.bank_check == null
                ? t.cibilNotFetched
                : c.bank_check.abb == null
                  ? t.abbUnderReview
                  : `${inr(c.bank_check.abb)} · ${c.bank_check.source === 'account_aggregator' ? t.abbVerifiedAa : t.abbFromStatement}`
            }
          />
        </dl>
        {c.permissions.checks && (
          <div className="mt-1 flex flex-wrap gap-1">
            <Link to={`/leads/${c.id}/checks/cibil`} className="inline-flex h-9 items-center gap-2 rounded-xl px-3 text-sm font-semibold text-navy hover:bg-navy/5">
              <Gauge className="size-4" aria-hidden />
              {t.cibilScore}
            </Link>
            <Link to={`/leads/${c.id}/checks/bank-balance`} className="inline-flex h-9 items-center gap-2 rounded-xl px-3 text-sm font-semibold text-navy hover:bg-navy/5">
              <Landmark className="size-4" aria-hidden />
              {t.abbShort}
            </Link>
          </div>
        )}
      </Card>
      <Card className="px-4 py-3">
        <h2 className="font-extrabold">{t.keyMetrics}</h2>
        <dl>
          <InfoRow label={t.monthlyRevenue} value={c.monthly_revenue == null ? '—' : inr(c.monthly_revenue)} />
          <InfoRow label={t.avgBankBalance} value={c.avg_bank_balance == null ? '—' : inr(c.avg_bank_balance)} />
          <InfoRow label={t.existingEmis} value={c.existing_emis == null ? '—' : inr(c.existing_emis)} />
          {c.risk_flags.length > 0 && <InfoRow label={t.riskIndicators} value={c.risk_flags.map(riskFlagLabel).join(', ')} />}
          {c.credit_remarks && <InfoRow label={t.remarks} value={<span className="whitespace-pre-line">{c.credit_remarks}</span>} />}
          {c.assessed_at && <InfoRow label={t.assessedOn} value={formatDateTime(c.assessed_at)} />}
        </dl>
      </Card>
    </div>
  )
}

function ActivityTab({ c }: { c: CaseDetail }) {
  const action = useCaseAction(c.id)
  const [note, setNote] = useState('')
  const submit = () => {
    const text = note.trim()
    if (!text) return
    action.mutate({ run: () => api.post(`/api/team/cases/${c.id}/notes`, { note: text }) }, { onSuccess: () => setNote('') })
  }
  return (
    <>
      <form
        className="relative"
        onSubmit={(e) => {
          e.preventDefault()
          submit()
        }}
      >
        <label htmlFor="case-note" className="sr-only">
          {t.addNote}
        </label>
        <textarea
          id="case-note"
          rows={2}
          maxLength={2000}
          value={note}
          onChange={(e) => setNote(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) submit()
          }}
          placeholder={t.addNoteHint}
          className="w-full resize-y rounded-xl border border-line bg-white py-2.5 pr-12 pl-3.5 text-[15px] focus:border-navy focus:ring-1 focus:ring-navy focus:outline-none"
        />
        <button
          type="submit"
          disabled={action.isPending || !note.trim()}
          className="absolute top-1.5 right-1.5 flex size-10 items-center justify-center rounded-full text-navy hover:bg-navy/5 disabled:text-muted"
          aria-label={t.addNote}
          title={t.addNote}
        >
          <Send className="size-5" />
        </button>
      </form>
      <div className="mt-3">
        <EventTimeline events={c.events} />
      </div>
    </>
  )
}
