<#
.SYNOPSIS
    Validates a Marp slide deck markdown file for common issues.

.DESCRIPTION
    Parses a Marp-compatible markdown file, splits it into slides, and
    checks each slide for content overflow, missing directives, and
    other common problems. Optionally exports flagged slides as PNGs
    for visual inspection.

.PARAMETER Path
    Path to the Marp markdown file to validate.

.PARAMETER MaxContentLines
    Maximum estimated visual lines per slide before warning. Default: 14.

.PARAMETER MaxCodeLines
    Maximum lines in a single code block before warning. Default: 10.

.PARAMETER MaxTableRows
    Maximum rows in a single table before warning. Default: 6.

.PARAMETER ExportImages
    If set, exports all slides as PNG images for visual inspection.
    Requires Marp CLI and a browser (Chrome/Edge/Firefox).

.PARAMETER OutputDir
    Directory for exported PNG images. Default: temp directory.

.EXAMPLE
    .\Validate-MarpSlides.ps1 -Path .\slides.md
    .\Validate-MarpSlides.ps1 -Path .\slides.md -ExportImages
    .\Validate-MarpSlides.ps1 -Path .\slides.md -MaxContentLines 12
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Path,

    [int]$MaxContentLines = 14,
    [int]$MaxCodeLines = 10,
    [int]$MaxTableRows = 6,
    [switch]$ExportImages,
    [string]$OutputDir
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Path)) {
    Write-Error "File not found: $Path"
    return
}

$content = Get-Content $Path -Raw
$fileName = [System.IO.Path]::GetFileNameWithoutExtension($Path)

# --- Parse frontmatter and slides ---

# Strip YAML frontmatter
$body = $content
if ($content -match '(?s)\A---\r?\n(.+?)\r?\n---\r?\n(.*)') {
    $frontmatter = $Matches[1]
    $body = $Matches[2]
}

# Split on slide separators (--- on its own line, not inside code blocks)
$rawSlides = @()
$currentSlide = ''
$inCodeBlock = $false

foreach ($line in ($body -split '\r?\n')) {
    if ($line -match '^```') {
        $inCodeBlock = -not $inCodeBlock
    }

    if (-not $inCodeBlock -and $line -match '^\s*---\s*$') {
        if ($currentSlide.Trim()) {
            $rawSlides += $currentSlide
        }
        $currentSlide = ''
    }
    else {
        $currentSlide += "$line`n"
    }
}
if ($currentSlide.Trim()) {
    $rawSlides += $currentSlide
}

# --- Analyze each slide ---

$issues = @()
$slideNum = 0

foreach ($slide in $rawSlides) {
    $slideNum++
    $lines = $slide -split '\r?\n'

    # Extract title (first H1)
    $title = ''
    foreach ($l in $lines) {
        if ($l -match '^#\s+(.+)') {
            $title = $Matches[1] -replace '[<!--_\s].*', '' # strip directives
            $title = $title.Trim()
            if ($title) { break }
        }
    }
    if (-not $title) { $title = "(untitled)" }

    # Detect slide class from directives
    $slideClass = ''
    if ($slide -match '_class:\s*(\w+)') {
        $slideClass = $Matches[1]
    }

    # Detect two-column layout — visual height is max(col) not sum(cols)
    $hasTwoCol = $slide -match 'class="two-col"'

    # Skip divider/title slides — they're intentionally sparse
    if ($slideClass -in @('title', 'divider')) {
        continue
    }

    # --- Count visual content lines ---
    $visualLines = 0
    $inCode = $false
    $codeBlockLines = 0
    $codeBlockStart = 0
    $tableRows = 0
    $inTable = $false

    foreach ($l in $lines) {
        $trimmed = $l.Trim()

        # Skip HTML comments (speaker notes)
        if ($trimmed -match '^<!--') { $inComment = $true }
        if ($inComment) {
            if ($trimmed -match '-->') { $inComment = $false }
            continue
        }

        # Skip Marp directives
        if ($trimmed -match '^<!--\s*_') { continue }

        # Skip blank lines (they add ~0.3 visual lines, not a full line)
        if (-not $trimmed) { continue }

        # Skip HTML div tags (layout markers, not content)
        if ($trimmed -match '^</?div') { continue }
        if ($trimmed -match '^</div>') { continue }

        # Code blocks
        if ($trimmed -match '^```') {
            if (-not $inCode) {
                $inCode = $true
                $codeBlockLines = 0
                $codeBlockStart = $visualLines
            }
            else {
                $inCode = $false
                if ($codeBlockLines -gt $MaxCodeLines) {
                    $issues += [PSCustomObject]@{
                        Slide   = $slideNum
                        Title   = $title
                        Level   = 'WARN'
                        Message = "Code block has $codeBlockLines lines (max $MaxCodeLines)"
                    }
                }
                $codeBlockLines = 0
            }
            $visualLines++
            continue
        }

        if ($inCode) {
            $codeBlockLines++
            $visualLines++
            continue
        }

        # Tables
        if ($trimmed -match '^\|') {
            if (-not $inTable) {
                $inTable = $true
                $tableRows = 0
            }
            # Skip separator row (|---|---|)
            if ($trimmed -match '^\|[\s\-:|]+\|$') { continue }
            $tableRows++
            $visualLines++
            continue
        }
        elseif ($inTable) {
            $inTable = $false
            if ($tableRows -gt $MaxTableRows) {
                $issues += [PSCustomObject]@{
                    Slide   = $slideNum
                    Title   = $title
                    Level   = 'WARN'
                    Message = "Table has $tableRows rows (max $MaxTableRows)"
                }
            }
            $tableRows = 0
        }

        # Headings take ~1.5 visual lines
        if ($trimmed -match '^#{1,3}\s') {
            $visualLines += 1.5
            continue
        }

        # Everything else: 1 visual line
        $visualLines++
    }

    # Check trailing table
    if ($inTable -and $tableRows -gt $MaxTableRows) {
        $issues += [PSCustomObject]@{
            Slide   = $slideNum
            Title   = $title
            Level   = 'WARN'
            Message = "Table has $tableRows rows (max $MaxTableRows)"
        }
    }

    # Check total visual lines
    # Two-column layouts render side-by-side; estimate ~55% of counted lines
    $effectiveLines = if ($hasTwoCol) { [math]::Round($visualLines * 0.55) } else { $visualLines }
    if ($effectiveLines -gt $MaxContentLines) {
        $level = if ($effectiveLines -gt ($MaxContentLines + 4)) { 'ERROR' } else { 'WARN' }
        $colNote = if ($hasTwoCol) { " (two-col adjusted from ~$([math]::Round($visualLines)))" } else { '' }
        $issues += [PSCustomObject]@{
            Slide   = $slideNum
            Title   = $title
            Level   = $level
            Message = "~$([math]::Round($effectiveLines)) visual lines (max $MaxContentLines)$colNote"
        }
    }
}

# --- Global checks ---

# Check for marp: true in frontmatter
if ($frontmatter -and $frontmatter -notmatch 'marp:\s*true') {
    $issues += [PSCustomObject]@{
        Slide   = 0
        Title   = '(frontmatter)'
        Level   = 'ERROR'
        Message = "Missing 'marp: true' in YAML frontmatter"
    }
}

# Check first slide has paginate false
if ($rawSlides.Count -gt 0 -and $rawSlides[0] -notmatch '_paginate:\s*false') {
    $issues += [PSCustomObject]@{
        Slide   = 1
        Title   = '(title slide)'
        Level   = 'INFO'
        Message = "Title slide missing '<!-- _paginate: false -->'"
    }
}

# --- Report ---

$totalSlides = $slideNum
Write-Host ""
Write-Host "  Marp Slide Validation: $fileName" -ForegroundColor Cyan
Write-Host "  $totalSlides slides analyzed" -ForegroundColor DarkGray
Write-Host ""

if ($issues.Count -eq 0) {
    Write-Host "  ✅ No issues found!" -ForegroundColor Green
}
else {
    $errors = ($issues | Where-Object Level -eq 'ERROR').Count
    $warns  = ($issues | Where-Object Level -eq 'WARN').Count
    $infos  = ($issues | Where-Object Level -eq 'INFO').Count

    foreach ($issue in $issues | Sort-Object Slide) {
        $color = switch ($issue.Level) {
            'ERROR' { 'Red' }
            'WARN'  { 'Yellow' }
            'INFO'  { 'DarkGray' }
        }
        $prefix = switch ($issue.Level) {
            'ERROR' { '❌' }
            'WARN'  { '⚠️' }
            'INFO'  { 'ℹ️' }
        }
        $slideLabel = if ($issue.Slide -eq 0) { 'Global' } else { "Slide $($issue.Slide)" }
        Write-Host "  $prefix $slideLabel [$($issue.Title)]: $($issue.Message)" -ForegroundColor $color
    }

    Write-Host ""
    $summary = @()
    if ($errors) { $summary += "$errors error(s)" }
    if ($warns)  { $summary += "$warns warning(s)" }
    if ($infos)  { $summary += "$infos info(s)" }
    Write-Host "  Summary: $($summary -join ', ')" -ForegroundColor $(if ($errors) { 'Red' } else { 'Yellow' })
}

# --- Optional image export ---

if ($ExportImages) {
    Write-Host ""
    Write-Host "  Exporting slides as PNG images..." -ForegroundColor Cyan

    if (-not $OutputDir) {
        $OutputDir = Join-Path ([System.IO.Path]::GetTempPath()) "marp-validate-$fileName"
    }
    if (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
    }

    $outPath = Join-Path $OutputDir "$fileName.png"
    $result = & npx @marp-team/marp-cli $Path --images png -o $outPath 2>&1
    if ($LASTEXITCODE -eq 0) {
        $pngs = Get-ChildItem $OutputDir -Filter "$fileName.*.png" | Sort-Object Name
        Write-Host "  ✅ Exported $($pngs.Count) slide images to:" -ForegroundColor Green
        Write-Host "     $OutputDir" -ForegroundColor DarkGray

        # Flag images for slides with issues
        $flaggedSlides = $issues | Where-Object { $_.Slide -gt 0 } |
            Select-Object -ExpandProperty Slide -Unique
        if ($flaggedSlides) {
            Write-Host ""
            Write-Host "  Review these flagged slides:" -ForegroundColor Yellow
            foreach ($s in $flaggedSlides) {
                $padded = $s.ToString().PadLeft(3, '0')
                $imgFile = "$fileName.$padded.png"
                $imgPath = Join-Path $OutputDir $imgFile
                if (Test-Path $imgPath) {
                    Write-Host "     $imgFile" -ForegroundColor Yellow
                }
            }
        }
    }
    else {
        Write-Host "  ❌ Image export failed. Is a browser installed?" -ForegroundColor Red
        Write-Host "     $result" -ForegroundColor DarkGray
    }
}

Write-Host ""

# Return issues for programmatic use
return $issues
