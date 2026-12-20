import type { PillTone } from '@/components/ui'
import { t } from '@/i18n'

export const agentStatusLabel = (status: string) =>
  status === 'active' ? t.agentActive : status === 'pending' ? t.agentPending : t.agentSuspended

export const agentTone = (status: string): PillTone => (status === 'active' ? 'success' : status === 'pending' ? 'warning' : 'danger')

const options = (pairs: [string, string][]) => (value: string | null | undefined) => pairs.find(([k]) => k === value)?.[1] ?? value ?? '—'

export const natureOfBusinessLabel = options([
  ['dsa', t.nobDsa],
  ['self_employed', t.nobSelfEmployed],
  ['salaried', t.nobSalaried],
  ['corporate_connector', t.nobCorporateConnector],
  ['freelancer', t.nobFreelancer],
])

export const entityTypeLabel = options([
  ['individual', t.etIndividual],
  ['proprietorship', t.etProprietorship],
  ['partnership', t.etPartnership],
  ['private_limited', t.etPrivateLimited],
  ['public_limited', t.etPublicLimited],
])

export const sourcingProductLabel = options([
  ['personal_loan', t.spPersonalLoan],
  ['unsecured_business_loan', t.spUnsecuredBusinessLoan],
  ['secured_business_loan', t.spSecuredBusinessLoan],
  ['housing_loan', t.spHousingLoan],
  ['loan_against_property', t.spLoanAgainstProperty],
  ['gold_loan', t.spGoldLoan],
  ['vehicle_loan', t.spVehicleLoan],
])
