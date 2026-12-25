param(
    [int]$Port = 8765,
    [string]$ProjectDir = $PSScriptRoot
)

Add-Type -AssemblyName System.Net.Http
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

$localOrigin = "http://localhost:$Port"
$upstreamOrigin = "https://www.klangfuzzis.de"
$userCssPath = Join-Path $ProjectDir "klangfuzzis-github-dark.user.css"

$handler = New-Object System.Net.Http.HttpClientHandler
$handler.AllowAutoRedirect = $false
$handler.UseCookies = $false
$handler.AutomaticDecompression = [System.Net.DecompressionMethods]::GZip -bor [System.Net.DecompressionMethods]::Deflate

$client = New-Object System.Net.Http.HttpClient($handler)
$client.Timeout = [TimeSpan]::FromSeconds(25)

function Get-ThemeCss {
    $raw = Get-Content -Path $userCssPath -Raw -Encoding UTF8
    $m = [regex]::Match($raw, '@-moz-document[^{]+\{([\s\S]*)\}\s*$')
    if ($m.Success) { return $m.Groups[1].Value }
    return $raw
}

function Rewrite-Urls([string]$text) {
    $text = $text.Replace("https://www.klangfuzzis.de", $localOrigin)
    $text = $text.Replace("http://www.klangfuzzis.de", $localOrigin)
    $text = $text.Replace("//www.klangfuzzis.de", "//localhost:$Port")
    $text = $text.Replace("https:\/\/www.klangfuzzis.de", "http:\/\/localhost:$Port")
    $text = $text.Replace("http:\/\/www.klangfuzzis.de", "http:\/\/localhost:$Port")
    return $text
}

function Inject-Theme([string]$html) {
    $headInject = @"
<link id="kf-github-dark-link" rel="stylesheet" href="/__kf_theme.css">
<script>
try {
    if (localStorage.getItem('kf_preview_original') === '1') {
        document.getElementById('kf-github-dark-link').disabled = true;
    }
} catch (e) {}
</script>
<style id="kf-preview-ui-style">
#kf-preview-bar {
    position: fixed;
    right: 16px;
    top: 10px;
    z-index: 999999;
    display: flex;
    align-items: center;
    gap: 6px;
}
#kf-preview-bar button {
    padding: 6px 12px;
    border-radius: 6px;
    border: 1px solid rgba(240, 246, 252, 0.15);
    background: #1f7a30;
    color: #ffffff;
    cursor: pointer;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Helvetica, Arial, sans-serif;
    font-size: 12px;
    font-weight: 600;
    box-shadow: 0 4px 14px rgba(1, 4, 9, 0.7);
}
#kf-preview-bar button.is-original {
    background: #21262d;
    border-color: #30363d;
    color: #e6edf3;
}
</style>
"@
    $bodyInject = @"
<div id="kf-preview-bar">
    <button id="kf-toggle-theme" type="button">Theme: GitHub Dark</button>
</div>
<script>
(function () {
    var link = document.getElementById('kf-github-dark-link');
    var btn = document.getElementById('kf-toggle-theme');
    if (!link || !btn) return;
    function sync() {
        if (link.disabled) {
            btn.textContent = 'Theme: Original Dark';
            btn.classList.add('is-original');
        } else {
            btn.textContent = 'Theme: GitHub Dark';
            btn.classList.remove('is-original');
        }
    }
    sync();
    btn.addEventListener('click', function () {
        link.disabled = !link.disabled;
        try { localStorage.setItem('kf_preview_original', link.disabled ? '1' : '0'); } catch (e) {}
        sync();
    });
})();
</script>
"@
    $html = [regex]::Replace($html, '</head>', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) "$headInject`n</head>" }, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase, [TimeSpan]::FromSeconds(2))
    $html = [regex]::Replace($html, '</body>', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) "$bodyInject`n</body>" }, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase, [TimeSpan]::FromSeconds(2))
    return $html
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("$localOrigin/")
$listener.Start()
Write-Output "READY $localOrigin/"

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $req = $ctx.Request
        $res = $ctx.Response

        try {
            $rawUrl = $req.RawUrl
            if ($rawUrl -eq '/__kf_theme.css' -or $rawUrl.StartsWith('/__kf_theme.css?')) {
                $bytes = [System.Text.Encoding]::UTF8.GetBytes((Get-ThemeCss))
                $res.StatusCode = 200
                $res.ContentType = "text/css; charset=utf-8"
                $res.Headers.Add("Cache-Control", "no-store")
                $res.ContentLength64 = $bytes.Length
                $res.OutputStream.Write($bytes, 0, $bytes.Length)
                continue
            }

            $targetUrl = "$upstreamOrigin$rawUrl"
            $method = New-Object System.Net.Http.HttpMethod($req.HttpMethod)
            $upReq = New-Object System.Net.Http.HttpRequestMessage($method, $targetUrl)

            $ua = $req.UserAgent
            if (-not $ua) { $ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" }
            $null = $upReq.Headers.TryAddWithoutValidation("User-Agent", $ua)

            if ($req.Headers["Accept"]) { $null = $upReq.Headers.TryAddWithoutValidation("Accept", $req.Headers["Accept"]) }
            if ($req.Headers["Accept-Language"]) { $null = $upReq.Headers.TryAddWithoutValidation("Accept-Language", $req.Headers["Accept-Language"]) }
            if ($req.Headers["X-Requested-With"]) { $null = $upReq.Headers.TryAddWithoutValidation("X-Requested-With", $req.Headers["X-Requested-With"]) }
            if ($req.Headers["Referer"]) {
                $ref = $req.Headers["Referer"].Replace($localOrigin, $upstreamOrigin)
                $null = $upReq.Headers.TryAddWithoutValidation("Referer", $ref)
            }
            if ($req.Headers["Origin"]) {
                $null = $upReq.Headers.TryAddWithoutValidation("Origin", $upstreamOrigin)
            }

            $cookieHeader = $req.Headers["Cookie"]
            if ($cookieHeader) {
                $cookieHeader = [regex]::Replace($cookieHeader, '(^|;\s*)xf_style_id=[^;]*', '')
                $cookieHeader = $cookieHeader.Trim(';', ' ')
                if ($cookieHeader) { $cookieHeader = "xf_style_id=5; $cookieHeader" } else { $cookieHeader = "xf_style_id=5" }
            } else {
                $cookieHeader = "xf_style_id=5"
            }
            $null = $upReq.Headers.TryAddWithoutValidation("Cookie", $cookieHeader)

            if ($req.HasEntityBody) {
                $ms = New-Object System.IO.MemoryStream
                $req.InputStream.CopyTo($ms)
                $bodyBytes = $ms.ToArray()
                $upReq.Content = New-Object System.Net.Http.ByteArrayContent(,$bodyBytes)
                if ($req.ContentType) {
                    $null = $upReq.Content.Headers.TryAddWithoutValidation("Content-Type", $req.ContentType)
                }
            }

            $upRes = $client.SendAsync($upReq).GetAwaiter().GetResult()
            $res.StatusCode = [int]$upRes.StatusCode

            if ($upRes.Headers.Location) {
                $loc = $upRes.Headers.Location.ToString()
                $loc = $loc.Replace($upstreamOrigin, $localOrigin)
                $res.Headers.Add("Location", $loc)
            }

            $setCookies = $null
            if ($upRes.Headers.TryGetValues("Set-Cookie", [ref]$setCookies)) {
                foreach ($sc in $setCookies) {
                    $clean = [regex]::Replace($sc, ';\s*Domain=[^;]*', '', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    $clean = [regex]::Replace($clean, ';\s*Secure\b', '', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    $clean = [regex]::Replace($clean, ';\s*SameSite=None', '; SameSite=Lax', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    $res.Headers.Add("Set-Cookie", $clean)
                }
            }

            $ct = ""
            if ($upRes.Content -and $upRes.Content.Headers.ContentType) {
                $ct = $upRes.Content.Headers.ContentType.ToString()
                $res.ContentType = $ct
            }

            $rawBytes = $upRes.Content.ReadAsByteArrayAsync().GetAwaiter().GetResult()
            $outBytes = $rawBytes

            if ($ct -match 'text/html') {
                $html = [System.Text.Encoding]::UTF8.GetString($rawBytes)
                $html = Rewrite-Urls $html
                $html = Inject-Theme $html
                $outBytes = [System.Text.Encoding]::UTF8.GetBytes($html)
                $res.ContentType = "text/html; charset=utf-8"
                $res.Headers.Add("Cache-Control", "no-store")
            } elseif ($ct -match 'application/json') {
                $json = [System.Text.Encoding]::UTF8.GetString($rawBytes)
                $json = Rewrite-Urls $json
                $outBytes = [System.Text.Encoding]::UTF8.GetBytes($json)
                $res.ContentType = "application/json; charset=utf-8"
                $res.Headers.Add("Cache-Control", "no-store")
            } elseif ($ct -match 'text/css') {
                $css = [System.Text.Encoding]::UTF8.GetString($rawBytes)
                $css = Rewrite-Urls $css
                $outBytes = [System.Text.Encoding]::UTF8.GetBytes($css)
                $res.ContentType = "text/css; charset=utf-8"
            }

            $res.ContentLength64 = $outBytes.Length
            if ($outBytes.Length -gt 0 -and $req.HttpMethod -ne "HEAD") {
                $res.OutputStream.Write($outBytes, 0, $outBytes.Length)
            }
            $upRes.Dispose()
            $upReq.Dispose()
        } catch {
            try {
                $res.StatusCode = 502
                $errBytes = [System.Text.Encoding]::UTF8.GetBytes("Proxy error: $($_.Exception.Message)")
                $res.ContentType = "text/plain; charset=utf-8"
                $res.ContentLength64 = $errBytes.Length
                $res.OutputStream.Write($errBytes, 0, $errBytes.Length)
            } catch {}
        } finally {
            try { $res.OutputStream.Close() } catch {}
        }
    }
} finally {
    $listener.Stop()
    $client.Dispose()
}
