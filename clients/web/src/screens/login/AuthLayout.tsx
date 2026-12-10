import type { ReactNode } from 'react'
import '../../theme/tokens.css'
import '../../styles.css'
import '../../shell/shell.css'
import { Icon } from '../../shared/icons'
import { Correl8Logo } from '../../shared/Correl8Logo'
import { useColorScheme } from '../../contexts/ColorSchemeContext'

interface Props {
  screenLabel: string
  title: string
  subtitle: string
  // `info` renders the accent notice style instead of the error style
  message?: { text: string; info?: boolean }
  children?: ReactNode
  // A dialog over the whole page: outside the form pane, whose fade-in transform would pin a fixed overlay inside it
  overlay?: ReactNode
}

// The sign-in shell (brand panel + form pane) shared by sign-in, first-account
// creation, and password reset.
export default function AuthLayout({ screenLabel, title, subtitle, message, children, overlay }: Props) {
  const { scheme, setScheme } = useColorScheme()

  return (
    <div
      className={`soc-console auth-root ${scheme === 'light' ? 'vg-light' : 'vg-dark'}`}
      data-theme={scheme}
    >
      <div className="auth" data-screen-label={screenLabel}>
        <button
          className="auth-theme"
          type="button"
          onClick={() => setScheme(scheme === 'dark' ? 'light' : 'dark')}
          aria-label={scheme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'}
          title={scheme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode'}
        >
          <Icon name={scheme === 'dark' ? 'sun' : 'moon'} size={17} />
        </button>

        {/* ---------- brand panel ---------- */}
        <section className="brand">
          <div className="brand-top">
            <Correl8Logo className="auth-logo" />
          </div>

          <div className="brand-body">
            <h1>Alerts in. Decisions out. Humans approve.</h1>
            <p>Agentic SOC on the SIEM you already run.</p>
          </div>
        </section>

        {/* ---------- form panel ---------- */}
        <section className="auth-pane">
          <div className="form-wrap">
            {title && (
              <header>
                <h2>{title}</h2>
                <p>{subtitle}</p>
              </header>
            )}

            {message?.text && (
              <div className={`auth-error${message.info ? ' info' : ''}`} role="alert">
                <Icon name={message.info ? 'info' : 'alert'} size={15} />
                <span>{message.text}</span>
              </div>
            )}

            {children}
          </div>
        </section>
      </div>
      {overlay}
    </div>
  )
}
