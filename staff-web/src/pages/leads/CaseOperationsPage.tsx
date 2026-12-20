import clsx from 'clsx'
import { Check, History, RefreshCw, X } from 'lucide-react'
import { useState } from 'react'
import { useParams } from 'react-router'

import { AmountField } from '@/components/AmountField'
import { Dialog, NoteDialog } from '@/components/Dialog'
import { Alert, Button, Card, IconButton, TextArea } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { groupedAmount, inr, parseAmount } from '@/lib/format'
import { stageLabel } from '@/lib/labels'
import { useCase, useCaseAction } from '@/lib/queries'
import { CASE_STAGES, type CaseDetail, type Stage } from '@/lib/types'
import { useMediaQuery } from '@/lib/useMediaQuery'

import { CaseLoader, EventTimeline, PageHeader } from './shared'

export default function CaseOperationsPage() {
  const { caseId = '' } = useParams()
  return (
    <CaseLoader caseId={caseId} title={t.caseOperations}>
      {(c) => <CaseOperations c={c} />}
    </CaseLoader>
  )
}

type Ask = { to: Stage; kind: 'reason' | 'lender' } | null

/** The nine-stage pipeline with the moves this team member may make (case operations). */
function CaseOperations({ c }: { c: CaseDetail }) {
  const action = useCaseAction(c.id)
  const refetch = useCase(c.id)
  const wide = useMediaQuery('(min-width: 1024px)')
  const [ask, setAsk] = useState<Ask>(null)
  const [deciding, setDeciding] = useState(false)
  const [timelineOpen, setTimelineOpen] = useState(false)

  const closedEarly = c.stage === 'rejected' || c.stage === 'withdrawn'
  const reachedIndex = CASE_STAGES.indexOf((closedEarly ? (c.closed_from_stage ?? 'received') : c.stage) as Stage)
  const forward = c.next_stages.filter((s) => s !== 'rejected' && s !== 'withdrawn')
  const canReject = c.next_stages.includes('rejected')
  const canWithdraw = c.next_stages.includes('withdrawn')
  const canDecide = c.stage === 'decision' && c.decision == null && !!c.permissions.decision

  const move = (to: Stage, note = '', lender?: string) =>
    action.mutateAsync({
      run: () => api.post(`/api/team/cases/${c.id}/stage`, { to, note, ...(lender ? { lender_name: lender } : {}) }),
      success: t.movedTo(stageLabel(to)),
    })

  const start = (to: Stage) => {
    if (to === 'rejected' || to === 'withdrawn') setAsk({ to, kind: 'reason' })
    else if (to === 'lender_submission') setAsk({ to, kind: 'lender' })
    else void move(to).catch(() => undefined)
  }

  const stageDetail = (s: Stage) => {
    if (s === 'lender_submission') return c.lender_name
    if (s === 'decision' && c.decision != null) {
      return c.decision === 'approved' && c.sanctioned_amount != null
        ? `${t.decisionApproved} · ${inr(c.sanctioned_amount)}`
        : stageLabel(`decision_${c.decision}`)
    }
    return null
  }

  return (
    <div className="mx-auto w-full max-w-6xl px-4 pb-8 sm:px-6">
      <PageHeader
        title={t.caseOperations}
        subtitle={`${c.case_number} · ${c.customer_name}`}
        backTo={`/leads/${c.id}`}
        actions={
          <IconButton label={t.refresh} onClick={() => refetch.refetch()} disabled={refetch.isFetching}>
            <RefreshCw className={clsx('size-5', refetch.isFetching && 'animate-spin')} />
          </IconButton>
        }
      />
      <div className="grid gap-6 lg:grid-cols-2">
        <section>
          <Card className="p-5">
            <ol aria-label={t.caseOperations}>
              {CASE_STAGES.map((s, i) => {
                const state = c.stage === 'disbursed' || i < reachedIndex ? 'done' : i === reachedIndex ? (closedEarly ? 'stopped' : 'current') : 'upcoming'
                const detail = stageDetail(s)
                const isLast = i === CASE_STAGES.length - 1
                return (
                  <li key={s} className="flex gap-3" aria-current={state === 'current' ? 'step' : undefined}>
                    <div className="flex flex-col items-center">
                      <span
                        className={clsx(
                          'flex size-[22px] shrink-0 items-center justify-center rounded-full border-2',
                          state === 'done' && 'border-success bg-success',
                          state === 'current' && 'border-navy bg-navy',
                          state === 'stopped' && 'border-danger bg-danger',
                          state === 'upcoming' && 'border-line bg-white',
                        )}
                        aria-hidden
                      >
                        {state === 'done' && <Check className="size-3 text-white" strokeWidth={3} />}
                        {state === 'stopped' && <X className="size-3 text-white" strokeWidth={3} />}
                      </span>
                      {!isLast && <span className={clsx('w-0.5 flex-1', state === 'done' ? 'bg-success' : 'bg-line')} aria-hidden />}
                    </div>
                    <div className="pb-[18px]">
                      <p className={clsx(state === 'current' ? 'font-extrabold' : 'font-semibold', state === 'upcoming' ? 'text-muted' : 'text-navy-dark')}>
                        {stageLabel(s)}
                        <span className="sr-only"> ({state})</span>
                      </p>
                      {detail && <p className="text-[12.5px] text-muted">{detail}</p>}
                    </div>
                  </li>
                )
              })}
            </ol>
            {closedEarly && <Alert>{t.closedAs(stageLabel(c.stage))}</Alert>}
          </Card>

          <div className="mt-4 flex flex-col gap-2.5">
            {canDecide && (
              <Button size="lg" block busy={action.isPending} onClick={() => setDeciding(true)}>
                {t.recordDecision}
              </Button>
            )}
            {forward.map((s) => (
              <Button key={s} size="lg" block busy={action.isPending} onClick={() => start(s)}>
                {t.moveTo(stageLabel(s))}
              </Button>
            ))}
            {(canReject || canWithdraw) && (
              <div className="flex gap-2.5">
                {canReject && (
                  <Button variant="outline" className="flex-1 text-danger" disabled={action.isPending} onClick={() => start('rejected')}>
                    {t.rejectCase}
                  </Button>
                )}
                {canWithdraw && (
                  <Button variant="outline" className="flex-1" disabled={action.isPending} onClick={() => start('withdrawn')}>
                    {t.markWithdrawn}
                  </Button>
                )}
              </div>
            )}
            {c.next_stages.length === 0 && !closedEarly && c.stage !== 'disbursed' && !(c.stage === 'decision' && c.permissions.decision) && (
              <p className="text-muted">{t.noActionsForRole}</p>
            )}
            {!wide && (
              <Button variant="outline" icon={<History className="size-5" />} onClick={() => setTimelineOpen(true)}>
                {t.viewTimeline}
              </Button>
            )}
          </div>
        </section>

        {wide && (
          <section aria-labelledby="timeline-heading">
            <Card className="p-5">
              <h2 id="timeline-heading" className="mb-2 font-extrabold">
                {t.viewTimeline}
              </h2>
              <EventTimeline events={c.events} />
            </Card>
          </section>
        )}
      </div>

      <NoteDialog
        open={ask !== null}
        onOpenChange={(o) => !o && setAsk(null)}
        title={ask ? stageLabel(ask.to) : ''}
        label={ask?.kind === 'lender' ? t.lenderName : t.reason}
        required
        busy={action.isPending}
        onConfirm={async (text) => {
          if (!ask) return
          try {
            if (ask.kind === 'lender') await move(ask.to, '', text)
            else await move(ask.to, text)
            setAsk(null)
          } catch {
            // The error is shown as a toast; keep the dialog open to retry.
          }
        }}
      />
      {deciding && <DecisionDialog c={c} busy={action.isPending} onClose={() => setDeciding(false)} onSubmit={(body) => action.mutateAsync({ run: () => api.post(`/api/team/cases/${c.id}/decision`, body) })} />}
      <Dialog open={timelineOpen} onOpenChange={setTimelineOpen} title={t.viewTimeline} size="md">
        <EventTimeline events={c.events} />
      </Dialog>
    </div>
  )
}

function DecisionDialog({
  c,
  busy,
  onClose,
  onSubmit,
}: {
  c: CaseDetail
  busy: boolean
  onClose: () => void
  onSubmit: (body: { decision: string; sanctioned_amount?: number; note: string }) => Promise<unknown>
}) {
  const [decision, setDecision] = useState<'approved' | 'rejected'>('approved')
  const [amount, setAmount] = useState(c.amount == null ? '' : groupedAmount(c.amount))
  const [note, setNote] = useState('')
  const [error, setError] = useState<string>()

  const confirm = async () => {
    const value = parseAmount(amount)
    if (decision === 'approved' && (value == null || value <= 0)) return setError(t.enterSanctionedAmount)
    if (decision === 'rejected' && !note.trim()) return setError(t.reasonRequired)
    try {
      await onSubmit({ decision, ...(decision === 'approved' ? { sanctioned_amount: value! } : {}), note: note.trim() })
      onClose()
    } catch {
      // Shown as a toast; keep the dialog open.
    }
  }

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={t.recordDecision}
      footer={
        <>
          <Button variant="ghost" onClick={onClose}>
            {t.cancel}
          </Button>
          <Button busy={busy} onClick={confirm}>
            {t.confirm}
          </Button>
        </>
      }
    >
      <div className="flex flex-col gap-4">
        <div role="radiogroup" aria-label={t.recordDecision} className="grid grid-cols-2 rounded-xl border border-line p-1">
          {(['approved', 'rejected'] as const).map((d) => (
            <button
              key={d}
              role="radio"
              aria-checked={decision === d}
              onClick={() => {
                setDecision(d)
                setError(undefined)
              }}
              className={clsx(
                'flex items-center justify-center gap-1.5 rounded-lg py-2 text-sm font-semibold transition-colors',
                decision === d ? (d === 'approved' ? 'bg-success-bg text-success' : 'bg-danger-bg text-danger') : 'text-muted hover:bg-page',
              )}
            >
              {decision === d && <Check className="size-4" aria-hidden />}
              {d === 'approved' ? t.approve : t.reject}
            </button>
          ))}
        </div>
        {decision === 'approved' && <AmountField label={t.sanctionedAmount} value={amount} onChange={setAmount} />}
        <TextArea label={decision === 'rejected' ? t.reason : t.noteOptional} rows={3} maxLength={2000} value={note} onChange={(e) => setNote(e.target.value)} />
        {error && <Alert>{error}</Alert>}
      </div>
    </Dialog>
  )
}
