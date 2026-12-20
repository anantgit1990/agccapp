import { useQueryClient } from '@tanstack/react-query'
import clsx from 'clsx'
import { ChevronDown, Briefcase, SlidersHorizontal, UserRound } from 'lucide-react'
import { useId, useState } from 'react'
import { useNavigate } from 'react-router'

import { Alert, Button, Card, TextField } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { isValidMobile } from '@/lib/format'
import { requirementGroupLabel, requirementIcon, requirementLabel } from '@/lib/labels'
import { keys } from '@/lib/queries'
import { isProductRequirement, REQUIREMENT_GROUPS } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'
import { useUnsavedChangesWarning } from '@/lib/useUnsavedChanges'

import { PageHeader } from '../leads/shared'
import { FinanceRequirementForm } from './FinanceRequirementForm'
import { ProductIntakeForm } from './ProductIntakeForm'
import type { RequirementPayload } from './amount'

const FORM_ID = 'lead-requirement-form'

/**
 * Create Lead (port of AgentLeadScreen with the staff endpoint): who the customer is and what
 * they need, then the product or generic requirement form, which submits the lead. Afterwards
 * the lead's CIBIL and bank balance checks follow (each skippable); the route is replaced so
 * Back never returns to a form that would submit the lead twice.
 */
export default function CreateLeadPage() {
  usePageTitle(t.createLead)
  const navigate = useNavigate()
  const queryClient = useQueryClient()

  const [step, setStep] = useState<'customer' | 'requirement'>('customer')
  const [name, setName] = useState('')
  const [phone, setPhone] = useState('')
  const [city, setCity] = useState('')
  const [requirement, setRequirement] = useState<string | null>(null)
  const [errors, setErrors] = useState<{ name?: string; phone?: string; requirement?: string }>({})
  const [dirty, setDirty] = useState(false)
  const [busy, setBusy] = useState(false)
  const [submitError, setSubmitError] = useState<string>()

  const allowLeave = useUnsavedChangesWarning(dirty && !busy)
  const markDirty = () => setDirty(true)

  const goToRequirement = (e: React.FormEvent) => {
    e.preventDefault()
    const next = {
      name: name.trim() ? undefined : t.requiredField,
      phone: isValidMobile(phone) ? undefined : t.mobileNumberError,
      requirement: requirement ? undefined : t.selectOption,
    }
    setErrors(next)
    if (next.name || next.phone || next.requirement) return
    setSubmitError(undefined)
    setStep('requirement')
    window.scrollTo({ top: 0 })
  }

  const submit = async (payload: RequirementPayload) => {
    setBusy(true)
    setSubmitError(undefined)
    try {
      // Leave out empty values, as the app does.
      const body = Object.fromEntries(
        Object.entries({
          customer_name: name.trim(),
          customer_phone: phone,
          city: city.trim() || null,
          ...payload,
        }).filter(([key, v]) => key === 'notes' || (v != null && v !== '')),
      )
      const created = await api.post<{ id: string }>('/api/team/leads', body)
      void queryClient.invalidateQueries({ queryKey: keys.allCases })
      void queryClient.invalidateQueries({ queryKey: keys.dashboard })
      allowLeave()
      navigate(`/leads/${created.id}/checks/cibil?flow=new`, { replace: true })
    } catch (e) {
      setSubmitError(e instanceof Error ? e.message : String(e))
      setBusy(false)
    }
  }

  if (step === 'requirement' && requirement) {
    const Form = isProductRequirement(requirement) ? ProductIntakeForm : FinanceRequirementForm
    return (
      <div className="mx-auto flex min-h-full max-w-3xl flex-col px-4 sm:px-6">
        <div className="flex items-center gap-2">
          <div className="flex-1">
            <PageHeader title={t.createLead} subtitle={`${name.trim()} · +91 ${phone}`} />
          </div>
          <Button variant="ghost" size="sm" disabled={busy} onClick={() => setStep('customer')}>
            {t.back}
          </Button>
        </div>
        <div className="flex-1 pb-4">
          <Form
            requirement={requirement}
            customer={{ name: name.trim(), phone }}
            formId={FORM_ID}
            disabled={busy}
            error={submitError}
            onSubmit={submit}
            onDirty={markDirty}
          />
        </div>
        <div className="sticky bottom-16 -mx-4 border-t border-line bg-page/95 px-4 py-3 backdrop-blur md:bottom-0 sm:-mx-6 sm:px-6">
          <Button type="submit" form={FORM_ID} size="lg" block busy={busy}>
            {t.submitLead}
          </Button>
          <p className="mt-2 text-center text-xs text-muted">{t.leadConsentNote}</p>
        </div>
      </div>
    )
  }

  return (
    <div className="mx-auto max-w-3xl px-4 pb-6 sm:px-6">
      <PageHeader title={t.createLead} />
      <form onSubmit={goToRequirement} onChange={markDirty} noValidate className="flex flex-col gap-4">
        <Card className="grid gap-4 p-4 md:grid-cols-2">
          <TextField
            className="md:col-span-2"
            label={t.customerFullName}
            required
            autoComplete="off"
            autoCapitalize="words"
            maxLength={120}
            value={name}
            error={errors.name}
            onChange={(e) => {
              setName(e.target.value)
              setErrors((x) => ({ ...x, name: undefined }))
            }}
          />
          <TextField
            label={t.customerMobile}
            required
            prefix="+91"
            type="tel"
            inputMode="numeric"
            autoComplete="off"
            maxLength={10}
            value={phone}
            error={errors.phone}
            hint={t.customerCanTrack}
            onChange={(e) => {
              setPhone(e.target.value.replace(/\D/g, '').slice(0, 10))
              setErrors((x) => ({ ...x, phone: undefined }))
            }}
          />
          <TextField label={t.cityLabel} autoComplete="off" maxLength={80} value={city} onChange={(e) => setCity(e.target.value)} />
        </Card>

        <h2 className="mt-1 text-base font-extrabold text-navy-dark">{t.clientLookingForTitle}</h2>
        <RequirementSelector
          selected={requirement}
          onChange={(code) => {
            setRequirement(code)
            setErrors((x) => ({ ...x, requirement: undefined }))
            markDirty()
          }}
        />
        {errors.requirement && <Alert>{errors.requirement}</Alert>}
        <Button type="submit" size="lg" block className="md:ml-auto md:w-auto md:px-10">
          {t.continueLabel} →
        </Button>
      </form>
    </div>
  )
}

const groupIcons = { business: Briefcase, personal: UserRound, other: SlidersHorizontal }

/**
 * The grouped requirement picker: each group (Product, Personal Finance, Other) is a
 * collapsible card; the group holding the selection starts open.
 */
function RequirementSelector({ selected, onChange }: { selected: string | null; onChange: (code: string) => void }) {
  const [open, setOpen] = useState<Set<string>>(() => {
    const group = Object.entries(REQUIREMENT_GROUPS).find(([, items]) => selected && items.includes(selected))?.[0]
    return new Set(group ? [group] : [])
  })
  const baseId = useId()
  return (
    <div className="flex flex-col gap-3">
      {(Object.entries(REQUIREMENT_GROUPS) as [keyof typeof REQUIREMENT_GROUPS, string[]][]).map(([group, items]) => {
        const GroupIcon = groupIcons[group]
        const isOpen = open.has(group)
        const panelId = `${baseId}-${group}`
        const chosen = items.find((c) => c === selected)
        return (
          <Card key={group} className="overflow-hidden">
            <button
              type="button"
              aria-expanded={isOpen}
              aria-controls={panelId}
              onClick={() =>
                setOpen((s) => {
                  const next = new Set(s)
                  if (isOpen) next.delete(group)
                  else next.add(group)
                  return next
                })
              }
              className="flex w-full items-center gap-3 px-4 py-3.5 text-left hover:bg-page"
            >
              <GroupIcon className="size-5 text-gold" aria-hidden />
              <span className="flex-1">
                <span className="block text-base font-extrabold">{requirementGroupLabel(group)}</span>
                {!isOpen && chosen && <span className="block text-sm text-muted">{requirementLabel(chosen)}</span>}
              </span>
              <ChevronDown className={clsx('size-5 text-muted transition-transform', isOpen && 'rotate-180')} aria-hidden />
            </button>
            {isOpen && (
              <div id={panelId} role="radiogroup" aria-label={requirementGroupLabel(group)} className="grid gap-1 px-2 pb-2 sm:grid-cols-2">
                {items.map((code) => {
                  const Icon = requirementIcon(code)
                  const checked = selected === code
                  return (
                    <label
                      key={code}
                      className={clsx(
                        'flex cursor-pointer items-center gap-3 rounded-xl px-3 py-2.5 transition-colors',
                        checked ? 'bg-navy-tint' : 'hover:bg-page',
                      )}
                    >
                      <input type="radio" name="requirement" value={code} checked={checked} onChange={() => onChange(code)} className="size-4 accent-navy" />
                      <span className="flex-1 text-[15px]">{requirementLabel(code)}</span>
                      <Icon className="size-5 text-muted" aria-hidden />
                    </label>
                  )
                })}
              </div>
            )}
          </Card>
        )
      })}
    </div>
  )
}
