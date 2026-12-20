/**
 * HTTP client for the AGCC API.
 *
 * Session model: the refresh token lives in an httpOnly cookie that scripts cannot read
 * (see backend/app/routers/web_auth.py). The short-lived access token is held only in memory
 * here and sent as a Bearer token. On a 401 the client refreshes once (shared between
 * concurrent requests) and retries.
 */
import type { SessionUser } from './types'

const API_BASE = (import.meta.env.VITE_API_BASE_URL as string | undefined) ?? ''
const WEB_HEADER = { 'X-AGCC-Web': '1' }
const TIMEOUT_MS = 20_000

export class ApiError extends Error {
  readonly status: number
  /** Server validation errors keyed by field path, e.g. { pan: '...', 'details.tenure': '...' }. */
  readonly fieldErrors: Record<string, string>

  constructor(status: number, message: string, fieldErrors: Record<string, string> = {}) {
    super(message)
    this.name = 'ApiError'
    this.status = status
    this.fieldErrors = fieldErrors
  }
}

interface WebSession {
  access_token: string
  expires_in: number
  user: SessionUser
}

type Listener = (user: SessionUser | null) => void

let accessToken: string | null = null
let refreshing: Promise<SessionUser | null> | null = null
const listeners = new Set<Listener>()

/** Notified when the session starts, refreshes to a different user, or ends. */
export function onSessionChange(listener: Listener): () => void {
  listeners.add(listener)
  return () => listeners.delete(listener)
}

function setSession(session: WebSession | null) {
  accessToken = session?.access_token ?? null
  for (const l of listeners) l(session?.user ?? null)
}

function errorMessage(body: unknown): string {
  const detail = (body as { detail?: unknown } | null)?.detail
  if (typeof detail === 'string') return detail
  if (Array.isArray(detail) && detail.length > 0) {
    const msg = (detail[0] as { msg?: unknown })?.msg
    if (typeof msg === 'string') return msg.replace(/^Value error, /, '')
  }
  return 'Something went wrong. Please try again.'
}

function fieldErrors(body: unknown): Record<string, string> {
  const detail = (body as { detail?: unknown } | null)?.detail
  if (!Array.isArray(detail)) return {}
  const errors: Record<string, string> = {}
  for (const item of detail as { loc?: unknown; msg?: unknown }[]) {
    if (!Array.isArray(item?.loc) || typeof item.msg !== 'string') continue
    const loc = item.loc.map(String)
    // ["body", "pan"] -> "pan"; ["body"] -> "" (about the form as a whole).
    const path = loc.slice(1).join('.')
    errors[path] ??= item.msg.replace(/^Value error, /, '')
  }
  return errors
}

async function rawFetch(path: string, init: RequestInit): Promise<Response> {
  const controller = new AbortController()
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS)
  // Callers can still cancel (e.g. React Query when a page is left).
  init.signal?.addEventListener('abort', () => controller.abort())
  try {
    return await fetch(API_BASE + path, { ...init, signal: controller.signal, credentials: 'same-origin' })
  } catch (e) {
    if (init.signal?.aborted) throw e
    if (controller.signal.aborted) {
      throw new ApiError(0, 'The server took too long to respond. Please try again.')
    }
    throw new ApiError(0, 'Could not reach the server. Check your internet connection.')
  } finally {
    clearTimeout(timer)
  }
}

async function parse(res: Response): Promise<unknown> {
  const text = await res.text()
  if (!text) return null
  try {
    return JSON.parse(text)
  } catch {
    return null
  }
}

/** Uses the refresh cookie to get a new access token. Resolves to the user, or null if signed out. */
export function refreshSession(): Promise<SessionUser | null> {
  refreshing ??= (async () => {
    try {
      const res = await rawFetch('/api/web/auth/refresh', { method: 'POST', headers: WEB_HEADER })
      if (!res.ok) {
        if (res.status === 401 || res.status === 403) {
          setSession(null)
          return null
        }
        throw new ApiError(res.status, errorMessage(await parse(res)))
      }
      const session = (await res.json()) as WebSession
      setSession(session)
      return session.user
    } finally {
      refreshing = null
    }
  })()
  return refreshing
}

export async function login(identifier: string, password: string): Promise<SessionUser> {
  const res = await rawFetch('/api/web/auth/login', {
    method: 'POST',
    headers: { ...WEB_HEADER, 'Content-Type': 'application/json' },
    body: JSON.stringify({ identifier, password }),
  })
  const body = await parse(res)
  if (!res.ok) throw new ApiError(res.status, errorMessage(body), fieldErrors(body))
  const session = body as WebSession
  if (session.user.role !== 'staff') {
    throw new ApiError(403, 'This account cannot use the team web app')
  }
  setSession(session)
  return session.user
}

export async function logout(): Promise<void> {
  try {
    await rawFetch('/api/web/auth/logout', { method: 'POST', headers: WEB_HEADER })
  } finally {
    setSession(null)
  }
}

interface RequestOptions {
  query?: Record<string, string | number | boolean | null | undefined>
  body?: unknown
  form?: FormData
  signal?: AbortSignal
}

async function request(method: string, path: string, opts: RequestOptions = {}, retried = false): Promise<Response> {
  const params = new URLSearchParams()
  for (const [k, v] of Object.entries(opts.query ?? {})) {
    if (v !== undefined && v !== null && v !== '') params.set(k, String(v))
  }
  const url = params.size ? `${path}?${params}` : path
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (accessToken) headers.Authorization = `Bearer ${accessToken}`
  let body: BodyInit | undefined
  if (opts.form) {
    body = opts.form
  } else if (opts.body !== undefined) {
    headers['Content-Type'] = 'application/json'
    body = JSON.stringify(opts.body)
  }
  const res = await rawFetch(url, { method, headers, body, signal: opts.signal })
  if (res.status === 401 && !retried) {
    const user = await refreshSession()
    if (user) return request(method, path, opts, true)
  }
  if (!res.ok) {
    const parsed = await parse(res)
    throw new ApiError(res.status, errorMessage(parsed), fieldErrors(parsed))
  }
  return res
}

async function json<T>(method: string, path: string, opts?: RequestOptions): Promise<T> {
  return (await parse(await request(method, path, opts))) as T
}

export const api = {
  get: <T>(path: string, query?: RequestOptions['query'], signal?: AbortSignal) =>
    json<T>('GET', path, { query, signal }),
  post: <T>(path: string, body?: unknown) => json<T>('POST', path, { body }),
  put: <T>(path: string, body?: unknown) => json<T>('PUT', path, { body }),
  patch: <T>(path: string, body?: unknown) => json<T>('PATCH', path, { body }),
  upload: <T>(path: string, form: FormData) => json<T>('POST', path, { form }),
  /** A file (document, selfie) as a Blob, fetched with the access token. */
  blob: async (path: string, signal?: AbortSignal): Promise<Blob> => (await request('GET', path, { signal })).blob(),
}
