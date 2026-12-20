import * as RadixDialog from '@radix-ui/react-dialog'
import clsx from 'clsx'
import { X } from 'lucide-react'
import { useState, type ReactNode } from 'react'

import { t } from '@/i18n'

import { Button, TextArea } from './ui'

interface DialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  description?: ReactNode
  children?: ReactNode
  footer?: ReactNode
  size?: 'sm' | 'md' | 'lg' | 'full'
}

/** Modal dialog: a centred card on wide screens, a bottom sheet on phones. */
export function Dialog({ open, onOpenChange, title, description, children, footer, size = 'sm' }: DialogProps) {
  return (
    <RadixDialog.Root open={open} onOpenChange={onOpenChange}>
      <RadixDialog.Portal>
        <RadixDialog.Overlay className="fixed inset-0 z-50 animate-fade-in bg-navy-dark/50 backdrop-blur-[1px]" />
        <RadixDialog.Content
          className={clsx(
            'fixed z-50 flex max-h-[92dvh] w-full flex-col bg-white shadow-xl animate-slide-up focus:outline-none',
            'inset-x-0 bottom-0 rounded-t-2xl sm:inset-auto sm:top-1/2 sm:left-1/2 sm:-translate-x-1/2 sm:-translate-y-1/2 sm:rounded-2xl',
            size === 'sm' && 'sm:max-w-md',
            size === 'md' && 'sm:max-w-xl',
            size === 'lg' && 'sm:max-w-3xl',
            size === 'full' && 'sm:h-[92dvh] sm:max-w-6xl',
          )}
          aria-describedby={description ? undefined : undefined}
        >
          <div className="flex items-start gap-3 px-5 pt-5 pb-2">
            <div className="flex-1">
              <RadixDialog.Title className="text-lg font-bold text-navy-dark">{title}</RadixDialog.Title>
              {description ? (
                <RadixDialog.Description className="mt-1 text-sm text-muted">{description}</RadixDialog.Description>
              ) : (
                <RadixDialog.Description className="sr-only">{title}</RadixDialog.Description>
              )}
            </div>
            <RadixDialog.Close className="-m-1 rounded-full p-1.5 text-muted hover:bg-page" aria-label={t.close}>
              <X className="size-5" />
            </RadixDialog.Close>
          </div>
          {children && <div className="min-h-0 flex-1 overflow-y-auto px-5 py-2">{children}</div>}
          {footer && <div className="flex flex-wrap justify-end gap-2 px-5 pt-3 pb-5">{footer}</div>}
        </RadixDialog.Content>
      </RadixDialog.Portal>
    </RadixDialog.Root>
  )
}

interface NoteDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  label: string
  required?: boolean
  confirmLabel?: string
  busy?: boolean
  onConfirm: (note: string) => void | Promise<unknown>
}

/** Asks for a note (port of askNote). [required] notes cannot be empty. */
export function NoteDialog({ open, onOpenChange, title, label, required, confirmLabel, busy, onConfirm }: NoteDialogProps) {
  const [note, setNote] = useState('')
  const [error, setError] = useState<string>()
  const close = (next: boolean) => {
    if (!next) {
      setNote('')
      setError(undefined)
    }
    onOpenChange(next)
  }
  const submit = async () => {
    if (required && !note.trim()) {
      setError(t.requiredField)
      return
    }
    await onConfirm(note.trim())
  }
  return (
    <Dialog
      open={open}
      onOpenChange={close}
      title={title}
      footer={
        <>
          <Button variant="ghost" onClick={() => close(false)}>
            {t.cancel}
          </Button>
          <Button onClick={submit} busy={busy}>
            {confirmLabel ?? t.confirm}
          </Button>
        </>
      }
    >
      <form
        onSubmit={(e) => {
          e.preventDefault()
          void submit()
        }}
      >
        <TextArea
          autoFocus
          label={label}
          required={required}
          value={note}
          maxLength={2000}
          error={error}
          onChange={(e) => {
            setNote(e.target.value)
            setError(undefined)
          }}
        />
      </form>
    </Dialog>
  )
}
