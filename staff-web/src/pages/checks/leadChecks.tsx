/** Shared by the CIBIL and bank balance check pages for a lead (team endpoints). */
import { useQuery, useQueryClient } from '@tanstack/react-query'
import { UserRound } from 'lucide-react'
import { useState } from 'react'

import { OtpDialog } from '@/components/OtpDialog'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { keys } from '@/lib/queries'
import type { ConsentOtp, LeadChecks } from '@/lib/types'

export const checksPath = (caseId: string) => `/api/team/cases/${caseId}/checks`

export function useLeadChecks(caseId: string) {
  return useQuery({
    queryKey: keys.checks(caseId),
    queryFn: ({ signal }) => api.get<LeadChecks>(checksPath(caseId), undefined, signal),
  })
}

/** After a check, the lead and its checks are stale everywhere. */
export function useInvalidateLead(caseId: string) {
  const queryClient = useQueryClient()
  return () => {
    void queryClient.invalidateQueries({ queryKey: keys.checks(caseId) })
    void queryClient.invalidateQueries({ queryKey: keys.case(caseId) })
    void queryClient.invalidateQueries({ queryKey: keys.allCases })
  }
}

/**
 * Texts the customer an OTP for [purpose] and asks for it. The customer reads it out only if
 * they agree: that is their consent (port of withCustomerConsent).
 */
export function useCustomerConsent<T>(caseId: string, purpose: 'credit_score' | 'bank_statement') {
  const [request, setRequest] = useState<ConsentOtp | null>(null)
  const [pending, setPending] = useState<{
    submit: (consentRequestId: string, otp: string) => Promise<T>
    resolve: (value: T | null) => void
  } | null>(null)

  const send = () => api.post<ConsentOtp>(`${checksPath(caseId)}/consent-otp`, { purpose })

  /** Sends the OTP and resolves with what [submit] returned, or null if the dialog was closed. */
  const start = async (submit: (consentRequestId: string, otp: string) => Promise<T>): Promise<T | null> => {
    const first = await send()
    setRequest(first)
    return new Promise<T | null>((resolve) => setPending({ submit, resolve }))
  }

  const dialog = (
    <OtpDialog<T>
      open={pending !== null && request !== null}
      onOpenChange={(open) => {
        if (!open) {
          pending?.resolve(null)
          setPending(null)
        }
      }}
      destination={request ? t.customerMobileMasked(request.masked_phone) : ''}
      note={t.customerConsentOtpNote}
      onResend={async () => setRequest(await send())}
      onVerify={(code) => pending!.submit(request!.consent_request_id, code)}
      onVerified={(result) => {
        pending?.resolve(result)
        setPending(null)
      }}
    />
  )

  return { start, dialog }
}

/** "Checking for Meera Iyer · +91 ••••••0040", with a reminder that the customer consents. */
export function LeadCustomerBanner({ name, maskedPhone, note }: { name: string; maskedPhone: string; note: string }) {
  return (
    <div className="flex items-start gap-2.5 rounded-xl bg-gold-light p-3">
      <UserRound className="mt-0.5 size-5 shrink-0 text-navy" aria-hidden />
      <div>
        <p className="font-bold text-navy-dark">{t.checkingFor(name, maskedPhone)}</p>
        <p className="mt-1 text-[13px] text-navy">{note}</p>
      </div>
    </div>
  )
}
