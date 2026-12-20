import { useState } from 'react'

import { Alert, TextArea } from '@/components/ui'
import { t } from '@/i18n'
import { parseAmount } from '@/lib/format'
import { purposeLabel, requirementLabel } from '@/lib/labels'
import { isFundedRequirement, PURPOSES } from '@/lib/types'

import { purposeIcon } from './productContent'
import { amountError, DEFAULT_AMOUNT, type RequirementPayload } from './amount'
import { AmountBox, ChoiceGrid, ChoiceTile } from './shared'

/**
 * Generic requirement form (port of FinanceRequirementScreen): amount and purpose for funded
 * requirements, a description for the others (credit assessment, verification, operations).
 */
export function FinanceRequirementForm({
  requirement,
  formId,
  disabled,
  error,
  onSubmit,
  onDirty,
}: {
  requirement: string
  formId: string
  disabled: boolean
  error?: string
  onSubmit: (payload: RequirementPayload) => void
  onDirty: () => void
}) {
  const funded = isFundedRequirement(requirement)
  const [amount, setAmount] = useState(DEFAULT_AMOUNT)
  const [purpose, setPurpose] = useState<string | null>(null)
  const [notes, setNotes] = useState('')
  const [localError, setLocalError] = useState<string>()

  const submit = (e: React.FormEvent) => {
    e.preventDefault()
    if (funded && (amountError(amount) || !purpose)) {
      setLocalError(!purpose ? t.selectPurpose : amountError(amount))
      return
    }
    setLocalError(undefined)
    onSubmit({
      requirement,
      amount: funded ? parseAmount(amount) : null,
      purpose: funded ? purpose : null,
      notes: notes.trim(),
    })
  }

  return (
    <form id={formId} onSubmit={submit} noValidate onChange={onDirty} className="flex flex-col">
      <h2 className="text-[23px] font-extrabold text-navy-dark">{funded ? t.financeTitle : requirementLabel(requirement)}</h2>
      <p className="mt-1 text-muted">{funded ? t.howMuchFunding : t.tellUsMore}</p>
      {funded && (
        <>
          <div className="mt-4">
            <AmountBox
              label={t.howMuchFunding}
              value={amount}
              disabled={disabled}
              onChange={(v) => {
                setAmount(v)
                onDirty()
              }}
            />
          </div>
          <h3 className="mt-5 mb-2.5 text-base font-bold">{t.purposeOfFunding}</h3>
          <ChoiceGrid label={t.purposeOfFunding} columns={3}>
            {PURPOSES.map((p) => (
              <ChoiceTile
                key={p}
                layout="tile"
                tone="gold"
                icon={purposeIcon(p)}
                label={purposeLabel(p)}
                selected={purpose === p}
                disabled={disabled}
                onSelect={() => {
                  setPurpose(p)
                  setLocalError(undefined)
                  onDirty()
                }}
              />
            ))}
          </ChoiceGrid>
        </>
      )}
      <TextArea
        className="mt-4"
        label={funded ? t.anythingElse : t.describeRequirement}
        rows={funded ? 2 : 5}
        maxLength={1000}
        value={notes}
        disabled={disabled}
        onChange={(e) => setNotes(e.target.value)}
      />
      {(localError ?? error) && (
        <div className="mt-3">
          <Alert>{localError ?? error}</Alert>
        </div>
      )}
    </form>
  )
}
