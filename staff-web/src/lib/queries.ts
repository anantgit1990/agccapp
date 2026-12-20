/** Server state: query keys, loaders and the case-action mutation shared by the team pages. */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { toast } from 'sonner'

import { api } from './api'
import type { CaseDetail, CaseSummary, TeamDashboard, TeamMember } from './types'

export interface InboxFilters {
  lead_status?: string
  bucket?: string
  sla?: string
  mine?: boolean
  search?: string
}

export const keys = {
  dashboard: ['team', 'dashboard'] as const,
  cases: (filters: InboxFilters) => ['team', 'cases', filters] as const,
  allCases: ['team', 'cases'] as const,
  case: (id: string) => ['team', 'case', id] as const,
  members: ['team', 'members'] as const,
  agents: ['team', 'agents'] as const,
  agentProfile: (id: string) => ['team', 'agent', id] as const,
  checks: (caseId: string) => ['team', 'checks', caseId] as const,
}

export const useDashboard = () =>
  useQuery({
    queryKey: keys.dashboard,
    queryFn: ({ signal }) => api.get<TeamDashboard>('/api/team/dashboard', undefined, signal),
  })

export const useCases = (filters: InboxFilters) =>
  useQuery({
    queryKey: keys.cases(filters),
    queryFn: ({ signal }) =>
      api.get<CaseSummary[]>('/api/team/cases', { ...filters, mine: filters.mine || undefined }, signal),
    placeholderData: (prev) => prev,
  })

export const useCase = (id: string) =>
  useQuery({
    queryKey: keys.case(id),
    queryFn: ({ signal }) => api.get<CaseDetail>(`/api/team/cases/${id}`, undefined, signal),
  })

export const useMembers = () =>
  useQuery({
    queryKey: keys.members,
    queryFn: ({ signal }) => api.get<TeamMember[]>('/api/team/members', undefined, signal),
    staleTime: 5 * 60_000,
  })

/**
 * Runs a change to one case. Every team action responds with the updated case (except
 * document review), which replaces the cached copy; lists and the dashboard refetch.
 */
export function useCaseAction(caseId: string) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: async ({ run }: { run: () => Promise<unknown>; success?: string }) => run(),
    onSuccess: async (data, { success }) => {
      if (data && typeof data === 'object' && 'events' in data) {
        queryClient.setQueryData(keys.case(caseId), data as CaseDetail)
      } else {
        await queryClient.invalidateQueries({ queryKey: keys.case(caseId) })
      }
      void queryClient.invalidateQueries({ queryKey: keys.allCases })
      void queryClient.invalidateQueries({ queryKey: keys.dashboard })
      if (success) toast.success(success)
    },
    onError: (error) => {
      toast.error(error.message)
    },
  })
}
