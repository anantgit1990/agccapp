import { t } from '@/i18n'

import { estimateEmi, PRODUCT_CONTENTS, productText } from './productContent'

describe('product content', () => {
  it('uses only text keys that exist', () => {
    const keys = Object.values(PRODUCT_CONTENTS).flatMap((c) =>
      (c.sections ?? []).flatMap((s) => [s.titleKey, s.subtitleKey, ...s.fields.flatMap((f) => [f.labelKey, f.hintKey])]),
    )
    for (const key of keys.filter(Boolean)) {
      expect(typeof (t as Record<string, unknown>)[key!], key).toBe('string')
      expect(productText(key)).not.toBe(key)
    }
  })

  it('points every dependency at a field of the same product', () => {
    for (const content of Object.values(PRODUCT_CONTENTS)) {
      const fields = (content.sections ?? []).flatMap((s) => s.fields)
      const names = new Set(fields.map((f) => f.key))
      for (const f of fields) if (f.dependsOnKey) expect(names.has(f.dependsOnKey), f.key).toBe(true)
    }
  })
})

describe('estimateEmi', () => {
  it('uses the longest year figure in the tenure', () => {
    // ₹10,00,000 over 10 years at 12%: the textbook ₹14,347.
    expect(estimateEmi(1_000_000, '5-10 years', 12)).toBe(14_347)
  })

  it('handles a zero rate and a missing tenure', () => {
    expect(estimateEmi(120_000, '1 year', 0)).toBe(10_000)
    expect(estimateEmi(120_000, undefined, 10)).toBeNull()
    expect(estimateEmi(120_000, 'Flexible', 10)).toBeNull()
  })
})
