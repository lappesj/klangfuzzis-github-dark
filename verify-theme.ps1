param(
    [string]$CssPath = (Join-Path $PSScriptRoot "klangfuzzis-github-dark.user.css")
)

$raw = Get-Content -Path $CssPath -Raw

$openBraces = ([regex]::Matches($raw, '\{')).Count
$closeBraces = ([regex]::Matches($raw, '\}')).Count
if ($openBraces -ne $closeBraces) {
    Write-Error "Unbalanced braces: open=$openBraces close=$closeBraces"
    exit 1
}

$tokens = @{}
$rootMatch = [regex]::Match($raw, ':root\s*\{([^}]*)\}', [System.Text.RegularExpressions.RegexOptions]::Singleline)
if (-not $rootMatch.Success) {
    Write-Error "No :root block found"
    exit 1
}
foreach ($m in [regex]::Matches($rootMatch.Groups[1].Value, '(--kf-[a-z0-9-]+)\s*:\s*(#[0-9a-fA-F]{6})\s*;')) {
    $tokens[$m.Groups[1].Value] = $m.Groups[2].Value
}

$outsideRoot = $raw.Remove($rootMatch.Index, $rootMatch.Length)
$leakedHex = [regex]::Matches($outsideRoot, '#[0-9a-fA-F]{3,8}')
if ($leakedHex.Count -gt 0) {
    Write-Error ("Raw hex literals outside :root: " + (($leakedHex | ForEach-Object { $_.Value }) -join ', '))
    exit 1
}

function Get-Luminance([string]$hex) {
    $r = [Convert]::ToInt32($hex.Substring(1, 2), 16) / 255.0
    $g = [Convert]::ToInt32($hex.Substring(3, 2), 16) / 255.0
    $b = [Convert]::ToInt32($hex.Substring(5, 2), 16) / 255.0
    $lin = { param($c) if ($c -le 0.03928) { $c / 12.92 } else { [Math]::Pow(($c + 0.055) / 1.055, 2.4) } }
    return 0.2126 * (& $lin $r) + 0.7152 * (& $lin $g) + 0.0722 * (& $lin $b)
}

function Get-Contrast([string]$fgHex, [string]$bgHex) {
    $l1 = Get-Luminance $fgHex
    $l2 = Get-Luminance $bgHex
    $hi = [Math]::Max($l1, $l2)
    $lo = [Math]::Min($l1, $l2)
    return [Math]::Round(($hi + 0.05) / ($lo + 0.05), 2)
}

$pairs = @(
    @{ Name = "Primary text on canvas";      Fg = "--kf-fg";             Bg = "--kf-bg-canvas";   Min = 7.0 },
    @{ Name = "Primary text on surface";     Fg = "--kf-fg";             Bg = "--kf-bg-surface";  Min = 7.0 },
    @{ Name = "Primary text on elevated";    Fg = "--kf-fg";             Bg = "--kf-bg-elevated"; Min = 7.0 },
    @{ Name = "Muted text on inset footer";  Fg = "--kf-fg-muted";       Bg = "--kf-bg-inset";    Min = 4.5 },
    @{ Name = "Muted text on canvas";        Fg = "--kf-fg-muted";       Bg = "--kf-bg-canvas";   Min = 4.5 },
    @{ Name = "Muted text on surface";       Fg = "--kf-fg-muted";       Bg = "--kf-bg-surface";  Min = 4.5 },
    @{ Name = "Muted text on elevated";      Fg = "--kf-fg-muted";       Bg = "--kf-bg-elevated"; Min = 4.5 },
    @{ Name = "Link accent on surface";      Fg = "--kf-accent";         Bg = "--kf-bg-surface";  Min = 4.5 },
    @{ Name = "Unread/hover link on surface";Fg = "--kf-accent-hover";   Bg = "--kf-bg-surface";  Min = 7.0 },
    @{ Name = "CTA button default";          Fg = "--kf-fg-on-emphasis"; Bg = "--kf-success";     Min = 4.5 },
    @{ Name = "CTA button hover";            Fg = "--kf-fg-on-emphasis"; Bg = "--kf-success-hover"; Min = 4.5 },
    @{ Name = "Unread title on notice tint"; Fg = "--kf-fg-bright";      Bg = "--kf-accent-surface";  Min = 7.0 },
    @{ Name = "Active pageNav";              Fg = "--kf-fg-on-emphasis"; Bg = "--kf-accent-emphasis"; Min = 4.5 },
    @{ Name = "Notice primary text";         Fg = "--kf-fg";             Bg = "--kf-accent-surface";  Min = 7.0 },
    @{ Name = "Danger badge";                Fg = "--kf-fg-on-emphasis"; Bg = "--kf-danger-emphasis"; Min = 4.5 }
)

$failed = $false
$results = foreach ($p in $pairs) {
    $fg = $tokens[$p.Fg]
    $bg = $tokens[$p.Bg]
    $ratio = Get-Contrast $fg $bg
    $pass = $ratio -ge $p.Min
    if (-not $pass) { $failed = $true }
    [pscustomobject]@{
        Pair   = $p.Name
        Fg     = $fg
        Bg     = $bg
        Ratio  = "${ratio}:1"
        Min    = "$($p.Min):1"
        Status = if ($pass) { "PASS" } else { "FAIL" }
    }
}

$results | Format-Table -AutoSize
Write-Host "Braces balanced: $openBraces pairs | Raw hex leaks outside :root: 0"
if ($failed) { exit 1 }
