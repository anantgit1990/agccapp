import { useQueries, useQuery } from '@tanstack/react-query'
import clsx from 'clsx'
import { LineChart, UserRound } from 'lucide-react'
import { createElement, useMemo, useState } from 'react'

import { AmountField } from '@/components/AmountField'
import { Alert, Button, SelectField, Switch, TextArea, TextField } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { groupedAmount, parseAmount } from '@/lib/format'
import { collateralIcon, collateralLabel, purposeLabel, requirementIcon, requirementLabel } from '@/lib/labels'
import type { LookupItem, ProductRate } from '@/lib/types'

import { estimateEmi, featureIcon, featureLabel, PRODUCT_CONTENTS, productSubtitle, productText, purposeIcon, type ProductField, type ProductSection } from './productContent'
import { amountError, DEFAULT_AMOUNT, type RequirementPayload } from './amount'
import { AmountBox, ChoiceGrid, ChoiceTile, SectionTitle } from './shared'

const lookupKeys = {
  businessTypes: ['lookups', 'business-types'] as const,
  configOptions: (category: string) => ['lookups', 'config-options', category] as const,
  productRates: ['lookups', 'product-rates'] as const,
}

/**
 * Branded intake form for a product requirement (port of ProductIntakeScreen). Two layouts:
 * legacy (amount, purpose grid, optional collateral, business details) and declarative
 * sections driven by productContent.ts (LAP, Home Loan, Used Car Refinance).
 */
export function ProductIntakeForm({
  requirement,
  customer,
  formId,
  disabled,
  error,
  onSubmit,
  onDirty,
}: {
  requirement: string
  customer: { name: string; phone: string }
  formId: string
  disabled: boolean
  error?: string
  onSubmit: (payload: RequirementPayload) => void
  onDirty: () => void
}) {
  const content = PRODUCT_CONTENTS[requirement]!
  const sections = content.sections
  const [amount, setAmount] = useState(DEFAULT_AMOUNT)
  const [notes, setNotes] = useState('')
  const [localError, setLocalError] = useState<string>()
  const [showErrors, setShowErrors] = useState(false)

  // Legacy layout.
  const [purpose, setPurpose] = useState<string | null>(null)
  const [collateral, setCollateral] = useState<string | null>(null)
  const [businessType, setBusinessType] = useState('')
  const [vintage, setVintage] = useState('')
  const [turnover, setTurnover] = useState('')

  // Declarative layout: every value is text (numbers keep their grouping until submit).
  const fieldByKey = useMemo(() => new Map((sections ?? []).flatMap((s) => s.fields.map((f) => [f.key, f] as const))), [sections])
  const [values, setValues] = useState<Record<string, string>>(() => {
    const prefill: Record<string, string> = {}
    for (const f of fieldByKey.values()) {
      if (f.prefillKey === 'full_name') prefill[f.key] = customer.name
      if (f.prefillKey === 'phone') prefill[f.key] = customer.phone
    }
    return prefill
  })
  const [optionalOn, setOptionalOn] = useState<Set<string>>(new Set())

  const categories = useMemo(() => [...new Set([...fieldByKey.values()].filter((f) => f.kind === 'config' && f.category).map((f) => f.category!))], [fieldByKey])
  const optionQueries = useQueries({
    queries: categories.map((category) => ({
      queryKey: lookupKeys.configOptions(category),
      queryFn: ({ signal }: { signal: AbortSignal }) => api.get<LookupItem[]>('/api/lookups/config-options', { category }, signal),
      staleTime: 5 * 60_000,
    })),
  })
  const options = Object.fromEntries(categories.map((c, i) => [c, optionQueries[i]?.data?.map((o) => o.name) ?? []]))
  const optionsLoading = optionQueries.some((q) => q.isPending)
  const optionsError = optionQueries.some((q) => q.isError)

  const needsRates = [...fieldByKey.values()].some((f) => f.kind === 'emi')
  const rates = useQuery({
    queryKey: lookupKeys.productRates,
    queryFn: ({ signal }) => api.get<ProductRate[]>('/api/lookups/product-rates', undefined, signal),
    enabled: needsRates,
    staleTime: 5 * 60_000,
  })
  const rate = rates.data?.find((r) => r.requirement === requirement)?.annual_rate_pct

  const businessTypes = useQuery({
    queryKey: lookupKeys.businessTypes,
    queryFn: ({ signal }) => api.get<LookupItem[]>('/api/lookups/business-types', undefined, signal),
    enabled: !sections && !!content.showBusinessType,
    staleTime: 5 * 60_000,
  })

  const setValue = (key: string, value: string) => {
    setValues((v) => ({ ...v, [key]: value }))
    setLocalError(undefined)
    onDirty()
  }

  const sectionEnabled = (sec: ProductSection) => !sec.optional || optionalOn.has(sec.titleKey)

  // Visible when the dependency holds an expected value and is itself visible, so a chain
  // (occupation → self-employed category → applicant type) hides cleanly.
  const fieldVisible = (f: ProductField): boolean => {
    if (!f.dependsOnKey) return true
    const parent = fieldByKey.get(f.dependsOnKey)
    if (parent && !fieldVisible(parent)) return false
    const value = values[f.dependsOnKey]
    if (f.dependsOnExcludedValues?.length) return !!value && !f.dependsOnExcludedValues.includes(value)
    return !!value && (f.dependsOnValues ?? []).includes(value)
  }

  const missing = (f: ProductField): boolean => {
    if (f.required === false) return false
    const v = values[f.key]?.trim() ?? ''
    if (f.kind === 'number') return parseAmount(v) == null
    if (f.kind === 'grid' || f.kind === 'config' || f.kind === 'text') return !v
    return false
  }

  const activeFields = () => (sections ?? []).filter(sectionEnabled).flatMap((s) => s.fields.filter(fieldVisible))

  const submit = (e: React.FormEvent) => {
    e.preventDefault()
    if (amountError(amount)) return // Shown under the amount box.
    if (sections) {
      if (activeFields().some(missing)) {
        setShowErrors(true)
        setLocalError(t.completeHighlighted)
        return
      }
      const details: Record<string, string | number> = {}
      let collateralType: string | null = null
      let businessVintage: string | null = null
      let annualTurnover: number | null = null
      for (const f of activeFields()) {
        if (f.kind === 'amount' || f.kind === 'emi' || f.kind === 'profileSummary') continue
        const raw = values[f.key]?.trim() ?? ''
        if (f.key === 'property_type') collateralType = raw || null
        else if (f.key === 'business_vintage') businessVintage = raw || null
        else if (f.key === 'annual_turnover') annualTurnover = parseAmount(raw)
        else {
          const value = f.kind === 'number' ? parseAmount(raw) : raw || null
          if (value != null) details[f.detailKey ?? f.key] = value
        }
      }
      onSubmit({
        requirement,
        amount: parseAmount(amount),
        collateral_type: collateralType,
        business_vintage: businessVintage,
        annual_turnover: annualTurnover,
        details: Object.keys(details).length ? details : null,
        notes: content.showNotes ? notes.trim() : '',
      })
      return
    }
    const legacyError = !purpose
      ? t.selectPurpose
      : content.collateralTypes?.length && !collateral
        ? t.selectCollateral
        : content.showBusinessType && !businessType
          ? t.selectBusinessType
          : undefined
    if (legacyError) return setLocalError(legacyError)
    onSubmit({
      requirement,
      amount: parseAmount(amount),
      purpose,
      collateral_type: content.collateralTypes?.length ? collateral : null,
      business_type: content.showBusinessType ? businessType : null,
      business_vintage: content.showBusinessDetails && vintage.trim() ? vintage.trim() : null,
      annual_turnover: content.showBusinessDetails ? parseAmount(turnover) : null,
      notes: content.showNotes ? notes.trim() : '',
    })
  }

  const amountInSections = !!sections?.some((s) => s.fields.some((f) => f.kind === 'amount'))
  let index = 0
  const amountBox = (
    <AmountBox
      label={t.productLoanAmount}
      value={amount}
      disabled={disabled}
      onChange={(v) => {
        setAmount(v)
        onDirty()
      }}
    />
  )

  const renderField = (f: ProductField) => {
    const label = productText(f.labelKey)
    const hint = f.hintKey ? productText(f.hintKey) : undefined
    const fieldError = showErrors && missing(f) ? t.requiredField : undefined
    switch (f.kind) {
      case 'amount':
        return amountBox
      case 'grid': {
        const isPurpose = f.gridLabels === 'purpose'
        return (
          <div>
            <ChoiceGrid label={productText(f.labelKey) || t.selectOption} columns={isPurpose ? 3 : 4}>
              {(f.gridCodes ?? []).map((c) => (
                <ChoiceTile
                  key={c}
                  layout="tile"
                  icon={isPurpose ? purposeIcon(c) : collateralIcon(c)}
                  label={isPurpose ? purposeLabel(c) : collateralLabel(c)}
                  selected={values[f.key] === c}
                  disabled={disabled}
                  onSelect={() => setValue(f.key, c)}
                />
              ))}
            </ChoiceGrid>
            {fieldError && <p className="mt-1.5 text-[13px] text-danger">{t.selectOption}</p>}
          </div>
        )
      }
      case 'config': {
        const list = options[f.category!] ?? []
        if (optionsLoading) return <div className="h-11 animate-pulse rounded-xl bg-line/60" aria-label={t.loading} />
        if (f.display === 'cards') {
          return (
            <div>
              <ChoiceGrid label={label} columns={3}>
                {list.map((o) => (
                  <ChoiceTile key={o} icon={UserRound} label={o} selected={values[f.key] === o} disabled={disabled} onSelect={() => setValue(f.key, o)} />
                ))}
              </ChoiceGrid>
              {fieldError && <p className="mt-1.5 text-[13px] text-danger">{t.selectOption}</p>}
            </div>
          )
        }
        return (
          <SelectField
            label={label}
            placeholder={hint}
            required={f.required !== false}
            error={fieldError}
            disabled={disabled}
            value={values[f.key] ?? ''}
            options={list.map((o) => ({ value: o, label: o }))}
            onChange={(e) => setValue(f.key, e.target.value)}
          />
        )
      }
      case 'number':
        return (
          <AmountField label={label} placeholder={hint} required={f.required !== false} error={fieldError} disabled={disabled} value={values[f.key] ?? ''} onChange={(v) => setValue(f.key, v)} />
        )
      case 'text':
        return (
          <TextField
            label={label}
            placeholder={hint}
            required={f.required !== false}
            error={fieldError}
            disabled={disabled}
            inputMode={f.numeric ? 'numeric' : undefined}
            type={f.prefillKey === 'email' ? 'email' : 'text'}
            maxLength={f.numeric ? 10 : 200}
            value={values[f.key] ?? ''}
            onChange={(e) => setValue(f.key, f.numeric ? e.target.value.replace(/\D/g, '') : e.target.value)}
          />
        )
      case 'emi': {
        const emi = rate == null ? null : estimateEmi(parseAmount(amount) ?? 0, values[f.tenureKey!], rate)
        return (
          <div className="rounded-xl border border-line bg-info-bg/50 px-3.5 py-3" aria-live="polite">
            <p className="text-xs text-muted">{label}</p>
            <p className="mt-1 text-lg font-extrabold text-navy-dark">{emi == null ? '—' : `₹ ${groupedAmount(emi)} / mo`}</p>
          </div>
        )
      }
      case 'profileSummary':
        return (
          <div className="flex items-start gap-3 rounded-xl border border-line bg-white p-3.5">
            <span className="flex size-9 shrink-0 items-center justify-center rounded-full bg-info-bg text-navy">
              <UserRound className="size-5" aria-hidden />
            </span>
            <div>
              <p className="font-extrabold text-navy-dark">{label}</p>
              <p className="font-semibold">{customer.name}</p>
              <p className="text-xs text-muted">+91 {customer.phone}</p>
              <p className="mt-1 text-xs text-muted">{t.personalDetailsNote}</p>
            </div>
          </div>
        )
    }
  }

  const shownError = localError ?? error

  return (
    <form id={formId} onSubmit={submit} noValidate className="flex flex-col">
      {/* Product banner */}
      <div className="relative overflow-hidden rounded-2xl border border-line bg-white p-4">
        <div className="pointer-events-none absolute inset-y-0 right-0 flex w-32 items-center justify-end bg-gradient-to-r from-transparent to-info-bg pr-4" aria-hidden>
          <LineChart className="size-14 text-info/35" />
        </div>
        <div className="relative flex items-center gap-3.5 pr-20">
          <span className="flex size-12 shrink-0 items-center justify-center rounded-full bg-info text-white">
            {createElement(requirementIcon(requirement), { className: 'size-6', 'aria-hidden': true })}
          </span>
          <div>
            <h2 className="text-[19px] font-extrabold text-navy-dark">{requirementLabel(requirement)}</h2>
            <p className="text-[13px] text-muted">{productSubtitle(requirement)}</p>
          </div>
        </div>
      </div>
      <ul className="mt-3.5 grid grid-cols-4 gap-2">
        {content.features.map((key) => {
          const Icon = featureIcon(key)
          return (
            <li key={key} className="flex flex-col items-center gap-1.5 text-center">
              <span className="flex size-10 items-center justify-center rounded-full bg-info-bg text-navy">
                <Icon className="size-5" aria-hidden />
              </span>
              <span className="text-[11px] leading-tight font-semibold text-navy">{featureLabel(key)}</span>
            </li>
          )
        })}
      </ul>

      {!amountInSections && (
        <>
          <SectionTitle index={++index} title={t.productLoanAmount} />
          {amountBox}
        </>
      )}

      {sections ? (
        <>
          {optionsError && (
            <button type="button" className="mt-4 text-left text-[13px] text-danger underline" onClick={() => optionQueries.forEach((q) => q.isError && q.refetch())}>
              {t.couldNotLoadBusinessTypes}
            </button>
          )}
          {sections.map((sec) => {
            const enabled = sectionEnabled(sec)
            const visible = enabled ? sec.fields.filter(fieldVisible) : []
            return (
              <fieldset key={sec.titleKey} className="min-w-0">
                <legend className="contents">
                  <SectionTitle index={++index} title={productText(sec.titleKey)} subtitle={sec.subtitleKey ? productText(sec.subtitleKey) : undefined} />
                </legend>
                {sec.optional && (
                  <div className="mb-3">
                    <Switch
                      checked={enabled}
                      disabled={disabled}
                      label={t.coApplicantAdd}
                      onChange={(on) => {
                        setOptionalOn((s) => {
                          const next = new Set(s)
                          if (on) next.add(sec.titleKey)
                          else next.delete(sec.titleKey)
                          return next
                        })
                        setLocalError(undefined)
                      }}
                    />
                  </div>
                )}
                <div className={clsx('grid gap-3.5', visible.length > 1 && 'md:grid-cols-2')}>
                  {visible.map((f) => (
                    <div key={f.key} className={clsx((f.kind === 'grid' || f.kind === 'amount' || f.display === 'cards' || f.kind === 'profileSummary') && 'md:col-span-2')}>
                      {renderField(f)}
                    </div>
                  ))}
                </div>
              </fieldset>
            )
          })}
        </>
      ) : (
        <>
          <SectionTitle index={++index} title={t.productLoanPurpose} />
          <ChoiceGrid label={t.productLoanPurpose} columns={2}>
            {(content.purposes ?? []).map((p) => (
              <ChoiceTile
                key={p}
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
          {!!content.collateralTypes?.length && (
            <>
              <SectionTitle index={++index} title={t.collateralTypeTitle} subtitle={t.collateralTypeSubtitle} />
              <ChoiceGrid label={t.collateralTypeTitle} columns={4}>
                {content.collateralTypes.map((c) => (
                  <ChoiceTile
                    key={c}
                    layout="tile"
                    icon={collateralIcon(c)}
                    label={collateralLabel(c)}
                    selected={collateral === c}
                    disabled={disabled}
                    onSelect={() => {
                      setCollateral(c)
                      setLocalError(undefined)
                      onDirty()
                    }}
                  />
                ))}
              </ChoiceGrid>
            </>
          )}
          {content.showBusinessType && (
            <>
              <SectionTitle
                index={++index}
                title={content.showBusinessDetails ? t.businessDetailsTitle : t.businessTypeLabel}
                subtitle={content.showBusinessDetails ? t.businessDetailsSubtitle : undefined}
              />
              <div className="grid gap-3.5 md:grid-cols-2">
                <div className="md:col-span-2">
                  {businessTypes.isPending ? (
                    <div className="h-11 animate-pulse rounded-xl bg-line/60" aria-label={t.loading} />
                  ) : (
                    <SelectField
                      label={t.cfgSelectType}
                      required
                      disabled={disabled}
                      value={businessType}
                      options={(businessTypes.data ?? []).map((b) => ({ value: b.name, label: b.name }))}
                      onChange={(e) => {
                        setBusinessType(e.target.value)
                        setLocalError(undefined)
                        onDirty()
                      }}
                    />
                  )}
                  {businessTypes.isError && (
                    <Button variant="ghost" size="sm" className="mt-1 text-danger" onClick={() => businessTypes.refetch()}>
                      {t.couldNotLoadBusinessTypes}
                    </Button>
                  )}
                </div>
                {content.showBusinessDetails && (
                  <>
                    <TextField
                      label={t.businessVintageLabel}
                      placeholder={t.businessVintageHint}
                      maxLength={100}
                      disabled={disabled}
                      value={vintage}
                      onChange={(e) => {
                        setVintage(e.target.value)
                        onDirty()
                      }}
                    />
                    <AmountField
                      label={t.annualTurnoverLabel}
                      placeholder={t.annualTurnoverHint}
                      disabled={disabled}
                      value={turnover}
                      onChange={(v) => {
                        setTurnover(v)
                        onDirty()
                      }}
                    />
                  </>
                )}
              </div>
            </>
          )}
        </>
      )}

      {content.showNotes && (
        <>
          <SectionTitle index={++index} title={t.additionalInfoTitle} subtitle={t.additionalInfoSubtitle} />
          <TextArea
            aria-label={t.additionalInfoTitle}
            placeholder={t.additionalInfoHint}
            rows={3}
            maxLength={500}
            disabled={disabled}
            value={notes}
            onChange={(e) => {
              setNotes(e.target.value)
              onDirty()
            }}
          />
        </>
      )}

      {shownError && (
        <div className="mt-3">
          <Alert>{shownError}</Alert>
        </div>
      )}
    </form>
  )
}
