/**
 * App text. The wording comes from the mobile app's ARB file (generated into en.ts), so the
 * web app and the APK say the same thing. `web` holds the few strings only the web app needs.
 * Only English exists today, as in the mobile app.
 */
import { en } from './en'

const web = {
  loading: 'Loading…',
  download: 'Download',
  zoomIn: 'Zoom in',
  zoomOut: 'Zoom out',
  skipToContent: 'Skip to main content',
  mainNavigation: 'Main navigation',
  account: 'Account',
  pageNotFound: 'Page not found',
  pageNotFoundBody: 'The page you were looking for does not exist or has moved.',
  backToDashboard: 'Back to dashboard',
  sessionExpired: 'Your session has ended. Please sign in again.',
  appError: 'Something went wrong on this page.',
  reloadPage: 'Reload page',
  back: 'Back',
  openLead: 'Open lead',
  leadsCount: (count: number) => (count === 1 ? '1 lead' : `${count} leads`),
  clearFilter: 'Clear filter',
  unsavedChanges: 'You have unsaved changes. Leave this page anyway?',
  offline: 'You are offline. Changes will not be saved until you reconnect.',
  edit: 'Edit',
  search: 'Search',
  managementOnly: 'Only management can open Configuration.',
} as const

export const t = { ...en, ...web }
export type Strings = typeof t
