/** Small, accessible building blocks in the AGCC style. */
import clsx from 'clsx'
import { AlertCircle, CloudOff, LoaderCircle } from 'lucide-react'
import {
  forwardRef,
  useId,
  type ButtonHTMLAttributes,
  type InputHTMLAttributes,
  type ReactNode,
  type SelectHTMLAttributes,
  type TextareaHTMLAttributes,
} from 'react'

import { t } from '@/i18n'

// ---- buttons ----

type ButtonVariant = 'primary' | 'gold' | 'outline' | 'ghost' | 'danger' | 'success'

const buttonStyles: Record<ButtonVariant, string> = {
  primary: 'bg-navy text-white hover:bg-navy-light disabled:bg-navy/50',
  gold: 'bg-gold text-navy-dark font-bold hover:brightness-105 disabled:opacity-60',
  outline: 'border border-line bg-white text-navy hover:bg-page disabled:text-muted',
  ghost: 'text-navy hover:bg-navy/5 disabled:text-muted',
  danger: 'bg-danger text-white hover:brightness-110 disabled:opacity-60',
  success: 'bg-success text-white hover:brightness-110 disabled:opacity-60',
}

export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant
  size?: 'sm' | 'md' | 'lg'
  busy?: boolean
  icon?: ReactNode
  block?: boolean
}

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = 'primary', size = 'md', busy = false, icon, block, className, children, disabled, type = 'button', ...rest },
  ref,
) {
  return (
    <button
      ref={ref}
      type={type}
      disabled={disabled || busy}
      aria-busy={busy || undefined}
      className={clsx(
        'inline-flex items-center justify-center gap-2 rounded-xl font-semibold transition-colors',
        'disabled:cursor-not-allowed',
        size === 'sm' && 'h-9 px-3 text-sm',
        size === 'md' && 'h-11 px-4 text-[15px]',
        size === 'lg' && 'h-12 px-5 text-[15.5px]',
        block && 'w-full',
        buttonStyles[variant],
        className,
      )}
      {...rest}
    >
      {busy ? <LoaderCircle className="size-5 animate-spin" aria-hidden /> : icon}
      {children}
    </button>
  )
})

export function IconButton({
  label,
  className,
  children,
  ...rest
}: ButtonHTMLAttributes<HTMLButtonElement> & { label: string }) {
  return (
    <button
      type="button"
      aria-label={label}
      title={label}
      className={clsx(
        'inline-flex size-10 items-center justify-center rounded-full text-navy transition-colors hover:bg-navy/5 disabled:text-muted',
        className,
      )}
      {...rest}
    >
      {children}
    </button>
  )
}

// ---- surfaces ----

export function Card({ className, children, as: As = 'div' }: { className?: string; children: ReactNode; as?: 'div' | 'section' | 'article' }) {
  return <As className={clsx('rounded-2xl border border-line bg-white', className)}>{children}</As>
}

export function SectionHeader({ title, trailing, id }: { title: string; trailing?: ReactNode; id?: string }) {
  return (
    <div className="mt-6 mb-3 flex items-center gap-3 px-0.5">
      <h2 id={id} className="flex-1 text-base font-bold text-navy-dark">
        {title}
      </h2>
      {trailing}
    </div>
  )
}

export function InfoRow({ label, value }: { label: string; value: ReactNode }) {
  return (
    <div className="flex items-start gap-4 py-1.5 text-sm">
      <dt className="flex-[4] text-muted">{label}</dt>
      <dd className="flex-[5] text-right font-semibold break-words">{value}</dd>
    </div>
  )
}

// ---- status ----

export type PillTone = 'success' | 'warning' | 'danger' | 'info' | 'neutral' | 'gold'

const pillStyles: Record<PillTone, string> = {
  success: 'bg-success-bg text-success',
  warning: 'bg-warning-bg text-warning',
  danger: 'bg-danger-bg text-danger',
  info: 'bg-info-bg text-info',
  neutral: 'bg-neutral-bg text-muted',
  gold: 'bg-gold-light text-gold-dark',
}

export const pillText: Record<PillTone, string> = {
  success: 'text-success',
  warning: 'text-warning',
  danger: 'text-danger',
  info: 'text-info',
  neutral: 'text-muted',
  gold: 'text-gold-dark',
}

export function Pill({ tone, children, icon, className }: { tone: PillTone; children: ReactNode; icon?: ReactNode; className?: string }) {
  return (
    <span
      className={clsx(
        'inline-flex max-w-full items-center gap-1 rounded-full px-2.5 py-1 text-xs leading-tight font-bold',
        pillStyles[tone],
        className,
      )}
    >
      {icon}
      <span className="text-center">{children}</span>
    </span>
  )
}

export function Spinner({ className, label }: { className?: string; label?: string }) {
  return (
    <span role="status" className={clsx('inline-flex items-center gap-2 text-muted', className)}>
      <LoaderCircle className="size-6 animate-spin text-navy" aria-hidden />
      <span className="sr-only">{label ?? t.loading}</span>
    </span>
  )
}

export function PageSpinner() {
  return (
    <div className="flex min-h-[40vh] items-center justify-center">
      <Spinner />
    </div>
  )
}

export function EmptyState({ icon, message, action }: { icon: ReactNode; message: string; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-center px-4 py-8 text-center">
      <div className="text-black/25 [&_svg]:size-10">{icon}</div>
      <p className="mt-2 text-muted">{message}</p>
      {action && <div className="mt-3">{action}</div>}
    </div>
  )
}

export function ErrorState({ error, onRetry }: { error: unknown; onRetry?: () => void }) {
  return (
    <div role="alert" className="flex flex-col items-center px-6 py-10 text-center">
      <CloudOff className="size-11 text-black/40" aria-hidden />
      <p className="mt-3 max-w-md">{errorText(error)}</p>
      {onRetry && (
        <Button variant="outline" className="mt-4" onClick={onRetry}>
          {t.tryAgain}
        </Button>
      )}
    </div>
  )
}

export function Alert({ tone = 'danger', children }: { tone?: 'danger' | 'info' | 'warning' | 'success'; children: ReactNode }) {
  return (
    <div
      role={tone === 'danger' ? 'alert' : 'status'}
      className={clsx(
        'flex items-start gap-2 rounded-xl px-3 py-2.5 text-sm',
        tone === 'danger' && 'bg-danger-bg text-danger',
        tone === 'info' && 'bg-info-bg text-info',
        tone === 'warning' && 'bg-warning-bg text-warning',
        tone === 'success' && 'bg-success-bg text-success',
      )}
    >
      <AlertCircle className="mt-0.5 size-4 shrink-0" aria-hidden />
      <div>{children}</div>
    </div>
  )
}

export function errorText(error: unknown): string {
  if (error instanceof Error && error.message) return error.message
  return 'Something went wrong. Please try again.'
}

export function Avatar({ name, size = 44 }: { name: string; size?: number }) {
  const parts = name.trim().split(/\s+/).filter(Boolean)
  const initials = parts.length === 0 ? '?' : ((parts[0]?.[0] ?? '') + (parts.length > 1 ? (parts.at(-1)?.[0] ?? '') : '')).toUpperCase()
  return (
    <span
      aria-hidden
      className="inline-flex shrink-0 items-center justify-center rounded-full bg-gold-light font-extrabold text-navy-dark"
      style={{ width: size, height: size, fontSize: size * 0.37 }}
    >
      {initials}
    </span>
  )
}

/** Half-circle gauge, as on the mobile app's readiness and CIBIL screens. */
export function ScoreGauge({ score, min = 0, max = 100, size = 200, color }: { score: number; min?: number; max?: number; size?: number; color?: string }) {
  const fraction = Math.min(1, Math.max(0, (score - min) / (max - min)))
  const stroke = size * 0.075
  const r = (size - stroke) / 2
  const cy = size / 2
  const arc = Math.PI * r
  const tone = color ?? (score >= 70 ? 'var(--color-success)' : score >= 50 ? 'var(--color-warning)' : 'var(--color-danger)')
  return (
    <figure className="relative" style={{ width: size, height: size * 0.6 }} aria-label={`Score ${score} out of ${max}`}>
      <svg width={size} height={size * 0.6} viewBox={`0 0 ${size} ${size * 0.6}`} aria-hidden>
        <path d={`M ${stroke / 2} ${cy} A ${r} ${r} 0 0 1 ${size - stroke / 2} ${cy}`} fill="none" stroke="var(--color-line)" strokeWidth={stroke} strokeLinecap="round" />
        <path
          d={`M ${stroke / 2} ${cy} A ${r} ${r} 0 0 1 ${size - stroke / 2} ${cy}`}
          fill="none"
          stroke={tone}
          strokeWidth={stroke}
          strokeLinecap="round"
          strokeDasharray={`${arc * fraction} ${arc}`}
        />
      </svg>
      <figcaption className="absolute inset-x-0 text-center" style={{ top: size * 0.25 }}>
        <span className="font-extrabold text-navy-dark" style={{ fontSize: size * 0.2 }}>
          {score}
        </span>
        <span className="font-semibold text-muted" style={{ fontSize: size * 0.08 }}>
          /{max}
        </span>
      </figcaption>
    </figure>
  )
}

export function ProgressBar({ value, tone = 'navy', label }: { value: number; tone?: 'navy' | 'success' | 'gold'; label?: string }) {
  const pct = Math.round(Math.min(1, Math.max(0, value)) * 100)
  return (
    <div
      role="progressbar"
      aria-valuenow={pct}
      aria-valuemin={0}
      aria-valuemax={100}
      aria-label={label}
      className="h-2 w-full overflow-hidden rounded-full bg-line"
    >
      <div
        className={clsx('h-full rounded-full transition-[width]', tone === 'navy' && 'bg-navy', tone === 'success' && 'bg-success', tone === 'gold' && 'bg-gold')}
        style={{ width: `${pct}%` }}
      />
    </div>
  )
}

// ---- form fields ----

interface FieldShellProps {
  label?: string
  hint?: string
  error?: string
  required?: boolean
  children: (ids: { id: string; describedBy?: string }) => ReactNode
  className?: string
}

export function FieldShell({ label, hint, error, required, children, className }: FieldShellProps) {
  const id = useId()
  const hintId = hint ? `${id}-hint` : undefined
  const errorId = error ? `${id}-error` : undefined
  const describedBy = [errorId, hintId].filter(Boolean).join(' ') || undefined
  return (
    <div className={clsx('flex flex-col gap-1.5', className)}>
      {label && (
        <label htmlFor={id} className="text-sm font-semibold text-navy-dark">
          {label}
          {required && <span className="text-danger" aria-hidden> *</span>}
        </label>
      )}
      {children({ id, describedBy })}
      {error ? (
        <p id={errorId} className="text-[13px] text-danger">
          {error}
        </p>
      ) : (
        hint && (
          <p id={hintId} className="text-[13px] text-muted">
            {hint}
          </p>
        )
      )}
    </div>
  )
}

export const inputClass = (error?: string) =>
  clsx(
    'w-full rounded-xl border bg-white px-3.5 text-[15px] text-navy-dark placeholder:text-muted/70 transition-colors',
    'focus:border-navy focus:ring-1 focus:ring-navy focus:outline-none disabled:bg-page disabled:text-muted',
    error ? 'border-danger' : 'border-line',
  )

type InputProps = InputHTMLAttributes<HTMLInputElement> & { label?: string; hint?: string; error?: string; prefix?: string }

export const TextField = forwardRef<HTMLInputElement, InputProps>(function TextField(
  { label, hint, error, required, prefix, className, ...rest },
  ref,
) {
  return (
    <FieldShell label={label} hint={hint} error={error} required={required} className={className}>
      {({ id, describedBy }) => (
        <div className="relative">
          {prefix && <span className="pointer-events-none absolute inset-y-0 left-3.5 flex items-center text-[15px] text-muted">{prefix}</span>}
          <input
            ref={ref}
            id={id}
            aria-invalid={!!error || undefined}
            aria-describedby={describedBy}
            aria-required={required || undefined}
            className={clsx(inputClass(error), 'h-11', prefix && 'pl-12')}
            {...rest}
          />
        </div>
      )}
    </FieldShell>
  )
})

type TextAreaProps = TextareaHTMLAttributes<HTMLTextAreaElement> & { label?: string; hint?: string; error?: string }

export const TextArea = forwardRef<HTMLTextAreaElement, TextAreaProps>(function TextArea(
  { label, hint, error, required, className, rows = 3, ...rest },
  ref,
) {
  return (
    <FieldShell label={label} hint={hint} error={error} required={required} className={className}>
      {({ id, describedBy }) => (
        <textarea
          ref={ref}
          id={id}
          rows={rows}
          aria-invalid={!!error || undefined}
          aria-describedby={describedBy}
          className={clsx(inputClass(error), 'py-2.5')}
          {...rest}
        />
      )}
    </FieldShell>
  )
})

type SelectProps = SelectHTMLAttributes<HTMLSelectElement> & {
  label?: string
  hint?: string
  error?: string
  placeholder?: string
  options: { value: string; label: string }[]
}

export const SelectField = forwardRef<HTMLSelectElement, SelectProps>(function SelectField(
  { label, hint, error, required, placeholder, options, className, value, ...rest },
  ref,
) {
  return (
    <FieldShell label={label} hint={hint} error={error} required={required} className={className}>
      {({ id, describedBy }) => (
        <select
          ref={ref}
          id={id}
          value={value ?? ''}
          aria-invalid={!!error || undefined}
          aria-describedby={describedBy}
          className={clsx(inputClass(error), 'h-11 appearance-none bg-[length:16px] bg-[right_12px_center] bg-no-repeat pr-9', !value && 'text-muted/80')}
          style={{
            backgroundImage:
              "url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%235f6b7a' stroke-width='2'%3E%3Cpath d='m6 9 6 6 6-6'/%3E%3C/svg%3E\")",
          }}
          {...rest}
        >
          <option value="" disabled={required}>
            {placeholder ?? t.selectOption}
          </option>
          {options.map((o) => (
            <option key={o.value} value={o.value} className="text-navy-dark">
              {o.label}
            </option>
          ))}
        </select>
      )}
    </FieldShell>
  )
})

export function Checkbox({ checked, onChange, label, description, disabled }: { checked: boolean; onChange: (v: boolean) => void; label: ReactNode; description?: ReactNode; disabled?: boolean }) {
  const id = useId()
  return (
    <div className="flex items-start gap-3">
      <input
        id={id}
        type="checkbox"
        checked={checked}
        disabled={disabled}
        onChange={(e) => onChange(e.target.checked)}
        className="mt-0.5 size-5 shrink-0 accent-navy"
      />
      <label htmlFor={id} className="text-sm">
        <span className="font-semibold">{label}</span>
        {description && <span className="mt-0.5 block text-muted">{description}</span>}
      </label>
    </div>
  )
}

export function Switch({ checked, onChange, label, disabled }: { checked: boolean; onChange: (v: boolean) => void; label: string; disabled?: boolean }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={label}
      disabled={disabled}
      onClick={() => onChange(!checked)}
      className={clsx(
        'relative inline-flex h-6 w-11 shrink-0 items-center rounded-full transition-colors disabled:opacity-50',
        checked ? 'bg-navy' : 'bg-line',
      )}
    >
      <span className={clsx('inline-block size-5 rounded-full bg-white shadow transition-transform', checked ? 'translate-x-5.5' : 'translate-x-0.5')} />
    </button>
  )
}
