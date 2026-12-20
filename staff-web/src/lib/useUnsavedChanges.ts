import { useCallback, useEffect, useRef } from 'react'
import { useBlocker } from 'react-router'

import { t } from '@/i18n'

/**
 * Warns before leaving a page (in-app navigation, reload or closing the tab) with unsaved
 * edits. Call the returned function just before navigating away after a successful save.
 */
export function useUnsavedChangesWarning(dirty: boolean): () => void {
  const bypass = useRef(false)
  const blocker = useBlocker(
    ({ currentLocation, nextLocation }) => dirty && !bypass.current && currentLocation.pathname !== nextLocation.pathname,
  )

  useEffect(() => {
    if (blocker.state !== 'blocked') return
    if (window.confirm(t.unsavedChanges)) blocker.proceed()
    else blocker.reset()
  }, [blocker])

  useEffect(() => {
    if (!dirty) return
    const onBeforeUnload = (e: BeforeUnloadEvent) => {
      e.preventDefault()
    }
    window.addEventListener('beforeunload', onBeforeUnload)
    return () => window.removeEventListener('beforeunload', onBeforeUnload)
  }, [dirty])

  return useCallback(() => {
    bypass.current = true
  }, [])
}
