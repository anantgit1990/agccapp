import { useQueryClient } from '@tanstack/react-query'
import { createContext, use, useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'

import * as client from '@/lib/api'
import type { SessionUser } from '@/lib/types'

type Status = 'loading' | 'signedIn' | 'signedOut'

interface AuthValue {
  status: Status
  user: SessionUser | null
  login: (identifier: string, password: string) => Promise<void>
  logout: () => Promise<void>
}

const AuthContext = createContext<AuthValue | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient()
  const [user, setUser] = useState<SessionUser | null>(null)
  const [status, setStatus] = useState<Status>('loading')

  useEffect(() => {
    const stop = client.onSessionChange((next) => {
      setUser((prev) => {
        // A different person (or nobody): drop everything cached for the previous one.
        if (prev?.id !== next?.id) queryClient.clear()
        return next
      })
      setStatus(next ? 'signedIn' : 'signedOut')
    })
    // Restore the session from the refresh cookie, if there is one.
    client.refreshSession().catch(() => setStatus('signedOut'))
    return stop
  }, [queryClient])

  const login = useCallback(async (identifier: string, password: string) => {
    await client.login(identifier, password)
  }, [])

  const logout = useCallback(async () => {
    await client.logout()
  }, [])

  const value = useMemo(() => ({ status, user, login, logout }), [status, user, login, logout])
  return <AuthContext value={value}>{children}</AuthContext>
}

export function useAuth(): AuthValue {
  const value = use(AuthContext)
  if (!value) throw new Error('useAuth must be used inside AuthProvider')
  return value
}

/** The signed-in team member. Only call below the signed-in guard. */
export function useMe(): SessionUser {
  const { user } = useAuth()
  if (!user) throw new Error('Not signed in')
  return user
}
