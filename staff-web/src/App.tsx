import { lazy, Suspense } from 'react'
import { createBrowserRouter, Navigate, Outlet, RouterProvider, ScrollRestoration, useLocation } from 'react-router'

import { useAuth } from '@/auth/AuthProvider'
import { AgLogo, NavyBackground } from '@/components/Brand'
import { RouteError } from '@/components/RouteError'
import { PageSpinner, Spinner } from '@/components/ui'
import { AppShell } from '@/layout/AppShell'
import { DashboardPage } from '@/pages/DashboardPage'
import { LoginPage } from '@/pages/LoginPage'
import { NotFoundPage } from '@/pages/NotFoundPage'

// Larger, less-visited screens load on demand.
const LeadInboxPage = lazy(() => import('@/pages/leads/LeadInboxPage'))
const LeadDetailsPage = lazy(() => import('@/pages/leads/LeadDetailsPage'))
const CreditAssessmentPage = lazy(() => import('@/pages/leads/CreditAssessmentPage'))
const VerificationPage = lazy(() => import('@/pages/leads/VerificationPage'))
const CaseOperationsPage = lazy(() => import('@/pages/leads/CaseOperationsPage'))
const CibilCheckPage = lazy(() => import('@/pages/checks/CibilCheckPage'))
const BankBalanceCheckPage = lazy(() => import('@/pages/checks/BankBalanceCheckPage'))
const CreateLeadPage = lazy(() => import('@/pages/create-lead/CreateLeadPage'))
const AgentsPage = lazy(() => import('@/pages/agents/AgentsPage'))
const AgentProfilePage = lazy(() => import('@/pages/agents/AgentProfilePage'))
const ConfigurationPage = lazy(() => import('@/pages/configuration/ConfigurationPage'))

function RequireAuth() {
  const { status } = useAuth()
  const location = useLocation()
  if (status === 'loading') return <Splash />
  if (status === 'signedOut') return <Navigate to="/login" replace state={{ from: location.pathname + location.search }} />
  return <Outlet />
}

function Splash() {
  return (
    <NavyBackground className="min-h-dvh">
      <div className="flex min-h-dvh flex-col items-center justify-center gap-8">
        <AgLogo size={72} />
        <Spinner className="[&_svg]:text-gold" />
      </div>
    </NavyBackground>
  )
}

function Lazy() {
  return (
    <Suspense fallback={<PageSpinner />}>
      <Outlet />
    </Suspense>
  )
}

function Root() {
  return (
    <>
      <ScrollRestoration />
      <Outlet />
    </>
  )
}

const router = createBrowserRouter([
  {
    element: <Root />,
    errorElement: <RouteError />,
    children: [
      { path: '/login', element: <LoginPage /> },
      {
        element: <RequireAuth />,
        children: [
          {
            element: <AppShell />,
            errorElement: <RouteError />,
            children: [
              { index: true, element: <DashboardPage /> },
              {
                element: <Lazy />,
                children: [
                  { path: 'leads/new', element: <CreateLeadPage /> },
                  {
                    path: 'leads',
                    element: <LeadInboxPage />,
                    children: [{ path: ':caseId', element: <LeadDetailsPage /> }],
                  },
                  { path: 'leads/:caseId/assessment', element: <CreditAssessmentPage /> },
                  { path: 'leads/:caseId/verification', element: <VerificationPage /> },
                  { path: 'leads/:caseId/operations', element: <CaseOperationsPage /> },
                  { path: 'leads/:caseId/checks/cibil', element: <CibilCheckPage /> },
                  { path: 'leads/:caseId/checks/bank-balance', element: <BankBalanceCheckPage /> },
                  { path: 'agents', element: <AgentsPage /> },
                  { path: 'agents/:agentId', element: <AgentProfilePage /> },
                  { path: 'configuration', element: <ConfigurationPage /> },
                  { path: '*', element: <NotFoundPage /> },
                ],
              },
            ],
          },
        ],
      },
    ],
  },
])

export function App() {
  return <RouterProvider router={router} />
}
