import { api, ApiError, login, logout, refreshSession } from './api'

const json = (status: number, body: unknown) =>
  new Response(body === undefined ? null : JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

const staff = { id: 'u1', role: 'staff', full_name: 'Asha', staff_role: 'management' }
const session = (token: string) => ({ access_token: token, expires_in: 900, user: staff })

describe('api client', () => {
  const fetchMock = vi.fn<typeof fetch>()
  beforeEach(() => {
    fetchMock.mockReset()
    vi.stubGlobal('fetch', fetchMock)
  })
  afterEach(async () => {
    fetchMock.mockResolvedValue(json(204, undefined))
    await logout()
    vi.unstubAllGlobals()
  })

  it('signs in with the CSRF header and sends the access token afterwards', async () => {
    fetchMock.mockResolvedValueOnce(json(200, session('tok-1'))).mockResolvedValueOnce(json(200, { ok: true }))
    await login('a@b.com', 'pw')
    const [, loginInit] = fetchMock.mock.calls[0]!
    expect((loginInit!.headers as Record<string, string>)['X-AGCC-Web']).toBe('1')
    expect(loginInit!.credentials).toBe('same-origin')

    await api.get('/api/team/dashboard')
    const [url, init] = fetchMock.mock.calls[1]!
    expect(url).toBe('/api/team/dashboard')
    expect((init!.headers as Record<string, string>).Authorization).toBe('Bearer tok-1')
  })

  it('rejects accounts that are not staff', async () => {
    fetchMock.mockResolvedValueOnce(json(200, { ...session('t'), user: { ...staff, role: 'customer' } }))
    await expect(login('a', 'b')).rejects.toMatchObject({ status: 403 })
  })

  it('refreshes once on 401 and retries the request', async () => {
    fetchMock
      .mockResolvedValueOnce(json(401, { detail: 'Expired' }))
      .mockResolvedValueOnce(json(200, session('tok-2')))
      .mockResolvedValueOnce(json(200, [1, 2]))
    await expect(api.get('/api/team/cases')).resolves.toEqual([1, 2])
    expect(fetchMock.mock.calls[1]![0]).toBe('/api/web/auth/refresh')
    expect((fetchMock.mock.calls[2]![1]!.headers as Record<string, string>).Authorization).toBe('Bearer tok-2')
  })

  it('shares one refresh between concurrent callers', async () => {
    fetchMock.mockResolvedValue(json(200, session('tok-3')))
    const [a, b] = await Promise.all([refreshSession(), refreshSession()])
    expect(a).toEqual(staff)
    expect(b).toEqual(staff)
    expect(fetchMock).toHaveBeenCalledTimes(1)
  })

  it('turns FastAPI validation errors into a message and field errors', async () => {
    fetchMock.mockResolvedValueOnce(
      json(422, { detail: [{ loc: ['body', 'pan'], msg: 'Value error, Enter a valid PAN', type: 'value_error' }] }),
    )
    const error = await api.post('/api/x', {}).catch((e: unknown) => e)
    expect(error).toBeInstanceOf(ApiError)
    expect((error as ApiError).message).toBe('Enter a valid PAN')
    expect((error as ApiError).fieldErrors).toEqual({ pan: 'Enter a valid PAN' })
  })

  it('reports an unreachable server plainly', async () => {
    fetchMock.mockRejectedValueOnce(new TypeError('Failed to fetch'))
    await expect(api.get('/api/x')).rejects.toMatchObject({ status: 0, message: expect.stringContaining('Could not reach') })
  })

  it('drops empty query values', async () => {
    fetchMock.mockResolvedValueOnce(json(200, []))
    await api.get('/api/team/cases', { status: 'new', search: '', mine: undefined })
    expect(fetchMock.mock.calls[0]![0]).toBe('/api/team/cases?status=new')
  })
})
