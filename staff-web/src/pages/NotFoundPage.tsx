import { SearchX } from 'lucide-react'
import { Link } from 'react-router'

import { t } from '@/i18n'
import { usePageTitle } from '@/lib/usePageTitle'

export function NotFoundPage() {
  usePageTitle(t.pageNotFound)
  return (
    <div className="flex min-h-[60vh] flex-col items-center justify-center gap-2 px-6 text-center">
      <SearchX className="size-10 text-black/30" aria-hidden />
      <h1 className="text-xl font-bold">{t.pageNotFound}</h1>
      <p className="text-muted">{t.pageNotFoundBody}</p>
      <Link to="/" className="mt-3 rounded-xl border border-line bg-white px-4 py-2.5 font-semibold text-navy hover:bg-page">
        {t.backToDashboard}
      </Link>
    </div>
  )
}

export default NotFoundPage
