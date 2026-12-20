import clsx from 'clsx'
import { CheckCircle2, type LucideIcon } from 'lucide-react'
import { useId } from 'react'

import { formatAmountInput, groupedAmount, inrCompact, parseAmount } from '@/lib/format'

import { amountError, MAX_AMOUNT, MIN_AMOUNT } from './amount'

// Logarithmic slider so both ₹1 lakh and ₹10 crore are easy to reach.
const toSlider = (amount: number) =>
  Math.log(Math.min(Math.max(amount, MIN_AMOUNT), MAX_AMOUNT) / MIN_AMOUNT) / Math.log(MAX_AMOUNT / MIN_AMOUNT)

function fromSlider(v: number) {
  const raw = MIN_AMOUNT * Math.pow(MAX_AMOUNT / MIN_AMOUNT, v)
  const step = raw >= 1e7 ? 1_000_000 : raw >= 1e6 ? 100_000 : 50_000
  return Math.round(raw / step) * step
}

/** The big ₹ amount box with its compact reading and a logarithmic slider. */
export function AmountBox({ value, onChange, disabled, label }: { value: string; onChange: (v: string) => void; disabled?: boolean; label: string }) {
  const id = useId()
  const amount = parseAmount(value) ?? MIN_AMOUNT
  const error = amountError(value)
  return (
    <div className="flex flex-col">
      <label htmlFor={id} className="sr-only">
        {label}
      </label>
      <div className={clsx('flex items-center rounded-2xl border bg-white px-4 focus-within:border-navy focus-within:ring-1 focus-within:ring-navy', error ? 'border-danger' : 'border-line')}>
        <span className="text-[28px] font-extrabold text-navy-dark" aria-hidden>
          ₹
        </span>
        <input
          id={id}
          inputMode="numeric"
          autoComplete="off"
          value={value}
          disabled={disabled}
          aria-invalid={!!error || undefined}
          aria-describedby={`${id}-compact`}
          onChange={(e) => onChange(formatAmountInput(e.target.value, 10))}
          className="min-w-0 flex-1 bg-transparent py-3.5 pl-2 text-[28px] font-extrabold text-navy-dark tabular-nums outline-none"
        />
      </div>
      <p id={`${id}-compact`} className="mt-2 px-1 text-[13px] font-semibold text-muted">
        {inrCompact(amount)}
      </p>
      <input
        type="range"
        min={0}
        max={1}
        step={0.001}
        value={toSlider(amount)}
        disabled={disabled}
        aria-label={label}
        aria-valuetext={inrCompact(amount)}
        onChange={(e) => onChange(groupedAmount(fromSlider(Number(e.target.value))))}
        className="mt-2 w-full accent-gold"
      />
      <div className="mt-1 flex justify-between px-1 text-xs text-muted">
        <span>{inrCompact(MIN_AMOUNT)}</span>
        <span>{inrCompact(MAX_AMOUNT)}</span>
      </div>
      {error && <p className="mt-1.5 px-1 text-[13px] text-danger">{error}</p>}
    </div>
  )
}

export function SectionTitle({ index, title, subtitle }: { index?: number; title: string; subtitle?: string }) {
  return (
    <div className="mt-6 mb-2.5">
      <h2 className="text-[17px] font-extrabold text-navy-dark">
        {index != null && `${index}. `}
        {title}
      </h2>
      {subtitle && <p className="mt-0.5 text-[13px] text-muted">{subtitle}</p>}
    </div>
  )
}

/** A selectable tile (radio semantics). `layout` row: icon + label + check; tile: icon above label. */
export function ChoiceTile({
  icon: Icon,
  label,
  selected,
  onSelect,
  layout = 'row',
  tone = 'info',
  disabled,
}: {
  icon: LucideIcon
  label: string
  selected: boolean
  onSelect: () => void
  layout?: 'row' | 'tile'
  tone?: 'info' | 'gold'
  disabled?: boolean
}) {
  return (
    <button
      type="button"
      role="radio"
      aria-checked={selected}
      disabled={disabled}
      onClick={onSelect}
      className={clsx(
        'rounded-xl border bg-white text-left transition-colors disabled:opacity-60',
        selected
          ? tone === 'gold'
            ? 'border-gold bg-gold-light ring-1 ring-gold'
            : 'border-info bg-info-bg ring-1 ring-info'
          : 'border-line hover:border-navy/30 hover:bg-page',
        layout === 'row' ? 'flex items-center gap-2.5 px-3 py-3.5' : 'flex min-h-22 flex-col items-center justify-center gap-2 p-2.5 text-center',
      )}
    >
      <Icon className={clsx('shrink-0', layout === 'row' ? 'size-5' : 'size-6', selected && tone === 'info' ? 'text-info' : 'text-navy')} aria-hidden />
      <span className={clsx('font-semibold', layout === 'row' ? 'flex-1 text-[13px]' : 'text-xs leading-tight')}>{label}</span>
      {layout === 'row' && selected && <CheckCircle2 className="size-5 shrink-0 text-info" aria-hidden />}
    </button>
  )
}

/** A responsive radiogroup grid of ChoiceTiles. */
export function ChoiceGrid({ label, columns, children }: { label: string; columns: 2 | 3 | 4; children: React.ReactNode }) {
  return (
    <div
      role="radiogroup"
      aria-label={label}
      className={clsx('grid gap-2.5', columns === 2 ? 'grid-cols-1 sm:grid-cols-2' : columns === 3 ? 'grid-cols-2 sm:grid-cols-3' : 'grid-cols-2 sm:grid-cols-4')}
    >
      {children}
    </div>
  )
}
