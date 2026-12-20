import clsx from 'clsx'
import { useId } from 'react'

/** The gold "AG" monogram, with the AG CAPITAL CONNECT name below when showName is set. */
export function AgLogo({ size = 72, showName = true, light = true, className }: { size?: number; showName?: boolean; light?: boolean; className?: string }) {
  const gradient = useId()
  return (
    <div className={clsx('inline-flex flex-col items-center', className)} role="img" aria-label="AG Capital Connect">
      <svg width={size * 1.3} height={size} viewBox="0 0 130 100" aria-hidden>
        <defs>
          <linearGradient id={gradient} x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#e9cf8b" />
            <stop offset="50%" stopColor="#c9a24d" />
            <stop offset="100%" stopColor="#a9822f" />
          </linearGradient>
        </defs>
        <text
          x="65"
          y="52"
          textAnchor="middle"
          dominantBaseline="central"
          fontSize="92"
          fontWeight="300"
          letterSpacing="-7"
          fill={`url(#${gradient})`}
          fontFamily="Inter Variable, system-ui, sans-serif"
        >
          AG
        </text>
      </svg>
      {showName && (
        <div
          aria-hidden
          className={clsx('text-center leading-tight font-semibold', light ? 'text-white' : 'text-navy-dark')}
          style={{ fontSize: size * 0.3, letterSpacing: size * 0.06, marginTop: size * 0.18 }}
        >
          AG CAPITAL
          <br />
          CONNECT
        </div>
      )}
    </div>
  )
}

/** Navy panel with soft gold waves along the bottom, as on the mobile sign-in screens. */
export function NavyBackground({ className, children }: { className?: string; children: React.ReactNode }) {
  return (
    <div className={clsx('relative overflow-hidden bg-gradient-to-b from-navy to-navy-dark', className)}>
      <svg className="pointer-events-none absolute inset-x-0 bottom-0 h-40 w-full opacity-40" viewBox="0 0 400 160" preserveAspectRatio="none" aria-hidden>
        <path d="M0 110 C 80 70, 160 150, 240 110 S 360 80, 400 100" fill="none" stroke="#c9a24d" strokeWidth="1.2" />
        <path d="M0 125 C 90 90, 170 160, 250 125 S 360 100, 400 118" fill="none" stroke="#c9a24d" strokeWidth="1" />
        <path d="M0 140 C 100 110, 180 170, 260 140 S 360 120, 400 136" fill="none" stroke="#c9a24d" strokeWidth="0.8" />
      </svg>
      <div className="relative">{children}</div>
    </div>
  )
}
