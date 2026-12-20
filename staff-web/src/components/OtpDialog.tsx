import clsx from 'clsx'
import { useEffect, useRef, useState } from 'react'
import { toast } from 'sonner'

import { t } from '@/i18n'

import { Dialog } from './Dialog'
import { Alert, Button } from './ui'

interface Props<T> {
  open: boolean
  onOpenChange: (open: boolean) => void
  destination: string
  note?: string
  resendSeconds?: number
  onVerify: (code: string) => Promise<T>
  onResend: () => Promise<void>
  onVerified: (result: T) => void
}

/**
 * Asks for the 6-digit OTP the customer received (port of showOtpSheet). The customer reads
 * it out only if they agree: that is their consent. Verifies on the sixth digit.
 */
export function OtpDialog<T>({ open, onOpenChange, destination, note, resendSeconds = 30, onVerify, onResend, onVerified }: Props<T>) {
  const [busy, setBusy] = useState(false)
  return (
    <Dialog open={open} onOpenChange={(o) => !busy && onOpenChange(o)} title={t.otpTitle} description={t.otpSentTo(destination)}>
      {/* Mounted only while open, so every opening starts with an empty code and a fresh timer. */}
      {open && <OtpBody note={note} resendSeconds={resendSeconds} onVerify={onVerify} onResend={onResend} onVerified={onVerified} onBusyChange={setBusy} />}
    </Dialog>
  )
}

function OtpBody<T>({
  note,
  resendSeconds,
  onVerify,
  onResend,
  onVerified,
  onBusyChange,
}: Pick<Props<T>, 'note' | 'onVerify' | 'onResend' | 'onVerified'> & { resendSeconds: number; onBusyChange: (busy: boolean) => void }) {
  const [code, setCode] = useState('')
  const [busy, setBusyState] = useState(false)
  const [error, setError] = useState<string>()
  const [resendIn, setResendIn] = useState(resendSeconds)

  const setBusy = (value: boolean) => {
    setBusyState(value)
    onBusyChange(value)
  }

  useEffect(() => {
    if (resendIn <= 0) return
    const id = setTimeout(() => setResendIn((s) => s - 1), 1000)
    return () => clearTimeout(id)
  }, [resendIn])

  const verify = async (value: string) => {
    if (busy || value.length !== 6) return
    setBusy(true)
    setError(undefined)
    try {
      const result = await onVerify(value)
      setBusy(false)
      onVerified(result)
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e))
      setCode('')
      setBusy(false)
    }
  }

  const resend = async () => {
    setBusy(true)
    setError(undefined)
    try {
      await onResend()
      setCode('')
      setResendIn(resendSeconds)
      toast.success(t.otpResent)
    } catch (e) {
      setError(e instanceof Error ? e.message : String(e))
    } finally {
      setBusy(false)
    }
  }

  return (
    <div className="flex flex-col items-center gap-3 pb-1">
      <PinInput
        value={code}
        disabled={busy}
        invalid={!!error}
        onChange={(v) => {
          setCode(v)
          setError(undefined)
          if (v.length === 6) void verify(v)
        }}
      />
      {error && <Alert>{error}</Alert>}
      {note && <p className="text-center text-[13px] text-muted">{note}</p>}
      <Button variant="ghost" size="sm" disabled={busy || resendIn > 0} onClick={resend}>
        {resendIn > 0 ? t.resendIn(resendIn) : t.resendOtp}
      </Button>
      <Button block size="lg" busy={busy} disabled={code.length !== 6} onClick={() => verify(code)}>
        {t.verify}
      </Button>
    </div>
  )
}

/** Six boxes backed by one real input, so paste, autofill (one-time-code) and screen readers work. */
function PinInput({ value, onChange, disabled, invalid }: { value: string; onChange: (v: string) => void; disabled?: boolean; invalid?: boolean }) {
  const ref = useRef<HTMLInputElement>(null)
  const [focused, setFocused] = useState(false)
  useEffect(() => {
    if (!disabled) ref.current?.focus()
  }, [disabled])
  return (
    <div className="relative" onClick={() => ref.current?.focus()}>
      <input
        ref={ref}
        value={value}
        disabled={disabled}
        inputMode="numeric"
        autoComplete="one-time-code"
        aria-label={t.otpTitle}
        aria-invalid={invalid || undefined}
        maxLength={6}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        onChange={(e) => onChange(e.target.value.replace(/\D/g, '').slice(0, 6))}
        className="absolute inset-0 h-full w-full cursor-default opacity-0"
      />
      <div className="flex gap-2" aria-hidden>
        {Array.from({ length: 6 }, (_, i) => {
          const active = focused && (i === value.length || (i === 5 && value.length === 6))
          return (
            <span
              key={i}
              className={clsx(
                'flex h-13 w-11 items-center justify-center rounded-xl border-2 bg-white text-xl font-bold tabular-nums transition-colors',
                invalid ? 'border-danger' : active ? 'border-navy' : value[i] ? 'border-navy/40' : 'border-line',
              )}
            >
              {value[i] ?? ''}
            </span>
          )
        })}
      </div>
    </div>
  )
}
