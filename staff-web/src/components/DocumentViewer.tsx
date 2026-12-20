import { useQuery } from '@tanstack/react-query'
import { Download, Eye } from 'lucide-react'
import { useEffect, useMemo, useState } from 'react'

import { t } from '@/i18n'
import { api } from '@/lib/api'

import { Dialog } from './Dialog'
import { Button, ErrorState, PageSpinner } from './ui'

interface Props {
  /** API path of the file, e.g. /api/team/documents/{id}/file */
  path: string
  filename: string
  mimeType: string
  label?: string
}

/**
 * "View" button that opens a document in the app: images zoomable, PDFs in the browser's own
 * viewer. The file is fetched with the access token (it is never a public URL) and held as a
 * blob URL only while the viewer is open.
 */
export function ViewDocumentButton({ path, filename, mimeType, label = t.view }: Props) {
  const [open, setOpen] = useState(false)
  return (
    <>
      <Button variant="ghost" size="sm" icon={<Eye className="size-4" />} onClick={() => setOpen(true)}>
        {label}
      </Button>
      {open && <DocumentDialog path={path} filename={filename} mimeType={mimeType} onClose={() => setOpen(false)} />}
    </>
  )
}

function DocumentDialog({ path, filename, mimeType, onClose }: Props & { onClose: () => void }) {
  const query = useQuery({
    queryKey: ['file', path],
    queryFn: ({ signal }) => api.blob(path, signal),
    gcTime: 0,
    staleTime: 0,
  })
  const url = useMemo(() => (query.data ? URL.createObjectURL(query.data) : null), [query.data])
  useEffect(() => () => {
    if (url) URL.revokeObjectURL(url)
  }, [url])

  const isImage = mimeType.startsWith('image/')
  const isPdf = mimeType === 'application/pdf'

  return (
    <Dialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={filename}
      size="full"
      footer={
        url && (
          <a
            href={url}
            download={filename}
            className="inline-flex h-11 items-center gap-2 rounded-xl border border-line px-4 font-semibold text-navy hover:bg-page"
          >
            <Download className="size-4" aria-hidden />
            {t.download}
          </a>
        )
      }
    >
      <div className="flex h-[70dvh] items-center justify-center overflow-auto rounded-xl bg-neutral-bg sm:h-full sm:min-h-[60dvh]">
        {query.isPending && <PageSpinner />}
        {query.isError && <ErrorState error={query.error} onRetry={() => query.refetch()} />}
        {url && isImage && <ZoomableImage src={url} alt={filename} />}
        {url && isPdf && <iframe title={filename} src={url} className="h-full min-h-[60dvh] w-full rounded-xl bg-white" />}
        {url && !isImage && !isPdf && <p className="text-muted">{t.cannotOpenFile}</p>}
      </div>
    </Dialog>
  )
}

function ZoomableImage({ src, alt }: { src: string; alt: string }) {
  const [zoomed, setZoomed] = useState(false)
  return (
    <button
      type="button"
      onClick={() => setZoomed((z) => !z)}
      className={zoomed ? 'cursor-zoom-out self-start' : 'cursor-zoom-in'}
      aria-label={zoomed ? t.zoomOut : t.zoomIn}
    >
      <img src={src} alt={alt} className={zoomed ? 'max-w-none' : 'max-h-[65dvh] max-w-full object-contain'} />
    </button>
  )
}
