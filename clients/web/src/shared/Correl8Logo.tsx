/* Correl8 brand mark and wordmark. The mark is two stacked ember rings (the
   "8"); the wordmark is lowercase "correl" + a bold "8" in Archivo, which is
   bundled with the app (no font CDN). The wordmark text follows currentColor
   so it works in both themes; the rings stay ember. */
import type { CSSProperties } from 'react'

interface LogoProps {
  className?: string
  style?: CSSProperties
}

const EMBER = 'var(--c8-ember, #F26A21)'

function Rings({ stroke = EMBER }: { stroke?: string }) {
  return (
    <>
      <circle cx="16" cy="10.5" r="4.5" fill="none" stroke={stroke} strokeWidth="2.6" />
      <circle cx="16" cy="21.5" r="5.5" fill="none" stroke={stroke} strokeWidth="2.6" />
    </>
  )
}

/** The rings alone, square, for small spots (chat avatar, dock header). */
export function Correl8Mark({ className, style }: LogoProps) {
  return (
    <svg
      className={className}
      style={style}
      viewBox="4 4.4 24 24"
      xmlns="http://www.w3.org/2000/svg"
      aria-hidden="true"
    >
      <Rings />
    </svg>
  )
}

/** App-icon tile + "correl8" wordmark. */
export function Correl8Logo({ className, style }: LogoProps) {
  return (
    <svg
      className={className}
      style={{ overflow: 'visible', ...style }}
      viewBox="0 0 146 32"
      xmlns="http://www.w3.org/2000/svg"
      role="img"
      aria-label="Correl8"
    >
      <rect width="32" height="32" rx="8" fill="#0A1322" />
      <Rings stroke="#F26A21" />
      <text
        x="41"
        y="24.5"
        fill="currentColor"
        fontFamily="var(--font-display, 'Archivo Variable', 'Archivo', sans-serif)"
        fontSize="27"
        fontWeight={760}
        letterSpacing="-0.6"
      >
        correl
        <tspan fontWeight={900} fill={EMBER}>8</tspan>
      </text>
    </svg>
  )
}
