import * as Tabs from '@radix-ui/react-tabs'
import clsx from 'clsx'
import { Check } from 'lucide-react'
import { useState } from 'react'
import { useNavigate, useParams } from 'react-router'

import { Button, Pill, TextArea } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { categoryIcon, categoryLabel, categoryStatusLabel, categoryTone } from '@/lib/labels'
import { useCaseAction } from '@/lib/queries'
import type { CaseDetail } from '@/lib/types'
import { useUnsavedChangesWarning } from '@/lib/useUnsavedChanges'

import { CaseLoader, DocumentReviewList, PageHeader } from './shared'

const dotColor = {
  success: 'bg-success',
  info: 'bg-info',
  danger: 'bg-danger',
  warning: 'bg-warning',
  neutral: 'bg-muted',
  gold: 'bg-gold',
} as const

export default function VerificationPage() {
  const { caseId = '' } = useParams()
  return (
    <CaseLoader caseId={caseId} title={t.verification}>
      {(c) => <Verification c={c} />}
    </CaseLoader>
  )
}

/** Document verification by category, then Mark as Complete once every required document is verified. */
function Verification({ c }: { c: CaseDetail }) {
  const navigate = useNavigate()
  const action = useCaseAction(c.id)
  const [remarks, setRemarks] = useState(c.verification_remarks)
  const allowLeave = useUnsavedChangesWarning(remarks !== c.verification_remarks && !action.isPending)
  const categories = c.verification.categories
  const allVerified = c.documents.filter((d) => d.required).every((d) => d.document?.status === 'verified')
  const canVerify = !!c.permissions.verification

  const review = (docId: string, status: 'verified' | 'rejected', note: string) =>
    action.mutateAsync({ run: () => api.post(`/api/team/documents/${docId}/review`, { status, note }) }).catch(() => undefined)

  const complete = () =>
    action.mutate(
      {
        run: () => api.post(`/api/team/cases/${c.id}/verification`, { remarks: remarks.trim(), complete: true }),
        success: t.verificationCompleted,
      },
      {
        onSuccess: () => {
          allowLeave()
          navigate(`/leads/${c.id}`)
        },
      },
    )

  return (
    <div className="flex min-h-full flex-col">
      <div className="mx-auto w-full max-w-4xl flex-1 px-4 pb-6 sm:px-6">
        <PageHeader title={t.verification} subtitle={`${c.customer_name} · ${c.case_number}`} backTo={`/leads/${c.id}`} />
        <Tabs.Root defaultValue={categories[0]?.key}>
          <Tabs.List aria-label={t.verification} className="flex gap-1 overflow-x-auto border-b border-line">
            {categories.map((cat) => {
              const Icon = categoryIcon(cat.key)
              return (
                <Tabs.Trigger
                  key={cat.key}
                  value={cat.key}
                  className="flex shrink-0 items-center gap-2 border-b-2 border-transparent px-4 py-2.5 text-sm font-bold text-muted data-[state=active]:border-gold data-[state=active]:text-navy"
                >
                  <Icon className="size-4" aria-hidden />
                  {categoryLabel(cat.key)}
                  <span className={clsx('size-2 rounded-full', dotColor[categoryTone(cat.status)])} aria-hidden />
                  <span className="sr-only">({categoryStatusLabel(cat.status)})</span>
                </Tabs.Trigger>
              )
            })}
          </Tabs.List>
          {categories.map((cat) => (
            <Tabs.Content key={cat.key} value={cat.key} className="pt-4">
              <div className="mb-3 flex items-center gap-2">
                <Pill tone={categoryTone(cat.status)}>{categoryStatusLabel(cat.status)}</Pill>
              </div>
              <DocumentReviewList
                items={cat.doc_types.flatMap((type) => c.documents.filter((d) => d.doc_type === type))}
                canReview={canVerify}
                busy={action.isPending}
                onReview={(doc, status, note) => review(doc.id, status, note)}
              />
            </Tabs.Content>
          ))}
        </Tabs.Root>
        <TextArea className="mt-4" label={t.remarks} rows={3} maxLength={2000} value={remarks} disabled={!canVerify} onChange={(e) => setRemarks(e.target.value)} />
      </div>
      {c.verified_at ? (
        <div className="mx-auto w-full max-w-4xl px-4 pb-4 sm:px-6">
          <Pill tone="success" icon={<Check className="size-3.5" aria-hidden />}>
            {t.verificationDone}
          </Pill>
        </div>
      ) : (
        canVerify &&
        c.stage === 'verification' && (
          <div className="sticky bottom-16 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:px-6">
            <div className="mx-auto max-w-4xl">
              {!allVerified && <p className="mb-2 text-center text-sm text-muted">{t.verifyAllFirst}</p>}
              <Button size="lg" block busy={action.isPending} disabled={!allVerified} onClick={complete}>
                {t.markAsComplete}
              </Button>
            </div>
          </div>
        )
      )}
    </div>
  )
}
