import { useEffect } from 'react'

/** Sets the browser tab title, e.g. "Lead Inbox · AGCC Team". */
export function usePageTitle(title: string | undefined) {
  useEffect(() => {
    document.title = title ? `${title} · AGCC Team` : 'AGCC Team'
  }, [title])
}
