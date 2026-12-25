# Klangfuzzis GitHub Dark

GitHub Dark UserCSS theme for [klangfuzzis.de](https://www.klangfuzzis.de/) on XenForo 2.3 (base style `Klangfuzzi Dark`).

## Preview

All screenshots use synthetic demo accounts and posts with no real forum user data.

### Forum overview

![Forum overview](assets/preview-forum.png)

### Thread view

![Thread view](assets/preview-thread.png)

## What changes

- Replaces the gray `#141414`/`#282828` palette and gray gradients with GitHub Primer Dark colors (`#010409` header and footer, `#0d1117` page canvas and list rows, `#161b22` card headers and post bodies, `#21262d` secondary buttons).
- Replaces beveled four-color borders with uniform `1px solid #30363d` borders and `6px` corners.
- Marks unread forums, threads, and direct messages with bold `#f0f6fc` titles, a `7px` `#2f81f7` dot, and bright icons, while read titles stay legible in `#e6edf3`.
- Keeps navigation tabs fixed in width and height across page switches and frames the top-right account and search buttons like the GitHub header.
- Verified across 15 contrast pairs (`16.02:1` primary text on canvas, `6.50:1` muted metadata on canvas, `5.41:1` primary CTA button).

## Install in Stylus

1. Switch the forum footer style chooser on `klangfuzzis.de` to **Klangfuzzi Dark**.
2. Install the [Stylus](https://add0n.com/stylus.html) browser extension.
3. Open [klangfuzzis-github-dark.user.css](https://raw.githubusercontent.com/lappesj/klangfuzzis-github-dark/main/klangfuzzis-github-dark.user.css) and click **Install style**. You can also paste the file contents into Stylus in UserCSS mode.

## Local preview and verification

Run the contrast and token check:

```powershell
powershell -ExecutionPolicy Bypass -File .\verify-theme.ps1
```

Start the local reverse-proxy preview server with a Before/After toggle:

```powershell
powershell -ExecutionPolicy Bypass -File .\preview-server.ps1 -Port 8765
```

Then open `http://localhost:8765/`.
