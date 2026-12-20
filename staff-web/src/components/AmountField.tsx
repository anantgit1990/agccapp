import { TextField } from './ui'
import { formatAmountInput } from '@/lib/format'

/** Rupee amount with Indian digit grouping as you type (25,00,000). Value is the formatted text. */
export function AmountField({
  label,
  value,
  onChange,
  error,
  hint,
  required,
  disabled,
  maxDigits = 12,
  placeholder,
}: {
  label: string
  value: string
  onChange: (text: string) => void
  error?: string
  hint?: string
  required?: boolean
  disabled?: boolean
  maxDigits?: number
  placeholder?: string
}) {
  return (
    <TextField
      label={label}
      prefix="₹"
      inputMode="numeric"
      autoComplete="off"
      value={value}
      error={error}
      hint={hint}
      required={required}
      disabled={disabled}
      placeholder={placeholder}
      onChange={(e) => onChange(formatAmountInput(e.target.value, maxDigits))}
    />
  )
}
