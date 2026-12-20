/** Pieces shared by the lead details, verification and case operations pages. */
import { ArrowLeft, Clock, FileText, Flag, Gauge, StickyNote, UserRoundCheck } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { Link } from 'react-router'

import { ViewDocumentButton } from '@/components/DocumentViewer'
import { NoteDialog } from '@/components/Dialog'
import { Avatar, Button, Card, ErrorState, PageSpinner, Pill } from '@/components/ui'
import { t } from '@/i18n'
import { fileSize, formatDateTime, inr } from '@/lib/format'
import { docIcon, docStatusLabel, docStatusTone, docTypeLabel, leadStatusLabel, slaLabel, slaTone, stageLabel, stageTone, requirementLabel } from '@/lib/labels'
import { useCase } from '@/lib/queries'
import type { CaseDetail, CaseEvent, ChecklistItem, CustomerDocument } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

/** Loads one case and renders [children] with it, or a spinner / error. */
export function CaseLoader({ caseId, title, children }: { caseId: string; title?: string; children: (c: CaseDetail) => ReactNode }) {
  const query = useCase(caseId)
  usePageTitle(query.data ? `${title ? `${title} · ` : ''}${query.data.customer_name || query.data.case_number}` : title)
  if (query.isPending) return <PageSpinner />
  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />
  return <>{children(query.data)}</>
}

/** Page title bar with a back link, as on the mobile app's app bars. */
export function PageHeader({ title, backTo, actions, subtitle }: { title: string; backTo?: string; actions?: ReactNode; subtitle?: string }) {
  return (
    <div className="flex items-center gap-2 pt-4 pb-2">
      {backTo && (
        <Link to={backTo} className="-ml-2 flex size-10 shrink-0 items-center justify-center rounded-full text-navy hover:bg-navy/5" aria-label={t.back}>
          <ArrowLeft className="size-5" />
        </Link>
      )}
      <div className="min-w-0 flex-1">
        <h1 className="truncate text-[19px] font-bold">{title}</h1>
        {subtitle && <p className="truncate text-sm text-muted">{subtitle}</p>}
      </div>
      {actions}
    </div>
  )
}

/** Customer, amount, product, case number and the stage / SLA pills. */
export function CaseHeader({ c }: { c: CaseDetail }) {
  return (
    <div className="flex items-start gap-3">
      <Avatar name={c.customer_name} size={48} />
      <div className="min-w-0 flex-1">
        <p className="text-base font-extrabold">{[c.amount != null ? inr(c.amount) : null, requirementLabel(c.requirement)].filter(Boolean).join(' · ')}</p>
        <p className="text-[12.5px] text-muted">{[c.case_number, c.city].filter(Boolean).join(' · ')}</p>
        <div className="mt-2 flex flex-wrap gap-1.5">
          <Pill tone={stageTone(c.stage)}>{stageLabel(c.stage)}</Pill>
          <Pill tone={slaTone(c.sla_state)} icon={<Clock className="size-3" aria-hidden />}>
            {slaLabel(c.sla_state)}
          </Pill>
        </div>
      </div>
    </div>
  )
}

/** Customer documents with View, and Verify / Reject for verification staff. */
export function DocumentReviewList({
  items,
  canReview,
  busy,
  onReview,
}: {
  items: ChecklistItem[]
  canReview: boolean
  busy: boolean
  onReview: (doc: CustomerDocument, status: 'verified' | 'rejected', note: string) => Promise<unknown>
}) {
  const [rejecting, setRejecting] = useState<CustomerDocument | null>(null)
  return (
    <>
      <ul className="flex flex-col gap-2.5">
        {items.map((item) => {
          const Icon = docIcon(item.doc_type)
          const doc = item.document
          const status = doc?.status ?? 'pending'
          return (
            <li key={item.doc_type}>
              <Card className="px-4 py-3">
                <div className="flex items-center gap-3">
                  <Icon className="size-5 shrink-0 text-navy" aria-hidden />
                  <p className="flex-1 font-bold">{docTypeLabel(item.doc_type)}</p>
                  <Pill tone={docStatusTone(status)}>{docStatusLabel(status)}</Pill>
                </div>
                {doc ? (
                  <div className="pl-8">
                    <p className="mt-1 text-[12.5px] break-all text-muted">
                      {doc.filename} · {fileSize(doc.size_bytes)} · {formatDateTime(doc.created_at)}
                    </p>
                    {doc.review_note && <p className="mt-0.5 text-[12.5px]">{doc.review_note}</p>}
                    <div className="mt-1 flex flex-wrap justify-end gap-1">
                      <ViewDocumentButton path={`/api/team/documents/${doc.id}/file`} filename={doc.filename} mimeType={doc.mime_type} />
                      {canReview && doc.status !== 'rejected' && (
                        <Button variant="ghost" size="sm" className="text-danger hover:bg-danger-bg" disabled={busy} onClick={() => setRejecting(doc)}>
                          {t.reject}
                        </Button>
                      )}
                      {canReview && doc.status !== 'verified' && (
                        <Button variant="ghost" size="sm" disabled={busy} onClick={() => onReview(doc, 'verified', '')}>
                          {t.verify}
                        </Button>
                      )}
                    </div>
                  </div>
                ) : (
                  <p className="mt-1 pl-8 text-[12.5px] text-muted">{t.notUploadedYet}</p>
                )}
              </Card>
            </li>
          )
        })}
      </ul>
      <NoteDialog
        open={rejecting !== null}
        onOpenChange={(o) => !o && setRejecting(null)}
        title={t.rejectDocument}
        label={t.rejectReasonForCustomer}
        required
        busy={busy}
        onConfirm={async (note) => {
          if (!rejecting) return
          await onReview(rejecting, 'rejected', note)
          setRejecting(null)
        }}
      />
    </>
  )
}

function describeEvent(e: CaseEvent): string {
  switch (e.kind) {
    case 'created':
      return t.eventCreated
    case 'stage':
      return t.eventStage(stageLabel(e.to_value ?? ''))
    case 'lead_status':
      return t.eventLeadStatus(leadStatusLabel(e.to_value ?? ''))
    case 'assigned':
      return e.to_value == null ? t.eventUnassigned : t.eventAssigned(e.to_value)
    case 'document':
      return t.eventDocument(docTypeLabel(e.from_value ?? ''), docStatusLabel(e.to_value === 'verified' ? 'verified' : 'rejected'))
    case 'assessment':
      return t.eventAssessment
    default:
      return t.eventNote
  }
}

const eventIcons: Record<string, typeof Flag> = {
  note: StickyNote,
  document: FileText,
  assessment: Gauge,
  assigned: UserRoundCheck,
}

/** Case history, newest first. */
export function EventTimeline({ events }: { events: CaseEvent[] }) {
  const newestFirst = [...events].reverse()
  if (newestFirst.length === 0) return null
  return (
    <ol className="flex flex-col">
      {newestFirst.map((e, i) => {
        const Icon = eventIcons[e.kind] ?? Flag
        return (
          <li key={`${e.created_at}-${i}`} className="flex gap-3 py-2.5">
            <Icon className="mt-0.5 size-5 shrink-0 text-navy" aria-hidden />
            <div className="min-w-0">
              <p className="font-semibold">{describeEvent(e)}</p>
              {e.note && <p className="text-sm whitespace-pre-line">{e.note}</p>}
              <p className="text-[12.5px] text-muted">
                {e.actor_name} · <time dateTime={e.created_at}>{formatDateTime(e.created_at)}</time>
              </p>
            </div>
          </li>
        )
      })}
    </ol>
  )
}

