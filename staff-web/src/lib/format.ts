/** Indian-style number, currency and date formatting, matching the mobile app. */

const inrFormat = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 })
const grouped = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 0 })
const dateFormat = new Intl.DateTimeFormat('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
const timeFormat = new Intl.DateTimeFormat('en-IN', { hour: 'numeric', minute: '2-digit', hour12: true })
const dobFormat = new Intl.DateTimeFormat('en-GB', { day: '2-digit', month: '2-digit', year: 'numeric' })

const toDate = (d: string | Date) => (typeof d === 'string' ? new Date(d) : d)

export const inr = (value: number) => inrFormat.format(value)
export const groupedAmount = (value: number) => grouped.format(value)
export const formatDate = (d: string | Date) => dateFormat.format(toDate(d))
/** 4 Mar 2026, 3:05 pm */
export const formatDateTime = (d: string | Date) => `${dateFormat.format(toDate(d))}, ${timeFormat.format(toDate(d))}`
/** dd-mm-yyyy */
export const formatDob = (d: string | Date) => dobFormat.format(toDate(d)).replaceAll('/', '-')

/** ₹25L, ₹1.2Cr, ₹85K: for lists and cards where space is short. */
export function inrCompact(value: number): string {
  const trim = (v: number) => (v >= 10 || v === Math.round(v) ? v.toFixed(0) : v.toFixed(1))
  if (value >= 1e7) return `₹${trim(value / 1e7)}Cr`
  if (value >= 1e5) return `₹${trim(value / 1e5)}L`
  if (value >= 1e3) return `₹${trim(value / 1e3)}K`
  return `₹${Math.round(value)}`
}

export const fileSize = (bytes: number) =>
  bytes >= 1 << 20 ? `${(bytes / (1 << 20)).toFixed(1)} MB` : `${Math.ceil(bytes / 1024)} KB`

/** Digits only, shown with Indian grouping as the user types: 2500000 -> 25,00,000. */
export function formatAmountInput(text: string, maxDigits = 12): string {
  const digits = text.replace(/\D/g, '').slice(0, maxDigits).replace(/^0+(?=\d)/, '')
  return digits ? grouped.format(Number(digits)) : ''
}

export function parseAmount(text: string): number | null {
  const digits = text.replace(/\D/g, '')
  return digits ? Number(digits) : null
}

/** +919876543210 -> +91 98765 43210 */
export function formatPhone(phone: string | null | undefined): string {
  if (!phone) return '—'
  const m = phone.match(/^\+91(\d{5})(\d{5})$/)
  return m ? `+91 ${m[1]} ${m[2]}` : phone
}

export const isValidMobile = (v: string) => /^[6-9]\d{9}$/.test(v)
