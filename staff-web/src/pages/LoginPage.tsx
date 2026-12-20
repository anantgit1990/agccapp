import { Eye, EyeOff } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import { Navigate, useLocation } from 'react-router'

import { useAuth } from '@/auth/AuthProvider'
import { AgLogo, NavyBackground } from '@/components/Brand'
import { Dialog } from '@/components/Dialog'
import { Alert, Button, Card, TextField } from '@/components/ui'
import { t } from '@/i18n'
import { usePageTitle } from '@/lib/usePageTitle'

/** Team sign-in: work email or mobile number and password (team screen 13). */
export function LoginPage() {
  usePageTitle(t.teamLogin)
  const { status, login } = useAuth()
  const location = useLocation()
  const [identifier, setIdentifier] = useState('')
  const [password, setPassword] = useState('')
  const [show, setShow] = useState(false)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string>()
  const [fieldErrors, setFieldErrors] = useState<{ identifier?: string; password?: string }>({})
  const [forgotOpen, setForgotOpen] = useState(false)

  if (status === 'signedIn') {
    const from = (location.state as { from?: string } | null)?.from
    return <Navigate to={from && from !== '/login' ? from : '/'} replace />
  }

  const submit = async (e: FormEvent) => {
    e.preventDefault()
    const errors = {
      identifier: identifier.trim().length < 3 ? t.requiredField : undefined,
      password: password ? undefined : t.requiredField,
    }
    setFieldErrors(errors)
    if (errors.identifier || errors.password) return
    setBusy(true)
    setError(undefined)
    try {
      await login(identifier.trim(), password)
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err))
      setPassword('')
    } finally {
      setBusy(false)
    }
  }

  return (
    <NavyBackground className="min-h-dvh">
      <div className="flex min-h-dvh items-center justify-center px-5 py-10">
        <div className="w-full max-w-[420px]">
          <div className="mb-7 flex justify-center">
            <AgLogo size={60} />
          </div>
          <Card className="p-6 shadow-xl">
            <h1 className="mb-4 text-[21px] font-extrabold text-navy-dark">{t.teamLogin}</h1>
            <form onSubmit={submit} noValidate className="flex flex-col gap-4">
              <TextField
                label={t.mobileOrEmail}
                name="username"
                autoComplete="username"
                inputMode="email"
                autoFocus
                disabled={busy}
                value={identifier}
                error={fieldErrors.identifier}
                maxLength={200}
                onChange={(e) => setIdentifier(e.target.value)}
              />
              <div className="relative">
                <TextField
                  label={t.password}
                  name="password"
                  type={show ? 'text' : 'password'}
                  autoComplete="current-password"
                  disabled={busy}
                  value={password}
                  error={fieldErrors.password}
                  maxLength={200}
                  className="[&_input]:pr-12"
                  onChange={(e) => setPassword(e.target.value)}
                />
                <button
                  type="button"
                  onClick={() => setShow((s) => !s)}
                  className="absolute top-[30px] right-1 flex size-10 items-center justify-center rounded-full text-muted hover:bg-page"
                  aria-label={show ? t.hidePassword : t.showPassword}
                  aria-pressed={show}
                >
                  {show ? <EyeOff className="size-5" /> : <Eye className="size-5" />}
                </button>
              </div>
              {error && <Alert>{error}</Alert>}
              <Button type="submit" variant="gold" size="lg" block busy={busy} className="mt-1">
                {t.login}
              </Button>
              <Button variant="ghost" onClick={() => setForgotOpen(true)}>
                {t.forgotPassword}
              </Button>
            </form>
          </Card>
          <p className="mt-4 text-center text-[12.5px] text-white/60">{t.teamRoleNote}</p>
        </div>
      </div>
      <Dialog
        open={forgotOpen}
        onOpenChange={setForgotOpen}
        title={t.forgotPassword}
        description={t.forgotPasswordBody}
        footer={<Button onClick={() => setForgotOpen(false)}>{t.okGotIt}</Button>}
      />
    </NavyBackground>
  )
}
