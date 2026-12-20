import * as Tabs from '@radix-ui/react-tabs'
import { useMutation, useQuery, useQueryClient, type QueryKey } from '@tanstack/react-query'
import { Layers, Pencil, Percent, Plus, Search, Shapes } from 'lucide-react'
import { useEffect, useState, type FormEvent, type ReactNode } from 'react'
import { useSearchParams } from 'react-router'
import { toast } from 'sonner'

import { useMe } from '@/auth/AuthProvider'
import { Dialog } from '@/components/Dialog'
import { Alert, Button, Card, EmptyState, ErrorState, IconButton, Pill, SelectField, Spinner, Switch, TextField } from '@/components/ui'
import { t } from '@/i18n'
import { api } from '@/lib/api'
import { requirementLabel } from '@/lib/labels'
import type { BusinessActivity, BusinessType, ConfigCategory, ConfigOption, ProductRate } from '@/lib/types'
import { usePageTitle } from '@/lib/usePageTitle'

import { PageHeader } from '../leads/shared'

const adminKeys = {
  all: ['admin'] as const,
  types: (search: string) => ['admin', 'business-types', search] as const,
  allTypes: ['admin', 'business-types'] as const,
  activities: (typeId: string) => ['admin', 'business-activities', typeId] as const,
  categories: ['admin', 'config-categories'] as const,
  options: (category: string) => ['admin', 'config-options', category] as const,
  rates: ['admin', 'product-rates'] as const,
}

const TABS = ['types', 'activities', 'lists', 'rates'] as const
type Tab = (typeof TABS)[number]

/**
 * Master data (port of ConfigurationScreen): business types, business activities, the
 * dropdown option lists used by the product forms, and per-product interest rates.
 * Management only, here and in the API.
 */
export default function ConfigurationPage() {
  usePageTitle(t.configuration)
  const me = useMe()
  const [params, setParams] = useSearchParams()
  const tab: Tab = TABS.includes(params.get('tab') as Tab) ? (params.get('tab') as Tab) : 'types'

  if (me.staff_role !== 'management') {
    return (
      <div className="mx-auto max-w-4xl px-4 sm:px-6">
        <PageHeader title={t.configuration} />
        <Alert tone="warning">{t.managementOnly}</Alert>
      </div>
    )
  }

  return (
    <div className="mx-auto max-w-4xl px-4 pb-8 sm:px-6">
      <PageHeader title={t.configuration} />
      <Tabs.Root value={tab} onValueChange={(v) => setParams({ tab: v }, { replace: true })}>
        <Tabs.List aria-label={t.configuration} className="flex gap-1 overflow-x-auto border-b border-line">
          {(
            [
              ['types', t.cfgBusinessTypes],
              ['activities', t.cfgBusinessActivities],
              ['lists', t.cfgDropdownLists],
              ['rates', t.cfgInterestRates],
            ] as const
          ).map(([value, label]) => (
            <Tabs.Trigger
              key={value}
              value={value}
              className="shrink-0 border-b-2 border-transparent px-4 py-2.5 text-sm font-bold text-muted transition-colors hover:text-navy data-[state=active]:border-gold data-[state=active]:text-navy"
            >
              {label}
            </Tabs.Trigger>
          ))}
        </Tabs.List>
        <div className="pt-4">
          <Tabs.Content value="types">
            <BusinessTypesTab />
          </Tabs.Content>
          <Tabs.Content value="activities">
            <BusinessActivitiesTab />
          </Tabs.Content>
          <Tabs.Content value="lists">
            <DropdownListsTab />
          </Tabs.Content>
          <Tabs.Content value="rates">
            <InterestRatesTab />
          </Tabs.Content>
        </div>
      </Tabs.Root>
    </div>
  )
}

// ---- shared ----

function StatusPill({ active }: { active: boolean }) {
  return <Pill tone={active ? 'info' : 'neutral'}>{active ? t.cfgActive : t.cfgInactive}</Pill>
}

function RowCard({ icon, title, subtitle, trailing, onEdit }: { icon: ReactNode; title: string; subtitle?: string; trailing?: ReactNode; onEdit: () => void }) {
  return (
    <li>
      <Card className="flex items-center gap-3 px-4 py-3">
        <span className="flex size-10 shrink-0 items-center justify-center rounded-full bg-gold-light font-bold text-navy">{icon}</span>
        <div className="min-w-0 flex-1">
          <p className="truncate font-bold">{title}</p>
          {subtitle && <p className="truncate text-sm text-muted">{subtitle}</p>}
        </div>
        {trailing}
        <IconButton label={`${t.edit} ${title}`} onClick={onEdit}>
          <Pencil className="size-[18px]" />
        </IconButton>
      </Card>
    </li>
  )
}

function ListBody<T>({ query, empty, render }: { query: { isPending: boolean; isError: boolean; error: unknown; data?: T[]; refetch: () => unknown }; empty: string; render: (row: T) => ReactNode }) {
  if (query.isPending) return <Spinner className="mx-auto my-10" label={t.loading} />
  if (query.isError) return <ErrorState error={query.error} onRetry={() => query.refetch()} />
  if (!query.data?.length) return <EmptyState icon={<Layers />} message={empty} />
  return <ul className="flex flex-col gap-2.5">{query.data.map(render)}</ul>
}

/** Save mutation shared by the edit dialogs: toast, refresh the admin and lookup caches, close. */
function useSave<B>(save: (body: B) => Promise<unknown>, onDone: () => void) {
  const queryClient = useQueryClient()
  return useMutation({
    mutationFn: save,
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: adminKeys.all })
      void queryClient.invalidateQueries({ queryKey: ['lookups'] satisfies QueryKey })
      toast.success(t.cfgSaved)
      onDone()
    },
  })
}

function EditDialog({
  open,
  onOpenChange,
  title,
  busy,
  error,
  onSubmit,
  children,
}: {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  busy: boolean
  error?: string
  onSubmit: () => void
  children: ReactNode
}) {
  const formId = `cfg-form-${title.replace(/\W+/g, '-')}`
  return (
    <Dialog
      open={open}
      onOpenChange={(o) => !busy && onOpenChange(o)}
      title={title}
      footer={
        <div className="flex justify-end gap-2">
          <Button variant="ghost" disabled={busy} onClick={() => onOpenChange(false)}>
            {t.cfgCancel}
          </Button>
          <Button type="submit" form={formId} busy={busy}>
            {t.cfgSave}
          </Button>
        </div>
      }
    >
      <form
        id={formId}
        noValidate
        className="flex flex-col gap-4 pb-1"
        onSubmit={(e: FormEvent) => {
          e.preventDefault()
          onSubmit()
        }}
      >
        {children}
        {error && <Alert>{error}</Alert>}
      </form>
    </Dialog>
  )
}

const errMessage = (e: unknown) => (e instanceof Error ? e.message : e ? String(e) : undefined)

// ---- Business types ----

function BusinessTypesTab() {
  const [input, setInput] = useState('')
  const [search, setSearch] = useState('')
  const [editing, setEditing] = useState<BusinessType | 'new' | null>(null)
  useEffect(() => {
    const id = setTimeout(() => setSearch(input.trim()), 350)
    return () => clearTimeout(id)
  }, [input])
  const query = useQuery({
    queryKey: adminKeys.types(search),
    queryFn: ({ signal }) => api.get<BusinessType[]>('/api/admin/business-types', search ? { search } : undefined, signal),
    placeholderData: (prev) => prev,
  })
  return (
    <>
      <div className="mb-4 flex flex-col gap-3 sm:flex-row">
        <div className="relative flex-1">
          <Search className="pointer-events-none absolute top-1/2 left-3.5 size-[18px] -translate-y-1/2 text-muted" aria-hidden />
          <input
            type="search"
            aria-label={t.search}
            placeholder={t.cfgSearchByName}
            value={input}
            onChange={(e) => setInput(e.target.value)}
            className="h-11 w-full rounded-xl border border-line bg-white pr-3 pl-10 text-[15px] focus:border-navy focus:ring-1 focus:ring-navy focus:outline-none"
          />
        </div>
        <Button icon={<Plus className="size-5" />} onClick={() => setEditing('new')}>
          {t.cfgAddBusinessType}
        </Button>
      </div>
      <ListBody
        query={query}
        empty={t.cfgNoBusinessTypes}
        render={(row) => (
          <RowCard
            key={row.id}
            icon={<Shapes className="size-5" />}
            title={row.name}
            subtitle={t.cfgActivityCount(row.activity_count)}
            trailing={<StatusPill active={row.is_active} />}
            onEdit={() => setEditing(row)}
          />
        )}
      />
      {editing && <BusinessTypeForm key={editing === 'new' ? 'new' : editing.id} row={editing === 'new' ? null : editing} onClose={() => setEditing(null)} />}
    </>
  )
}

function BusinessTypeForm({ row, onClose }: { row: BusinessType | null; onClose: () => void }) {
  const [name, setName] = useState(row?.name ?? '')
  const [active, setActive] = useState(row?.is_active ?? true)
  const [error, setError] = useState<string>()
  const save = useSave(
    (body: { name: string; is_active: boolean }) => (row ? api.put(`/api/admin/business-types/${row.id}`, body) : api.post('/api/admin/business-types', body)),
    onClose,
  )
  return (
    <EditDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={row ? t.cfgEditBusinessType : t.cfgAddBusinessType}
      busy={save.isPending}
      error={error ?? errMessage(save.error)}
      onSubmit={() => {
        if (!name.trim()) return setError(t.requiredField)
        setError(undefined)
        save.mutate({ name: name.trim(), is_active: active })
      }}
    >
      <TextField label={t.cfgBusinessTypeName} required autoFocus maxLength={120} value={name} onChange={(e) => setName(e.target.value)} />
      <Switch checked={active} onChange={setActive} label={t.cfgActive} />
    </EditDialog>
  )
}

// ---- Business activities ----

function BusinessActivitiesTab() {
  const [typeId, setTypeId] = useState('')
  const [editing, setEditing] = useState<BusinessActivity | 'new' | null>(null)
  const types = useQuery({
    queryKey: adminKeys.types(''),
    queryFn: ({ signal }) => api.get<BusinessType[]>('/api/admin/business-types', undefined, signal),
  })
  const query = useQuery({
    queryKey: adminKeys.activities(typeId),
    queryFn: ({ signal }) => api.get<BusinessActivity[]>('/api/admin/business-activities', typeId ? { business_type_id: typeId } : undefined, signal),
    placeholderData: (prev) => prev,
  })
  const add = () => {
    if (!types.data?.length) return toast.error(t.cfgNoBusinessTypes)
    setEditing('new')
  }
  return (
    <>
      <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-end">
        <SelectField
          className="flex-1"
          aria-label={t.cfgParentType}
          placeholder={t.cfgFilterAll}
          value={typeId}
          options={(types.data ?? []).map((x) => ({ value: x.id, label: x.name }))}
          onChange={(e) => setTypeId(e.target.value)}
        />
        <Button icon={<Plus className="size-5" />} onClick={add}>
          {t.cfgAddActivity}
        </Button>
      </div>
      <ListBody
        query={query}
        empty={t.cfgNoActivities}
        render={(row) => (
          <RowCard
            key={row.id}
            icon={<Layers className="size-5" />}
            title={row.name}
            subtitle={row.business_type_name}
            trailing={<StatusPill active={row.is_active} />}
            onEdit={() => setEditing(row)}
          />
        )}
      />
      {editing && (
        <ActivityForm
          key={editing === 'new' ? 'new' : editing.id}
          row={editing === 'new' ? null : editing}
          types={types.data ?? []}
          defaultTypeId={typeId}
          onClose={() => setEditing(null)}
        />
      )}
    </>
  )
}

function ActivityForm({ row, types, defaultTypeId, onClose }: { row: BusinessActivity | null; types: BusinessType[]; defaultTypeId: string; onClose: () => void }) {
  const [typeId, setTypeId] = useState(row?.business_type_id ?? defaultTypeId)
  const [name, setName] = useState(row?.name ?? '')
  const [active, setActive] = useState(row?.is_active ?? true)
  const [error, setError] = useState<string>()
  const save = useSave(
    (body: { business_type_id: string; name: string; is_active: boolean }) =>
      row ? api.put(`/api/admin/business-activities/${row.id}`, body) : api.post('/api/admin/business-activities', body),
    onClose,
  )
  // Only active types can be chosen; keep the current parent of an edited row visible.
  const options = types.filter((x) => x.is_active || x.id === typeId)
  return (
    <EditDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={row ? t.cfgEditActivity : t.cfgAddActivity}
      busy={save.isPending}
      error={error ?? errMessage(save.error)}
      onSubmit={() => {
        if (!typeId) return setError(t.selectOption)
        if (!name.trim()) return setError(t.requiredField)
        setError(undefined)
        save.mutate({ business_type_id: typeId, name: name.trim(), is_active: active })
      }}
    >
      <SelectField label={t.cfgSelectType} required value={typeId} options={options.map((x) => ({ value: x.id, label: x.name }))} onChange={(e) => setTypeId(e.target.value)} />
      <TextField label={t.cfgActivityName} required maxLength={120} value={name} onChange={(e) => setName(e.target.value)} />
      <Switch checked={active} onChange={setActive} label={t.cfgActive} />
    </EditDialog>
  )
}

// ---- Dropdown lists ----

function DropdownListsTab() {
  const [chosen, setChosen] = useState('')
  const [editing, setEditing] = useState<ConfigOption | 'new' | null>(null)
  const categories = useQuery({
    queryKey: adminKeys.categories,
    queryFn: ({ signal }) => api.get<ConfigCategory[]>('/api/admin/config-categories', undefined, signal),
    staleTime: 10 * 60_000,
  })
  const category = chosen || categories.data?.[0]?.key || ''
  const query = useQuery({
    queryKey: adminKeys.options(category),
    queryFn: ({ signal }) => api.get<ConfigOption[]>('/api/admin/config-options', { category }, signal),
    enabled: !!category,
  })
  if (categories.isError) return <ErrorState error={categories.error} onRetry={() => categories.refetch()} />
  if (categories.isPending) return <Spinner className="mx-auto my-10" label={t.loading} />
  return (
    <>
      <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-end">
        <SelectField
          className="flex-1"
          label={t.cfgSelectList}
          required
          value={category}
          options={categories.data.map((c) => ({ value: c.key, label: c.label }))}
          onChange={(e) => setChosen(e.target.value)}
        />
        {category && (
          <Button icon={<Plus className="size-5" />} onClick={() => setEditing('new')}>
            {t.cfgAddOption}
          </Button>
        )}
      </div>
      <ListBody
        query={query}
        empty={t.cfgNoOptions}
        render={(row) => (
          <RowCard key={row.id} icon={row.sort_order} title={row.name} trailing={<StatusPill active={row.is_active} />} onEdit={() => setEditing(row)} />
        )}
      />
      {editing && <OptionForm key={editing === 'new' ? 'new' : editing.id} row={editing === 'new' ? null : editing} category={category} onClose={() => setEditing(null)} />}
    </>
  )
}

function OptionForm({ row, category, onClose }: { row: ConfigOption | null; category: string; onClose: () => void }) {
  const [name, setName] = useState(row?.name ?? '')
  const [sort, setSort] = useState(String(row?.sort_order ?? 0))
  const [active, setActive] = useState(row?.is_active ?? true)
  const [error, setError] = useState<string>()
  const save = useSave(
    (body: { name: string; is_active: boolean; sort_order: number }) =>
      row ? api.put(`/api/admin/config-options/${row.id}`, body) : api.post('/api/admin/config-options', { category, ...body }),
    onClose,
  )
  return (
    <EditDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={row ? t.cfgEditOption : t.cfgAddOption}
      busy={save.isPending}
      error={error ?? errMessage(save.error)}
      onSubmit={() => {
        if (!name.trim()) return setError(t.requiredField)
        setError(undefined)
        save.mutate({ name: name.trim(), is_active: active, sort_order: Number.parseInt(sort, 10) || 0 })
      }}
    >
      <TextField label={t.cfgOptionName} required autoFocus maxLength={120} value={name} onChange={(e) => setName(e.target.value)} />
      <TextField label={t.cfgSortOrder} inputMode="numeric" maxLength={5} value={sort} onChange={(e) => setSort(e.target.value.replace(/[^\d-]/g, ''))} />
      <Switch checked={active} onChange={setActive} label={t.cfgActive} />
    </EditDialog>
  )
}

// ---- Interest rates ----

function InterestRatesTab() {
  const [editing, setEditing] = useState<ProductRate | null>(null)
  const query = useQuery({
    queryKey: adminKeys.rates,
    queryFn: ({ signal }) => api.get<ProductRate[]>('/api/admin/product-rates', undefined, signal),
  })
  return (
    <>
      <ListBody
        query={query}
        empty={t.cfgNoOptions}
        render={(row) => (
          <RowCard
            key={row.requirement}
            icon={<Percent className="size-5" />}
            title={requirementLabel(row.requirement)}
            trailing={<span className="font-bold text-navy-dark tabular-nums">{row.annual_rate_pct.toFixed(2)} %</span>}
            onEdit={() => setEditing(row)}
          />
        )}
      />
      {editing && <RateForm key={editing.requirement} row={editing} onClose={() => setEditing(null)} />}
    </>
  )
}

function RateForm({ row, onClose }: { row: ProductRate; onClose: () => void }) {
  const [rate, setRate] = useState(row.annual_rate_pct.toFixed(2))
  const [error, setError] = useState<string>()
  const save = useSave((value: number) => api.put(`/api/admin/product-rates/${row.requirement}`, { annual_rate_pct: value }), onClose)
  return (
    <EditDialog
      open
      onOpenChange={(o) => !o && onClose()}
      title={requirementLabel(row.requirement)}
      busy={save.isPending}
      error={error ?? errMessage(save.error)}
      onSubmit={() => {
        const value = Number(rate.trim())
        if (!rate.trim() || Number.isNaN(value) || value < 0 || value > 100) return setError(t.cfgRateRangeError)
        setError(undefined)
        save.mutate(value)
      }}
    >
      <TextField label={`${t.cfgRateLabel} (%)`} autoFocus inputMode="decimal" maxLength={6} value={rate} onChange={(e) => setRate(e.target.value.replace(/[^\d.]/g, ''))} />
    </EditDialog>
  )
}
