import { t } from '@/i18n'
import { groupedAmount, parseAmount } from '@/lib/format'

export const MIN_AMOUNT = 100_000 // ₹1 lakh
export const MAX_AMOUNT = 100_000_000 // ₹10 crore
export const DEFAULT_AMOUNT = groupedAmount(2_500_000)

/** What the requirement forms hand back; becomes the POST /api/team/leads body with the customer. */
export interface RequirementPayload {
  requirement: string
  amount?: number | null
  purpose?: string | null
  collateral_type?: string | null
  business_type?: string | null
  business_vintage?: string | null
  annual_turnover?: number | null
  details?: Record<string, string | number> | null
  notes: string
}

export function amountError(text: string): string | undefined {
  const a = parseAmount(text)
  if (a == null || a < 10_000) return t.amountTooSmall
  if (a > 1_000_000_000) return t.amountTooLarge
  return undefined
}
