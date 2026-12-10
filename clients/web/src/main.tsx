import React from 'react'
// Brand fonts, bundled with the app (works air-gapped; no font CDN)
import '@fontsource-variable/archivo/wght.css'
import '@fontsource/ibm-plex-sans/400.css'
import '@fontsource/ibm-plex-sans/500.css'
import '@fontsource/ibm-plex-sans/600.css'
import '@fontsource/ibm-plex-sans/700.css'
import '@fontsource/ibm-plex-mono/400.css'
import '@fontsource/ibm-plex-mono/500.css'
import ReactDOM from 'react-dom/client'
import { BrowserRouter } from 'react-router-dom'
import App from './App'
import { ColorSchemeProvider } from './contexts/ColorSchemeContext'
import { basePath } from './config/basePath'
import { reloadOnce } from './routing/lazyScreen'

// Vite's preload of a lazy chunk's deps failed (a redeploy removed them): reload once
// for the new build; past the guard, let the error reach the root ErrorBoundary.
window.addEventListener('vite:preloadError', (event) => {
  if (reloadOnce()) event.preventDefault()
})

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <BrowserRouter basename={basePath}>
      <ColorSchemeProvider>
        <App />
      </ColorSchemeProvider>
    </BrowserRouter>
  </React.StrictMode>,
)
