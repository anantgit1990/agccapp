import { formatAmountInput, formatPhone, inrCompact, isValidMobile, parseAmount } from './format'

describe('amounts', () => {
  it('groups digits the Indian way as the user types', () => {
    expect(formatAmountInput('2500000')).toBe('25,00,000')
    expect(formatAmountInput('₹ 1,00,00,000')).toBe('1,00,00,000')
    expect(formatAmountInput('00042')).toBe('42')
    expect(formatAmountInput('abc')).toBe('')
  })

  it('caps the number of digits', () => {
    expect(formatAmountInput('12345678901', 10)).toBe('1,23,45,67,890')
  })

  it('parses grouped text back to a number', () => {
    expect(parseAmount('25,00,000')).toBe(2_500_000)
    expect(parseAmount('')).toBeNull()
  })

  it('abbreviates to lakh and crore', () => {
    expect(inrCompact(2_500_000)).toBe('₹25L')
    expect(inrCompact(12_000_000)).toBe('₹1.2Cr')
    expect(inrCompact(100_000)).toBe('₹1L')
    expect(inrCompact(85_000)).toBe('₹85K')
    expect(inrCompact(999)).toBe('₹999')
  })
})

describe('mobile numbers', () => {
  it('accepts 10-digit Indian mobiles starting 6-9', () => {
    expect(isValidMobile('9876543210')).toBe(true)
    expect(isValidMobile('5876543210')).toBe(false)
    expect(isValidMobile('987654321')).toBe(false)
  })

  it('formats +91 numbers for display', () => {
    expect(formatPhone('+919876543210')).toBe('+91 98765 43210')
    expect(formatPhone(null)).toBe('—')
  })
})
