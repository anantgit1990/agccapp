import { ArrowLeftRight, BadgeCheck, FileUp, Landmark, LoaderCircle } from 'lucide-react'
import { useEffect, useRef, useState } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router'

import { Alert, Button, Card, ErrorState, InfoRow, PageSpinner, Pill, ProgressBar, SectionHeader } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { formatDate, inr } from '@/lib/format'
import type { AaConsent, BankCheck } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

import { PageHeader } from '../leads/shared'
import { checksPath, LeadCustomerBanner, useCustomerConsent, useInvalidateLead, useLeadChecks } from './leadChecks'

const MAX_BYTES = 10 * 1024 * 1024
const POLL_MS = 4000

/**
 * Average Bank Balance for a lead: through an Account Aggregator (the approval link is texted
 * to the customer) or an uploaded PDF statement (the customer consents with an OTP).
 */
export default function BankBalanceCheckPage() {
  usePageTitle(t.abbTitle)
  const { caseId = '' } = useParams()
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const inFlow = params.get('flow') === 'new'
  const query = useLeadChecks(caseId)
  const invalidate = useInvalidateLead(caseId)
  const consent = useCustomerConsent<BankCheck>(caseId, 'bank_statement')
  const fileInput = useRef<HTMLInputElement>(null)

  const [done, setDone] = useState<BankCheck | null>(null)
  const [changing, setChanging] = useState(false)
  const [aa, setAa] = useState<{ id: string; status: AaConsent['status']; url: string | null } | null>(null)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string>()

  const base = checksPath(caseId)
  const finish = () => navigate(`/leads/${caseId}`, { replace: inFlow })

  // While the customer approves on the AA screen and the bank data is fetched, keep asking.
  const aaId = aa?.id
  const aaWaiting = aa?.status === 'pending' || aa?.status === 'fetching'
  useEffect(() => {
    if (!aaId || !aaWaiting) return
    let cancelled = false
    const tick = async () => {
      try {
        const data = await api.post<AaConsent>(`${base}/aa-consents/${aaId}/refresh`)
        if (cancelled) return
        setAa((prev) => (prev ? { ...prev, status: data.status } : prev))
        if (data.status === 'completed' && data.check) {
          setDone(data.check)
          setChanging(false)
          invalidate()
        }
      } catch (e) {
        if (!cancelled) setError(e instanceof Error ? e.message : String(e))
      }
    }
    void tick()
    const id = setInterval(tick, POLL_MS)
    return () => {
      cancelled = true
      clearInterval(id)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [aaId, aaWaiting, base])

  if (query.isPending) return <PageSpinner />
  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />

  const data = query.data
  const last = done ?? data.bank_check
  const check = changing ? null : last

  const setChangingMode = (value: boolean) => {
    setAa(null)
    setError(undefined)
    setChanging(value)
  }

  const connectBank = async () => {
    setBusy(true)
    setError(undefined)
    try {
      const created = await api.post<AaConsent>(`${base}/aa-consents`)
      setAa({ id: created.id, status: created.status, url: created.url })
      if (created.url) window.open(created.url, '_blank', 'noopener,noreferrer')
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e))
    } finally {
      setBusy(false)
    }
  }

  const uploadStatement = async (file: File) => {
    if (file.size > MAX_BYTES) return setError(t.fileTooLarge)
    setBusy(true)
    setError(undefined)
    try {
      const result = await consent.start((consentRequestId, otp) => {
        const form = new FormData()
        form.set('file', file, file.name)
        form.set('consent_request_id', consentRequestId)
        form.set('otp', otp)
        return api.upload<BankCheck>(`${base}/statement`, form)
      })
      if (result) {
        setAa(null)
        setDone(result)
        setChanging(false)
        invalidate()
      }
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e))
    } finally {
      setBusy(false)
    }
  }

  const failed = aa?.status === 'rejected' || aa?.status === 'failed'

  return (
    <div className="mx-auto flex min-h-full max-w-2xl flex-col px-4 sm:px-6">
      <PageHeader title={t.abbTitle} backTo={`/leads/${caseId}`} />
      <div className="flex flex-1 flex-col gap-3.5 pb-4">
        <LeadCustomerBanner name={data.customer_name} maskedPhone={data.masked_phone} note={t.abbAssistedNote} />
        {check ? (
          <AbbResult check={check} onChange={() => setChangingMode(true)} />
        ) : (
          <>
            <Card className="p-4">
              <div className="flex items-center gap-3">
                <span className="flex size-10 items-center justify-center rounded-full bg-info-bg text-info">
                  <Landmark className="size-5" aria-hidden />
                </span>
                <h2 className="flex-1 text-base font-bold">{t.abbAaTitle}</h2>
                <Pill tone="gold">{t.abbRecommended}</Pill>
              </div>
              <p className="mt-2.5 text-muted">{t.abbAaBodyAssisted}</p>
              <div className="mt-3.5">
                {aaWaiting ? (
                  <div className="flex flex-col gap-3">
                    <p role="status" className="flex items-center gap-2.5">
                      <LoaderCircle className="size-[18px] shrink-0 animate-spin text-navy" aria-hidden />
                      {aa.status === 'fetching' ? t.abbFetching : t.abbLinkSent(data.masked_phone)}
                    </p>
                    {aa.status === 'pending' && aa.url && (
                      <Button variant="outline" onClick={() => window.open(aa.url!, '_blank', 'noopener,noreferrer')}>
                        {t.abbOpenConsentAgain}
                      </Button>
                    )}
                  </div>
                ) : (
                  <div className="flex flex-col gap-2.5">
                    {failed && <p className="text-danger">{aa.status === 'rejected' ? t.abbConsentRejected : t.abbFetchFailed}</p>}
                    <Button block size="lg" busy={busy} onClick={connectBank}>
                      {t.abbConnectBank}
                    </Button>
                  </div>
                )}
              </div>
            </Card>
            <button
              type="button"
              disabled={busy}
              onClick={() => fileInput.current?.click()}
              className="flex items-center gap-3 rounded-2xl border border-line bg-white px-4 py-3.5 text-left transition hover:border-navy/30 hover:shadow-sm disabled:opacity-60"
            >
              <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-gold-light text-navy">
                <FileUp className="size-5" aria-hidden />
              </span>
              <span className="flex-1">
                <span className="block font-bold">{t.abbUploadTitle}</span>
                <span className="block text-sm text-muted">{t.abbUploadBodyAssisted}</span>
              </span>
            </button>
            <input
              ref={fileInput}
              type="file"
              accept="application/pdf,.pdf"
              className="hidden"
              onChange={(e) => {
                const file = e.target.files?.[0]
                e.target.value = ''
                if (file) void uploadStatement(file)
              }}
            />
          </>
        )}
        {error && <Alert>{error}</Alert>}
      </div>
      <div className="sticky bottom-16 -mx-4 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:-mx-6 sm:px-6">
        {check ? (
          <Button size="lg" block onClick={finish}>
            {t.continueLabel} →
          </Button>
        ) : last ? (
          <Button variant="ghost" block disabled={busy} onClick={() => setChangingMode(false)}>
            {t.cibilKeepPrevious}
          </Button>
        ) : (
          <Button variant="ghost" block disabled={busy} onClick={finish}>
            {t.cibilSkip}
          </Button>
        )}
      </div>
      {consent.dialog}
    </div>
  )
}

const monthFormat = new Intl.DateTimeFormat('en-IN', { month: 'short', year: 'numeric' })

function AbbResult({ check, onChange }: { check: BankCheck; onChange: () => void }) {
  const viaAa = check.source === 'account_aggregator'
  const peak = Math.max(1, ...check.monthly.map((m) => m.abb))
  return (
    <>
      <Card className="flex flex-col items-center px-4 pt-5 pb-4 text-center">
        <p className="text-muted">{t.abbYourAbb}</p>
        {check.abb != null ? <p className="mt-2 text-[34px] font-extrabold">{inr(check.abb)}</p> : <p className="mt-2">{t.abbPendingReview}</p>}
        <Pill
          className="mt-2"
          tone={viaAa ? 'success' : check.abb == null ? 'warning' : 'info'}
          icon={viaAa ? <BadgeCheck className="size-3.5" aria-hidden /> : undefined}
        >
          {viaAa ? t.abbVerifiedAa : check.abb == null ? t.abbUnderReview : t.abbFromStatement}
        </Pill>
        {check.period_from && check.period_to && <p className="mt-2 text-xs text-muted">{t.abbPeriod(formatDate(check.period_from), formatDate(check.period_to))}</p>}
      </Card>
      <Button variant="outline" icon={<ArrowLeftRight className="size-5" />} onClick={onChange}>
        {t.abbChangeSource}
      </Button>
      {check.monthly.length > 0 && (
        <section>
          <SectionHeader title={t.abbMonthly} />
          <Card className="px-4 py-2">
            <ul>
              {check.monthly.map((m) => (
                <li key={m.month} className="py-2">
                  <div className="flex">
                    <span className="flex-1">{monthFormat.format(new Date(`${m.month}-01T00:00:00`))}</span>
                    <span className="font-bold tabular-nums">{inr(m.abb)}</span>
                  </div>
                  <div className="mt-1.5">
                    <ProgressBar value={m.abb / peak} label={m.month} />
                  </div>
                  <p className="mt-1 text-xs text-muted">{t.abbCredits(inr(m.credits))}</p>
                </li>
              ))}
            </ul>
          </Card>
        </section>
      )}
      {check.accounts.length > 0 && (
        <section>
          <SectionHeader title={t.abbAccounts} />
          <Card className="px-4 py-2.5">
            <dl>
              {check.accounts.map((a) => (
                <InfoRow key={a.masked + a.bank} label={a.bank} value={a.masked} />
              ))}
            </dl>
          </Card>
        </section>
      )}
      {check.provider === 'sandbox' && <p className="text-xs text-warning">{t.abbSandboxNotice}</p>}
      <p className="text-xs text-muted">{t.abbDisclaimer}</p>
    </>
  )
}
