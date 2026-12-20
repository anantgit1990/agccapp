import { TriangleAlert } from 'lucide-react'
import { useRouteError } from 'react-router'

import { t } from '@/i18n'

import { Button } from './ui'

/** Shown when a page throws while rendering, instead of a blank screen. */
export function RouteError() {
  const error = useRouteError()
  // A new deployment replaced the code-split chunk this tab still points at: reload once.
  const message = error instanceof Error ? error.message : ''
  if (/Failed to fetch dynamically imported module|Importing a module script failed/i.test(message)) {
    if (!sessionStorage.getItem('agcc-chunk-reload')) {
      sessionStorage.setItem('agcc-chunk-reload', '1')
      window.location.reload()
      return null
    }
  }
  if (import.meta.env.DEV) console.error(error)
  return (
    <div role="alert" className="flex min-h-[60vh] flex-col items-center justify-center gap-3 px-6 text-center">
      <TriangleAlert className="size-10 text-warning" aria-hidden />
      <h1 className="text-lg font-bold">{t.appError}</h1>
      <Button
        variant="outline"
        onClick={() => {
          sessionStorage.removeItem('agcc-chunk-reload')
          window.location.reload()
        }}
      >
        {t.reloadPage}
      </Button>
    </div>
  )
}
