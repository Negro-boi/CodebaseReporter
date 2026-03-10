# ============================================================
#  Scan-Codebase.ps1  —  Interactive Terminal GUI
#  Codebase scanner with menu-driven interface
# ============================================================

# ── Language map ─────────────────────────────────────────────
$LanguageMap = @{
    ".ps1"=  "PowerShell"; ".psm1"= "PowerShell"
    ".py"=   "Python"
    ".js"=   "JavaScript"; ".mjs"= "JavaScript"; ".cjs"= "JavaScript"; ".jsx"= "JavaScript"
    ".ts"=   "TypeScript"; ".tsx"= "TypeScript"
    ".cs"=   "C#"
    ".cpp"=  "C++"; ".cc"= "C++"; ".cxx"= "C++"
    ".c"=    "C"
    ".h"=    "C/C++ Header"; ".hpp"= "C/C++ Header"
    ".java"= "Java"
    ".kt"=   "Kotlin"
    ".rb"=   "Ruby"
    ".go"=   "Go"
    ".rs"=   "Rust"
    ".php"=  "PHP"
    ".swift"="Swift"
    ".html"= "HTML"; ".htm"= "HTML"
    ".css"=  "CSS"; ".scss"= "SCSS"; ".sass"= "Sass"; ".less"= "Less"
    ".sql"=  "SQL"
    ".sh"=   "Shell"; ".bash"= "Shell"; ".zsh"= "Shell"
    ".bat"=  "Batch"; ".cmd"= "Batch"
    ".r"=    "R"; ".lua"= "Lua"; ".dart"= "Dart"
    ".yaml"= "YAML"; ".yml"= "YAML"
    ".json"= "JSON"; ".xml"= "XML"; ".toml"= "TOML"; ".ini"= "INI"
    ".md"=   "Markdown"; ".mdx"= "Markdown"
    ".tf"=   "Terraform"; ".vue"= "Vue"; ".svelte"= "Svelte"
    ".txt"=  "Text"
}

# ── Console helpers ──────────────────────────────────────────
function Write-Header {
    [Console]::Clear()
    $inner = 68
    Write-Host ""
    Write-Host ("  " + "=" * $inner) -ForegroundColor Cyan
    Write-Host "  " -NoNewline
    Write-Host ("  CODE SCANNER  " + " " * 54) -ForegroundColor Black -BackgroundColor DarkCyan
    Write-Host ("  " + "=" * $inner) -ForegroundColor Cyan
    Write-Host "  " -NoNewline
    Write-Host "  Codebase Stats & Analysis Tool" -ForegroundColor DarkGray
    Write-Host ("  " + "-" * $inner) -ForegroundColor DarkGray
    Write-Host ""
}

function Write-MenuItem([int]$Num, [string]$Label, [string]$Desc) {
    Write-Host "  " -NoNewline
    Write-Host (" $Num ") -NoNewline -BackgroundColor DarkCyan -ForegroundColor Black
    Write-Host ("  {0,-22}" -f $Label) -NoNewline -ForegroundColor White
    Write-Host "  $Desc" -ForegroundColor DarkGray
}

function Write-SectionHeader([string]$Title) {
    Write-Host ""
    Write-Host ("  " + "-" * 66) -ForegroundColor Cyan
    Write-Host "  " -NoNewline
    Write-Host " $Title " -BackgroundColor DarkCyan -ForegroundColor Black
    Write-Host ("  " + "-" * 66) -ForegroundColor Cyan
    Write-Host ""
}

# Renamed: Prompt-Choice -> Read-UserChoice  (approved verb: Read)
function Read-UserChoice([string]$Prompt) {
    Write-Host ""
    Write-Host "  " -NoNewline
    Write-Host " > " -NoNewline -BackgroundColor DarkCyan -ForegroundColor Black
    Write-Host "  $Prompt" -NoNewline -ForegroundColor Cyan
    Write-Host " : " -NoNewline
    return (Read-Host)
}

# Renamed: Prompt-Input -> Read-UserInput  (approved verb: Read)
function Read-UserInput([string]$Prompt, [string]$Default = "") {
    Write-Host ""
    Write-Host "  " -NoNewline
    Write-Host " ? " -NoNewline -BackgroundColor DarkYellow -ForegroundColor Black
    Write-Host "  $Prompt" -NoNewline -ForegroundColor Yellow
    if ($Default) { Write-Host " [$Default]" -NoNewline -ForegroundColor DarkGray }
    Write-Host " : " -NoNewline
    $val = Read-Host
    if (-not $val -and $Default) { return $Default }
    return $val
}

function Write-Status([string]$msg, [string]$Color = "DarkGray") {
    Write-Host ""
    Write-Host "  $msg" -ForegroundColor $Color
}

# Renamed: Press-Any -> Wait-KeyPress  (approved verb: Wait)
function Wait-KeyPress {
    Write-Host ""
    Write-Host "  " -NoNewline
    Write-Host " ENTER " -BackgroundColor DarkGray -ForegroundColor White -NoNewline
    Write-Host "  Press Enter to return to menu..." -ForegroundColor DarkGray
    $null = Read-Host
}

function Format-N($n) { "{0:N0}" -f $n }

# Renamed: Draw-Bar -> New-ProgressBar  (approved verb: New)
function New-ProgressBar([double]$Pct, [int]$BarW = 22) {
    $f = [Math]::Round($Pct / 100 * $BarW)
    return ("*" * $f) + ("." * ($BarW - $f))
}

# ── Scan engine ──────────────────────────────────────────────
function Get-LineStats([string]$FilePath) {
    try {
        $lines = Get-Content $FilePath -ErrorAction Stop
        $total = $lines.Count
        $blank = ($lines | Where-Object { $_ -match '^\s*$' }).Count
        return @{ Total = $total; Code = $total - $blank; Blank = $blank }
    } catch { return @{ Total = 0; Code = 0; Blank = 0 } }
}

# Renamed: Run-Scan -> Start-CodeScan  (approved verb: Start)
function Start-CodeScan([string]$ScanPath, [string[]]$ExcludeDirs, [int]$TopN) {
    $allFiles = Get-ChildItem -Path $ScanPath -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object {
            $fp = $_.FullName; $ex = $false
            foreach ($d in $ExcludeDirs) {
                if ($fp -match [regex]::Escape([IO.Path]::DirectorySeparatorChar + $d + [IO.Path]::DirectorySeparatorChar) -or
                    $fp -match [regex]::Escape([IO.Path]::DirectorySeparatorChar + $d + '$')) { $ex = $true; break }
            }
            -not $ex
        }

    $langStats = @{}
    $totFiles = 0; $totLines = 0; $totCode = 0; $totBlank = 0
    $fileList  = [System.Collections.Generic.List[PSCustomObject]]::new()
    $done = 0

    foreach ($file in $allFiles) {
        $done++
        Write-Host ("`r  Scanning... $done files processed") -NoNewline -ForegroundColor DarkGray
        $ext  = $file.Extension.ToLower()
        $lang = $LanguageMap[$ext]
        if (-not $lang) { continue }
        $s = Get-LineStats $file.FullName
        $totFiles++; $totLines += $s.Total; $totCode += $s.Code; $totBlank += $s.Blank
        if (-not $langStats[$lang]) { $langStats[$lang] = @{Files=0;Lines=0;Code=0;Blank=0} }
        $langStats[$lang].Files += 1
        $langStats[$lang].Lines += $s.Total
        $langStats[$lang].Code  += $s.Code
        $langStats[$lang].Blank += $s.Blank
        $fileList.Add([PSCustomObject]@{
            Name  = $file.FullName.Replace($ScanPath,"").TrimStart('\','/')
            Lines = $s.Total
            Lang  = $lang
        })
    }
    Write-Host "`r$(' ' * 50)`r" -NoNewline

    return @{
        LangStats   = $langStats
        TotFiles    = $totFiles
        TotLines    = $totLines
        TotCode     = $totCode
        TotBlank    = $totBlank
        FileList    = $fileList
        TopN        = $TopN
        ScanPath    = $ScanPath
        ExcludeDirs = $ExcludeDirs
    }
}

# ── Views ────────────────────────────────────────────────────
function Show-Summary($r) {
    Write-Header
    Write-SectionHeader "SUMMARY"
    $rows = @(
        @("Scan path",           $r.ScanPath),
        @("Total files scanned", (Format-N $r.TotFiles)),
        @("Total lines",         (Format-N $r.TotLines)),
        @("Code lines",          (Format-N $r.TotCode)),
        @("Blank lines",         (Format-N $r.TotBlank)),
        @("Languages detected",  $r.LangStats.Count)
    )
    foreach ($row in $rows) {
        Write-Host ("  {0,-26}" -f ($row[0] + " :")) -NoNewline -ForegroundColor DarkGray
        Write-Host $row[1] -ForegroundColor White
    }
    Wait-KeyPress
}

function Show-Languages($r) {
    Write-Header
    Write-SectionHeader "LANGUAGE BREAKDOWN"
    Write-Host ("  {0,-18} {1,6}  {2,8}  {3,8}  {4,5}   {5}" -f "Language","Files","Lines","Code","  %","Distribution") -ForegroundColor DarkGray
    Write-Host ("  " + "-" * 68) -ForegroundColor DarkGray

    $sorted = $r.LangStats.GetEnumerator() | Sort-Object { $_.Value.Lines } -Descending
    $colors = @("White","Cyan","Yellow","Green","Magenta","DarkCyan","DarkYellow","DarkGreen","Blue")
    $i = 0
    foreach ($e in $sorted) {
        $pct = if ($r.TotLines -gt 0) { [Math]::Round($e.Value.Lines / $r.TotLines * 100, 1) } else { 0 }
        $col = $colors[$i % $colors.Count]
        Write-Host ("  {0,-18} {1,6}  {2,8}  {3,8}  {4,4}%  " -f
            $e.Key,
            (Format-N $e.Value.Files),
            (Format-N $e.Value.Lines),
            (Format-N $e.Value.Code),
            $pct) -NoNewline -ForegroundColor $col
        Write-Host (New-ProgressBar $pct 22) -ForegroundColor $col
        $i++
    }
    Wait-KeyPress
}

function Show-TopFiles($r) {
    Write-Header
    Write-SectionHeader "TOP $($r.TopN) LARGEST FILES"
    $top = $r.FileList | Sort-Object Lines -Descending | Select-Object -First $r.TopN
    $rank = 1
    foreach ($f in $top) {
        $col = switch ($rank) { 1{"Yellow"} 2{"White"} 3{"DarkYellow"} default{"DarkGray"} }
        Write-Host ("  {0,2}." -f $rank) -NoNewline -ForegroundColor $col
        Write-Host ("  {0,-46}" -f $f.Name) -NoNewline -ForegroundColor White
        Write-Host ("{0,7} lines" -f (Format-N $f.Lines)) -NoNewline -ForegroundColor Cyan
        Write-Host ("  [{0}]" -f $f.Lang) -ForegroundColor DarkGray
        $rank++
    }
    Wait-KeyPress
}

function Show-FilterByLang($r) {
    Write-Header
    Write-SectionHeader "FILTER BY LANGUAGE"
    $langs = @($r.LangStats.Keys | Sort-Object)
    $i = 1
    foreach ($l in $langs) {
        Write-Host ("  {0,2}." -f $i) -NoNewline -ForegroundColor DarkCyan
        Write-Host ("  {0,-22}" -f $l) -NoNewline -ForegroundColor White
        Write-Host ("{0} files, {1} lines" -f $r.LangStats[$l].Files, (Format-N $r.LangStats[$l].Lines)) -ForegroundColor DarkGray
        $i++
    }
    Write-Host "   0.  Back" -ForegroundColor DarkGray
    $choice = Read-UserChoice "Pick a language number"
    if ($choice -eq "0" -or -not $choice) { return }
    $idx = [int]$choice - 1
    if ($idx -lt 0 -or $idx -ge $langs.Count) { Write-Status "Invalid choice." "Red"; Start-Sleep 1; return }
    $lang = $langs[$idx]

    Write-Header
    Write-SectionHeader "FILES: $lang"
    $filtered = $r.FileList | Where-Object { $_.Lang -eq $lang } | Sort-Object Lines -Descending
    $n = 1
    foreach ($f in $filtered) {
        Write-Host ("  {0,3}." -f $n) -NoNewline -ForegroundColor DarkGray
        Write-Host ("  {0,-48}" -f $f.Name) -NoNewline -ForegroundColor White
        Write-Host ("{0,7} lines" -f (Format-N $f.Lines)) -ForegroundColor Cyan
        $n++
    }
    Wait-KeyPress
}

function Show-FileTree($r) {
    Write-Header
    Write-SectionHeader "FILE STRUCTURE TREE"

    # ── Build nested hashtable tree from flat file list ──────
    function Add-NodeToTree($node, [string[]]$parts, $fileInfo) {
        if ($parts.Count -eq 1) {
            if (-not $node._files) { $node._files = [System.Collections.Generic.List[object]]::new() }
            $node._files.Add($fileInfo)
        } else {
            $dir = $parts[0]
            if (-not $node[$dir]) { $node[$dir] = @{} }
            Add-NodeToTree $node[$dir] ($parts | Select-Object -Skip 1) $fileInfo
        }
    }

    $tree = @{}
    foreach ($f in $r.FileList) {
        $sep   = [IO.Path]::DirectorySeparatorChar
        $parts = $f.Name.Split($sep) | Where-Object { $_ }
        Add-NodeToTree $tree $parts $f
    }

    # ── Lang color map (no duplicate keys) ───────────────────
    $LangColor = @{
        "JavaScript"  = "Yellow"
        "TypeScript"  = "Cyan"
        "Python"      = "Green"
        "C#"          = "Magenta"
        "C++"         = "DarkCyan"
        "C"           = "DarkCyan"
        "C/C++ Header"= "DarkCyan"
        "Rust"        = "DarkYellow"
        "Go"          = "Cyan"
        "Java"        = "DarkYellow"
        "HTML"        = "DarkRed"
        "CSS"         = "Blue"
        "SCSS"        = "Blue"
        "JSON"        = "DarkGray"
        "YAML"        = "DarkGray"
        "Markdown"    = "White"
        "PowerShell"  = "Blue"
        "Shell"       = "Green"
        "SQL"         = "Cyan"
        "PHP"         = "DarkMagenta"
        "Ruby"        = "Red"
        "Vue"         = "Green"
        "Svelte"      = "DarkRed"
        "Terraform"   = "DarkGray"
        "Kotlin"      = "Magenta"
        "Swift"       = "DarkYellow"
    }

    # ── File icon by language ─────────────────────────────────
    function Get-LangIcon([string]$Lang) {
        switch ($Lang) {
            "JavaScript"   { return "[JS]" }
            "TypeScript"   { return "[TS]" }
            "Python"       { return "[PY]" }
            "C#"           { return "[CS]" }
            "C++"          { return "[C+]" }
            "C"            { return "[C ]" }
            "C/C++ Header" { return "[.H]" }
            "Rust"         { return "[RS]" }
            "Go"           { return "[GO]" }
            "Java"         { return "[JV]" }
            "HTML"         { return "[HT]" }
            "CSS"          { return "[CS]" }
            "SCSS"         { return "[SC]" }
            "JSON"         { return "[{}]" }
            "YAML"         { return "[YM]" }
            "Markdown"     { return "[MD]" }
            "PowerShell"   { return "[PS]" }
            "Shell"        { return "[SH]" }
            "SQL"          { return "[SQ]" }
            "PHP"          { return "[PH]" }
            "Ruby"         { return "[RB]" }
            "Vue"          { return "[VU]" }
            "Svelte"       { return "[SV]" }
            "Terraform"    { return "[TF]" }
            "XML"          { return "[XM]" }
            "Kotlin"       { return "[KT]" }
            "Swift"        { return "[SW]" }
            default        { return "[  ]" }
        }
    }

    # Renamed: Count-Files -> Measure-NodeFiles  (approved verb: Measure)
    function Measure-NodeFiles($node) {
        $c = 0
        if ($node._files) { $c += $node._files.Count }
        foreach ($k in ($node.Keys | Where-Object { $_ -ne "_files" })) {
            $c += Measure-NodeFiles $node[$k]
        }
        return $c
    }

    # ── Recursive tree renderer ───────────────────────────────
    $script:totalShown = 0
    $script:maxLines   = [Console]::WindowHeight - 12
    $script:paused     = $false

    # Renamed: Render-Tree -> Write-TreeNode  (approved verb: Write)
    function Write-TreeNode($node, [string]$prefix = "") {
        $dirs  = $node.Keys | Where-Object { $_ -ne "_files" } | Sort-Object
        $files = if ($node._files) { $node._files | Sort-Object { $_.Name.Split('\')[-1].Split('/')[-1] } } else { @() }

        $totalItems = $dirs.Count + @($files).Count
        $fi = 0

        for ($idx = 0; $idx -lt $totalItems; $idx++) {
            if ($script:paused) { return }

            $isLast   = ($idx -eq ($totalItems - 1))
            $branch   = if ($isLast) { "+--> " } else { "+--- " }
            $childPfx = if ($isLast) { "     " } else { "|    " }

            if ($idx -lt $dirs.Count) {
                $dirName  = $dirs[$idx]
                $subNode  = $node[$dirName]
                $subCount = Measure-NodeFiles $subNode

                Write-Host ("  " + $prefix + $branch) -NoNewline -ForegroundColor DarkGray
                Write-Host ("[+] ") -NoNewline -ForegroundColor DarkCyan
                Write-Host ("{0,-36}" -f $dirName) -NoNewline -ForegroundColor Cyan
                Write-Host ("  ($subCount files)") -ForegroundColor DarkGray

                $script:totalShown++
                if ($script:totalShown % $script:maxLines -eq 0) {
                    Write-Host ""
                    Write-Host "  " -NoNewline
                    Write-Host " MORE " -BackgroundColor DarkGray -ForegroundColor White -NoNewline
                    Write-Host "  Press Enter to continue, or type Q to stop..." -ForegroundColor DarkGray -NoNewline
                    $key = Read-Host
                    if ($key -eq "q" -or $key -eq "Q") { $script:paused = $true; return }
                    Write-Host ""
                }

                Write-TreeNode $subNode ($prefix + $childPfx)
            } else {
                $f     = $files[$fi]; $fi++
                $fname = $f.Name.Split('\')[-1].Split('/')[-1]
                $icon  = Get-LangIcon $f.Lang
                $col   = if ($LangColor[$f.Lang]) { $LangColor[$f.Lang] } else { "White" }

                Write-Host ("  " + $prefix + $branch) -NoNewline -ForegroundColor DarkGray
                Write-Host ("$icon ") -NoNewline -ForegroundColor $col
                Write-Host ("{0,-34}" -f $fname) -NoNewline -ForegroundColor White
                Write-Host ("{0,6} lines" -f (Format-N $f.Lines)) -NoNewline -ForegroundColor DarkGray
                Write-Host ("  $($f.Lang)") -ForegroundColor $col

                $script:totalShown++
                if ($script:totalShown % $script:maxLines -eq 0) {
                    Write-Host ""
                    Write-Host "  " -NoNewline
                    Write-Host " MORE " -BackgroundColor DarkGray -ForegroundColor White -NoNewline
                    Write-Host "  Press Enter to continue, or type Q to stop..." -ForegroundColor DarkGray -NoNewline
                    $key = Read-Host
                    if ($key -eq "q" -or $key -eq "Q") { $script:paused = $true; return }
                    Write-Host ""
                }
            }
        }
    }

    # ── Show root label & render ──────────────────────────────
    $rootName = Split-Path $r.ScanPath -Leaf
    Write-Host "  " -NoNewline
    Write-Host "[ROOT] " -NoNewline -ForegroundColor DarkCyan
    Write-Host $rootName -NoNewline -ForegroundColor Cyan
    Write-Host "  ($($r.TotFiles) files)" -ForegroundColor DarkGray
    Write-Host ""

    Write-TreeNode $tree ""

    if (-not $script:paused) {
        Write-Host ""
        Write-Host ("  " + "-" * 50) -ForegroundColor DarkGray
        $folderCount = ($r.FileList.Name |
            ForEach-Object { ($_ -replace '[^\\\/]+$','').TrimEnd('\','/') } |
            Where-Object { $_ } |
            Sort-Object -Unique |
            Measure-Object).Count
        Write-Host ("  $folderCount folders  |  $($r.TotFiles) files total") -ForegroundColor DarkGray
    }
    Wait-KeyPress
}

function Export-Report($r) {
    Write-Header
    Write-SectionHeader "EXPORT REPORT"
    $outPath = Read-UserInput "Save report to" ".\codebase-report.txt"
    $out = [System.Collections.Generic.List[string]]::new()
    $b = "=" * 65; $d = "-" * 65
    $out.Add($b); $out.Add("  CODEBASE SCAN REPORT")
    $out.Add("  Generated : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $out.Add("  Path      : $($r.ScanPath)"); $out.Add($b); $out.Add("")
    $out.Add("  SUMMARY"); $out.Add($d)
    $out.Add(("  {0,-28} {1,10}" -f "Total files scanned:", (Format-N $r.TotFiles)))
    $out.Add(("  {0,-28} {1,10}" -f "Total lines:",         (Format-N $r.TotLines)))
    $out.Add(("  {0,-28} {1,10}" -f "Code lines:",          (Format-N $r.TotCode)))
    $out.Add(("  {0,-28} {1,10}" -f "Blank lines:",         (Format-N $r.TotBlank)))
    $out.Add(("  {0,-28} {1,10}" -f "Languages detected:",  $r.LangStats.Count))
    $out.Add(""); $out.Add("  LANGUAGES"); $out.Add($d)
    $out.Add(("  {0,-18} {1,7}  {2,8}  {3,8}  {4,8}  {5}" -f "Language","Files","Total","Code","Blank","Share"))
    $out.Add($d)
    foreach ($e in ($r.LangStats.GetEnumerator() | Sort-Object { $_.Value.Lines } -Descending)) {
        $pct = if ($r.TotLines -gt 0) { [Math]::Round($e.Value.Lines / $r.TotLines * 100, 1) } else { 0 }
        $out.Add(("  {0,-18} {1,7}  {2,8}  {3,8}  {4,8}  {5,4}%  {6}" -f
            $e.Key, (Format-N $e.Value.Files), (Format-N $e.Value.Lines),
            (Format-N $e.Value.Code), (Format-N $e.Value.Blank), $pct, (New-ProgressBar $pct 18)))
    }
    $out.Add(""); $out.Add("  TOP $($r.TopN) LARGEST FILES"); $out.Add($d)
    $n = 1
    foreach ($f in ($r.FileList | Sort-Object Lines -Descending | Select-Object -First $r.TopN)) {
        $out.Add(("  {0,2}. {1,-44} {2,7} lines  [{3}]" -f $n, $f.Name, (Format-N $f.Lines), $f.Lang))
        $n++
    }
    $out.Add(""); $out.Add($b)
    try {
        $out | Out-File -FilePath $outPath -Encoding UTF8
        Write-Status "Saved to: $outPath" "Green"
    } catch {
        Write-Status "Failed to save: $_" "Red"
    }
    Start-Sleep 2
}

function Show-Settings {
    param([ref]$ScanPath, [ref]$ExcludeDirs, [ref]$TopN)
    while ($true) {
        Write-Header
        Write-SectionHeader "SETTINGS"
        Write-MenuItem 1 "Scan path"      $ScanPath.Value
        Write-MenuItem 2 "Exclude dirs"   ($ExcludeDirs.Value -join ", ")
        Write-MenuItem 3 "Top N files"    "Currently: $($TopN.Value)"
        Write-MenuItem 4 "Reset defaults" "Restore all settings"
        Write-MenuItem 0 "Back"           "Return to main menu"

        $c = Read-UserChoice "Select setting"
        switch ($c) {
            "1" {
                $np = Read-UserInput "New scan path" $ScanPath.Value
                if (Test-Path $np) { $ScanPath.Value = (Resolve-Path $np).Path }
                else { Write-Status "Path not found." "Red"; Start-Sleep 1 }
            }
            "2" {
                $raw = Read-UserInput "Exclude dirs (comma-separated)" ($ExcludeDirs.Value -join ",")
                $ExcludeDirs.Value = ($raw -split ",") | ForEach-Object { $_.Trim() } | Where-Object { $_ }
            }
            "3" {
                $nv = Read-UserInput "Top N files to show" $TopN.Value
                if ([int]::TryParse($nv, [ref]$null)) { $TopN.Value = [int]$nv }
            }
            "4" {
                $ScanPath.Value    = (Get-Location).Path
                $ExcludeDirs.Value = @("node_modules",".git","bin","obj","dist","build",".venv","__pycache__",".idea",".vs")
                $TopN.Value        = 10
                Write-Status "Defaults restored." "Green"; Start-Sleep 1
            }
            "0" { return }
        }
    }
}

# ── Entry point ──────────────────────────────────────────────
$ScanPath    = (Get-Location).Path
$ExcludeDirs = @("node_modules",".git","bin","obj","dist","build",".venv","__pycache__",".idea",".vs")
$TopN        = 10
$Results     = $null

while ($true) {
    Write-Header
    Write-SectionHeader "MAIN MENU"
    Write-MenuItem 1 "Run Scan"        "Scan codebase at: $ScanPath"
    Write-Host ""
    if ($Results) {
        Write-MenuItem 2 "Summary"         "Overall totals & file counts"
        Write-MenuItem 3 "Languages"       "Breakdown by language with chart"
        Write-MenuItem 4 "Top Files"       "Largest $TopN files by lines"
        Write-MenuItem 5 "Filter by Lang"  "Browse files for one language"
        Write-MenuItem 6 "File Tree"       "Visual folder & file structure"
        Write-MenuItem 7 "Export Report"   "Save full report to .txt file"
        Write-Host ""
        Write-Host "  " -NoNewline
        Write-Host (" Last scan: $($Results.TotFiles) files, $($Results.LangStats.Count) languages, $(Format-N $Results.TotLines) total lines ") -ForegroundColor DarkGray
    } else {
        Write-Host "  " -NoNewline
        Write-Host "  No scan data yet - run option 1 to scan a codebase." -ForegroundColor DarkGray
    }
    Write-Host ""
    Write-MenuItem 8 "Settings"        "Path, exclusions, top-N"
    Write-MenuItem 0 "Exit"            "Quit"

    $choice = Read-UserChoice "Enter option"
    switch ($choice) {
        "1" {
            Write-Header
            Write-SectionHeader "RUNNING SCAN"
            Write-Host "  Path      : $ScanPath" -ForegroundColor DarkGray
            Write-Host "  Excluding : $($ExcludeDirs -join ', ')" -ForegroundColor DarkGray
            Write-Host ""
            $Results = Start-CodeScan -ScanPath $ScanPath -ExcludeDirs $ExcludeDirs -TopN $TopN
            Write-Status "Scan complete!  $($Results.TotFiles) files  |  $($Results.LangStats.Count) languages  |  $(Format-N $Results.TotLines) lines" "Green"
            Start-Sleep 2
        }
        "2" { if ($Results) { Show-Summary      $Results } }
        "3" { if ($Results) { Show-Languages    $Results } }
        "4" { if ($Results) { Show-TopFiles     $Results } }
        "5" { if ($Results) { Show-FilterByLang $Results } }
        "6" { if ($Results) { Show-FileTree     $Results } }
        "7" { if ($Results) { Export-Report     $Results } }
        "8" { Show-Settings ([ref]$ScanPath) ([ref]$ExcludeDirs) ([ref]$TopN) }
        "0" {
            [Console]::Clear()
            Write-Host ""
            Write-Host "  Goodbye!" -ForegroundColor Cyan
            Write-Host ""
            exit
        }
        default { Write-Status "Invalid option. Try again." "Red"; Start-Sleep 1 }
    }
}