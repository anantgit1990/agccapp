import * as Tabs from '@radix-ui/react-tabs'
import clsx from 'clsx'
import { Landmark, TriangleAlert } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { useNavigate, useParams } from 'react-router'

import { AmountField } from '@/components/AmountField'
import { ViewDocumentButton } from '@/components/DocumentViewer'
import { Button, Card, InfoRow, Pill, SectionHeader, TextArea } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { formatDate, groupedAmount, inr, parseAmount } from '@/lib/format'
import { applicantTypeLabel, cibilBandLabel, docStatusLabel, docStatusTone, requirementLabel, riskFlagLabel } from '@/lib/labels'
import { useCaseAction } from '@/lib/queries'
import { RISK_FLAGS, type CaseDetail } from '@/lib/types'
import { useMediaQuery } from '@/lib/useMediaQuery'
import { useUnsavedChangesWarning } from '@/lib/useUnsavedChanges'

import { CaseLoader, PageHeader } from './shared'

export default function CreditAssessmentPage() {
  const { caseId = '' } = useParams()
  return (
    <CaseLoader caseId={caseId} title={t.creditAssessment}>
      {(c) => <CreditAssessment c={c} />}
    </CaseLoader>
  )
}

const amount = (v: number | null) => (v == null ? '' : groupedAmount(v))

/** Credit assessment: profile, banking and financials, then Save or Save & Next (to verification). */
function CreditAssessment({ c }: { c: CaseDetail }) {
  const navigate = useNavigate()
  const action = useCaseAction(c.id)
  const wide = useMediaQuery('(min-width: 1024px)')
  const [revenue, setRevenue] = useState(amount(c.monthly_revenue))
  const [balance, setBalance] = useState(amount(c.avg_bank_balance))
  const [emis, setEmis] = useState(amount(c.existing_emis))
  const [remarks, setRemarks] = useState(c.credit_remarks)
  const [flags, setFlags] = useState<Set<string>>(() => new Set(c.risk_flags))

  const dirty =
    revenue !== amount(c.monthly_revenue) ||
    balance !== amount(c.avg_bank_balance) ||
    emis !== amount(c.existing_emis) ||
    remarks !== c.credit_remarks ||
    flags.size !== c.risk_flags.length ||
    c.risk_flags.some((f) => !flags.has(f))
  const allowLeave = useUnsavedChangesWarning(dirty && !action.isPending)

  const rev = parseAmount(revenue)
  const emi = parseAmount(emis)
  const foir = rev != null && rev > 0 && emi != null ? (emi * 100) / rev : null
  const p = c.profile
  const isBusiness = p.applicant_type === 'business' || p.applicant_type === 'company'
  const bank = c.documents.find((d) => d.doc_type === 'bank_statement')
  const canEdit = !!c.permissions.assessment

  const save = (advance: boolean) =>
    action.mutate(
      {
        run: () =>
          api.put(`/api/team/cases/${c.id}/assessment`, {
            monthly_revenue: parseAmount(revenue),
            avg_bank_balance: parseAmount(balance),
            existing_emis: parseAmount(emis),
            risk_flags: [...flags],
            credit_remarks: remarks.trim(),
            advance,
          }),
        success: advance ? t.movedToVerification : t.saved,
      },
      {
        onSuccess: () => {
          if (!advance) return
          allowLeave()
          navigate(`/leads/${c.id}`)
        },
      },
    )

  const sections: { value: string; label: string; body: ReactNode }[] = [
    {
      value: 'profile',
      label: t.profile,
      body: (
        <Card className="px-4 py-3">
          <dl>
            <InfoRow label={t.fullName} value={c.customer_name} />
            <InfoRow label={t.applicantTypeLabel} value={applicantTypeLabel(p.applicant_type)} />
            {isBusiness && <InfoRow label={t.businessName} value={p.business_name ?? '—'} />}
            <InfoRow label={t.requirementLabel} value={requirementLabel(c.requirement)} />
            {c.amount != null && <InfoRow label={t.amountRequested} value={inr(c.amount)} />}
            <InfoRow label={t.creditReadiness} value={`${c.readiness.score}/100`} />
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
        </Card>
      ),
    },
    {
      value: 'banking',
      label: t.banking,
      body: (
        <div className="flex flex-col gap-4">
          {bank && (
            <Card className="flex flex-wrap items-center gap-3 px-4 py-3">
              <Landmark className="size-5 text-navy" aria-hidden />
              <span className="flex-1 font-bold">{t.docBankStatement}</span>
              <Pill tone={docStatusTone(bank.document?.status ?? 'pending')}>{docStatusLabel(bank.document?.status ?? 'pending')}</Pill>
              {bank.document && (
                <ViewDocumentButton path={`/api/team/documents/${bank.document.id}/file`} filename={bank.document.filename} mimeType={bank.document.mime_type} />
              )}
            </Card>
          )}
          <AmountField label={t.avgBankBalance} value={balance} onChange={setBalance} disabled={!canEdit} />
          <AmountField label={t.existingEmis} value={emis} onChange={setEmis} disabled={!canEdit} />
        </div>
      ),
    },
    {
      value: 'financials',
      label: t.financials,
      body: (
        <div className="flex flex-col gap-3">
          <AmountField label={t.monthlyRevenue} value={revenue} onChange={setRevenue} disabled={!canEdit} />
          <dl>
            {p.annual_turnover != null && <InfoRow label={t.annualTurnover} value={inr(p.annual_turnover)} />}
            {foir != null && <InfoRow label={t.emiToRevenue} value={`${foir.toFixed(1)}%`} />}
          </dl>
          <fieldset>
            <legend className="mt-2 mb-2 text-base font-bold">{t.riskIndicators}</legend>
            <ul className="flex flex-col gap-1">
              {RISK_FLAGS.map((f) => {
                const on = flags.has(f)
                return (
                  <li key={f}>
                    <label className="flex cursor-pointer items-center gap-3 rounded-xl px-2 py-2 hover:bg-white">
                      <input
                        type="checkbox"
                        className="size-5 accent-navy"
                        checked={on}
                        disabled={!canEdit}
                        onChange={(e) =>
                          setFlags((prev) => {
                            const next = new Set(prev)
                            if (e.target.checked) next.add(f)
                            else next.delete(f)
                            return next
                          })
                        }
                      />
                      <span className="flex-1">{riskFlagLabel(f)}</span>
                      <TriangleAlert className={clsx('size-5', on ? 'text-danger' : 'text-line')} aria-hidden />
                    </label>
                  </li>
                )
              })}
            </ul>
          </fieldset>
          <TextArea label={t.remarks} rows={3} maxLength={2000} value={remarks} disabled={!canEdit} onChange={(e) => setRemarks(e.target.value)} hint={`${remarks.length}/2000`} />
        </div>
      ),
    },
  ]

  return (
    <div className="flex min-h-full flex-col">
      <div className="mx-auto w-full max-w-6xl flex-1 px-4 pb-6 sm:px-6">
        <PageHeader title={t.creditAssessment} subtitle={`${c.customer_name} · ${c.case_number}`} backTo={`/leads/${c.id}`} />
        {wide ? (
          <div className="grid grid-cols-3 items-start gap-6">
            {sections.map((s) => (
              <section key={s.value} aria-labelledby={`sec-${s.value}`}>
                <SectionHeader id={`sec-${s.value}`} title={s.label} />
                {s.body}
              </section>
            ))}
          </div>
        ) : (
          <Tabs.Root defaultValue="profile">
            <Tabs.List className="flex border-b border-line">
              {sections.map((s) => (
                <Tabs.Trigger
                  key={s.value}
                  value={s.value}
                  className="flex-1 border-b-2 border-transparent px-3 py-2.5 text-sm font-bold text-muted data-[state=active]:border-gold data-[state=active]:text-navy"
                >
                  {s.label}
                </Tabs.Trigger>
              ))}
            </Tabs.List>
            {sections.map((s) => (
              <Tabs.Content key={s.value} value={s.value} forceMount className="pt-4 data-[state=inactive]:hidden">
                {s.body}
              </Tabs.Content>
            ))}
          </Tabs.Root>
        )}
      </div>
      {canEdit && (
        <div className="sticky bottom-16 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:px-6">
          <div className="mx-auto flex max-w-6xl gap-3 lg:justify-end">
            <Button variant="outline" size="lg" className="flex-1 lg:flex-none lg:px-8" disabled={action.isPending} onClick={() => save(false)}>
              {t.save}
            </Button>
            {c.stage === 'assessment' && (
              <Button size="lg" className="flex-1 lg:flex-none lg:px-8" busy={action.isPending} onClick={() => save(true)}>
                {t.saveAndNext}
              </Button>
            )}
          </div>
        </div>
      )}
    </div>
  )
}
