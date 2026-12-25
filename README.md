# Klangfuzzis GitHub Dark

High-contrast GitHub Dark UserCSS theme for [klangfuzzis.de](https://www.klangfuzzis.de/) (XenForo 2.3, base style `Klangfuzzi Dark`).

## Features

- GitHub Primer Dark surface hierarchy (`#010409` header/footer, `#0d1117` page canvas and list rows, `#161b22` headers and post bodies, `#21262d` buttons and controls)
- Flat `1px solid #30363d` borders with `6px` radius instead of multi-tone beveled borders and gray gradients
- Calm unread indicator: bold `#f0f6fc` title with a `7px` `#2f81f7` blue dot and bright icon, while read rows stay muted `#9198a1`
- WCAG AA/AAA verified contrast across text, metadata, links, buttons, pagination, quotes, notices, and Froala editor controls

## Install in Stylus

1. Switch the forum footer style chooser on `klangfuzzis.de` to **Klangfuzzi Dark**.
2. Install the [Stylus](https://add0n.com/stylus.html) browser extension.
3. Open [klangfuzzis-github-dark.user.css](https://raw.githubusercontent.com/lappesj/klangfuzzis-github-dark/main/klangfuzzis-github-dark.user.css) and click **Install style** (or paste the file contents into Stylus in UserCSS mode).

## Local preview and verification

Run the WCAG contrast and token verifier:

```powershell
powershell -ExecutionPolicy Bypass -File .\verify-theme.ps1
```

Start the local reverse-proxy preview server with a live Before/After toggle:

```powershell
powershell -ExecutionPolicy Bypass -File .\preview-server.ps1 -Port 8765
```

Then open `http://localhost:8765/`.
