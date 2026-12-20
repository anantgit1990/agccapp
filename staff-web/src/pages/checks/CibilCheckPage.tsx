import clsx from 'clsx'
import { Pencil, ShieldCheck } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import { useNavigate, useParams, useSearchParams } from 'react-router'

import { Alert, Button, Card, ErrorState, InfoRow, PageSpinner, Pill, ScoreGauge, TextField, type PillTone } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { formatDateTime } from '@/lib/format'
import { cibilBandLabel, genderLabel } from '@/lib/labels'
import type { CreditScore } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

import { PageHeader } from '../leads/shared'
import { checksPath, LeadCustomerBanner, useCustomerConsent, useInvalidateLead, useLeadChecks } from './leadChecks'

const PAN_RE = /^[A-Z]{5}[0-9]{4}[A-Z]$/

/**
 * CIBIL score for a lead, by soft pull. The team member enters PAN, name and gender; the
 * customer consents by reading out the OTP texted to them. With ?flow=new (right after
 * Create Lead) Continue goes on to the bank balance check.
 */
export default function CibilCheckPage() {
  usePageTitle(t.cibilScore)
  const { caseId = '' } = useParams()
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const inFlow = params.get('flow') === 'new'
  const query = useLeadChecks(caseId)
  const invalidate = useInvalidateLead(caseId)
  const consent = useCustomerConsent<CreditScore>(caseId, 'credit_score')

  const [fetched, setFetched] = useState<CreditScore | null>(null)
  const [editing, setEditing] = useState(false)
  const [pan, setPan] = useState('')
  const [name, setName] = useState<string | null>(null)
  const [gender, setGender] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string>()
  const [fieldErrors, setFieldErrors] = useState<{ pan?: string; name?: string }>({})

  const next = () => (inFlow ? navigate(`/leads/${caseId}/checks/bank-balance?flow=new`, { replace: true }) : navigate(`/leads/${caseId}`))

  if (query.isPending) return <PageSpinner />
  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />

  const data = query.data
  const last = fetched ?? data.credit_score
  const score = editing ? null : last
  const nameValue = name ?? data.customer_name ?? ''

  const submit = async (e?: FormEvent) => {
    e?.preventDefault()
    const errors = {
      pan: PAN_RE.test(pan) ? undefined : t.panInvalid,
      name: nameValue.trim() ? undefined : t.cibilNameRequired,
    }
    setFieldErrors(errors)
    if (errors.pan || errors.name || !gender) return
    setBusy(true)
    setError(undefined)
    try {
      const result = await consent.start((consentRequestId, otp) =>
        api.post<CreditScore>(`${checksPath(caseId)}/credit-score`, {
          pan,
          full_name: nameValue.trim(),
          gender,
          consent_request_id: consentRequestId,
          otp,
        }),
      )
      if (result) {
        setFetched(result)
        setEditing(false)
        invalidate()
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err))
    } finally {
      setBusy(false)
    }
  }

  const edit = (s: CreditScore) => {
    setEditing(true)
    setName(s.name)
    setPan('')
    setGender(s.gender)
    setError(undefined)
  }

  return (
    <div className="mx-auto flex min-h-full max-w-2xl flex-col px-4 sm:px-6">
      <PageHeader title={t.cibilScore} backTo={`/leads/${caseId}`} />
      <div className="flex flex-1 flex-col gap-3.5 pb-4">
        <LeadCustomerBanner name={data.customer_name} maskedPhone={data.masked_phone} note={t.cibilAssistedNote} />
        <div className="flex items-start gap-2.5 rounded-xl bg-info-bg p-3 text-[13px] text-info">
          <ShieldCheck className="size-5 shrink-0" aria-hidden />
          <p>{t.cibilSoftPullNote}</p>
        </div>

        {score == null ? (
          <form id="cibil-form" onSubmit={submit} noValidate className="flex flex-col gap-4">
            <TextField
              label={t.panNumber}
              placeholder="ABCDE1234F"
              autoComplete="off"
              autoCapitalize="characters"
              spellCheck={false}
              className="[&_input]:tracking-[0.12em] [&_input]:uppercase"
              value={pan}
              disabled={busy}
              error={fieldErrors.pan}
              onChange={(e) => setPan(e.target.value.replace(/[^a-zA-Z0-9]/g, '').toUpperCase().slice(0, 10))}
            />
            <TextField label={t.panName} autoComplete="off" value={nameValue} disabled={busy} error={fieldErrors.name} maxLength={120} onChange={(e) => setName(e.target.value)} />
            <fieldset>
              <legend className="mb-2 text-sm font-semibold">{t.cibilGender}</legend>
              <div role="radiogroup" className="flex flex-wrap gap-2">
                {['male', 'female', 'other'].map((g) => (
                  <button
                    key={g}
                    type="button"
                    role="radio"
                    aria-checked={gender === g}
                    disabled={busy}
                    onClick={() => setGender(g)}
                    className={clsx(
                      'rounded-full border px-4 py-2 text-sm font-semibold',
                      gender === g ? 'border-navy bg-navy text-white' : 'border-line bg-white text-navy hover:bg-page',
                    )}
                  >
                    {genderLabel(g)}
                  </button>
                ))}
              </div>
            </fieldset>
            {error && <Alert>{error}</Alert>}
          </form>
        ) : (
          <ScoreCard score={score} onEdit={() => edit(score)} />
        )}
      </div>

      <div className="sticky bottom-16 -mx-4 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:-mx-6 sm:px-6">
        {score == null ? (
          <div className="flex flex-col gap-1">
            <Button type="submit" form="cibil-form" size="lg" block busy={busy} disabled={!gender}>
              {t.sendOtpToCustomer}
            </Button>
            {last != null ? (
              <Button
                variant="ghost"
                disabled={busy}
                onClick={() => {
                  setEditing(false)
                  setError(undefined)
                }}
              >
                {t.cibilKeepPrevious}
              </Button>
            ) : (
              <Button variant="ghost" disabled={busy} onClick={next}>
                {t.cibilSkip}
              </Button>
            )}
          </div>
        ) : (
          <Button size="lg" block onClick={next}>
            {t.continueLabel} →
          </Button>
        )}
      </div>
      {consent.dialog}
    </div>
  )
}

function bandTone(band: string): { color: string; tone: PillTone } {
  if (band === 'excellent' || band === 'good') return { color: 'var(--color-success)', tone: 'success' }
  if (band === 'fair') return { color: 'var(--color-warning)', tone: 'warning' }
  if (band === 'poor') return { color: 'var(--color-danger)', tone: 'danger' }
  return { color: 'var(--color-muted)', tone: 'neutral' }
}

function ScoreCard({ score, onEdit }: { score: CreditScore; onEdit: () => void }) {
  const { color, tone } = bandTone(score.band)
  return (
    <>
      <Card className="flex flex-col items-center px-4 pt-5 pb-4">
        <p className="text-muted">{t.cibilYourScore}</p>
        <div className="mt-2">
          {score.score != null ? (
            <ScoreGauge score={score.score} min={score.min_score} max={score.max_score} color={color} />
          ) : (
            <p className="py-4 text-center">{t.cibilNoHistory}</p>
          )}
        </div>
        <Pill tone={tone} className="mt-2">
          {cibilBandLabel(score.band)}
        </Pill>
        {score.score != null && (
          <div className="mt-2 flex w-[200px] justify-between text-xs text-muted">
            <span>{score.min_score}</span>
            <span>{score.max_score}</span>
          </div>
        )}
      </Card>
      <Card className="px-4 pt-1 pb-2.5">
        <div className="flex items-center">
          <h2 className="flex-1 font-bold">{t.cibilDetailsUsed}</h2>
          <Button variant="ghost" size="sm" icon={<Pencil className="size-4" />} onClick={onEdit}>
            {t.cibilEditDetails}
          </Button>
        </div>
        <dl>
          <InfoRow label={t.panName} value={score.name} />
          <InfoRow label={t.panNumber} value={`••••••${score.pan_last4}`} />
          <InfoRow label={t.cibilFetchedOn} value={formatDateTime(score.fetched_at)} />
          {score.reference && <InfoRow label={t.cibilReference} value={score.reference} />}
        </dl>
      </Card>
      {score.provider === 'sandbox' && <p className="text-xs text-warning">{t.cibilSandboxNotice}</p>}
      <p className="text-xs text-muted">{t.cibilDisclaimer}</p>
    </>
  )
}
