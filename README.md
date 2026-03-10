# Reporter.ps1

> An interactive terminal GUI for scanning a codebase and generating detailed stats — languages, line counts, file structure, and more.

---

## Features

- **Interactive menu** — number-driven terminal UI, no flags to memorize
- **Language detection** — identifies 40+ languages and file formats automatically
- **Line stats** — total lines, code lines, and blank lines per file and language
- **Visual distribution bars** — ASCII progress bars showing language share at a glance
- **File tree view** — full folder/file structure with language badges and line counts
- **Top N files** — ranked list of your largest files by line count
- **Filter by language** — browse all files for a specific language
- **Export report** — save a full `.txt` summary to disk
- **Configurable** — change scan path, excluded directories, and top-N count from a settings screen

---

## Requirements

- **PowerShell 5.1+** (Windows built-in) or **PowerShell 7+** (cross-platform)
- No external modules or installs needed

---

## Usage

```powershell
.\Reporter.ps1
```

The script launches directly into the interactive menu. No parameters required.

---

## Main Menu

```
  ====================================================================
    CODE SCANNER
  ====================================================================

  ──────────────────────── MAIN MENU ─────────────────────────────────

   1   Run Scan          Scan codebase at: C:\Projects\MyApp
   2   Summary           Overall totals & file counts
   3   Languages         Breakdown by language with chart
   4   Top Files         Largest 10 files by lines
   5   Filter by Lang    Browse files for one language
   6   File Tree         Visual folder & file structure
   7   Export Report     Save full report to .txt file
   8   Settings          Path, exclusions, top-N
   0   Exit              Quit

 >   Enter option :
```

> Options 2–7 are only visible after running a scan (option 1).

---

## Menu Options

### `1` — Run Scan
Recursively scans the configured path, collecting file stats for every recognized file type. Excluded directories are skipped automatically.

```
  Path      : C:\Projects\MyApp
  Excluding : node_modules, .git, bin, obj, dist ...

  Scanning... 342 files processed

  Scan complete!  312 files  |  8 languages  |  48,210 lines
```

---

### `2` — Summary
Displays a quick overview of the last scan.

```
  Scan path :               C:\Projects\MyApp
  Total files scanned :     312
  Total lines :             48,210
  Code lines :              41,804
  Blank lines :             6,406
  Languages detected :      8
```

---

### `3` — Languages
Per-language breakdown with a distribution bar. Sorted by total lines descending.

```
  Language           Files     Lines      Code      %   Distribution
  ------------------------------------------------------------------
  TypeScript           142    28,540    25,112  59.2%  **************.........
  CSS                   18     9,204     7,890  19.1%  ****...................
  JSON                  34     4,120     4,120   8.5%  **.....................
  Markdown               8     3,100     2,540   6.4%  *......................
```

---

### `4` — Top Files
Lists the largest N files by line count (N is configured in Settings, default 10).

```
   1.  src/components/DataGrid.tsx              1,842 lines  [TypeScript]
   2.  src/styles/global.css                      984 lines  [CSS]
   3.  src/utils/api.ts                           731 lines  [TypeScript]
```

---

### `5` — Filter by Language
Pick a language from a numbered list to see all its files sorted by size.

```
   1.  TypeScript          142 files, 28,540 lines
   2.  CSS                  18 files,  9,204 lines
   ...

 >  Pick a language number : 1

  ── FILES: TypeScript ────────────────────────────────────────────

    1.  src/components/DataGrid.tsx              1,842 lines
    2.  src/utils/api.ts                           731 lines
```

---

### `6` — File Tree
Renders the full folder and file structure as a tree with language badges, line counts, and color coding per language. Paginates automatically for large codebases — press **Enter** to continue or **Q** to stop.

```
  [ROOT] MyApp  (312 files)

  +--- [+] src                              (284 files)
  |    +--- [+] components                  (142 files)
  |    |    +--- [TS] DataGrid.tsx           1,842 lines  TypeScript
  |    |    +--- [TS] Header.tsx               412 lines  TypeScript
  |    |    +--> [TS] Modal.tsx                198 lines  TypeScript
  |    +--- [+] styles                       (18 files)
  |    |    +--> [CS] global.css               984 lines  CSS
  |    +--> [TS] index.ts                       22 lines  TypeScript
  +--> [{}] package.json                        48 lines  JSON
```

**Language badges:**

| Badge | Language   | Badge | Language   |
|-------|------------|-------|------------|
| `[TS]` | TypeScript | `[JS]` | JavaScript |
| `[PY]` | Python     | `[CS]` | C#         |
| `[RS]` | Rust       | `[GO]` | Go         |
| `[JV]` | Java       | `[PH]` | PHP        |
| `[RB]` | Ruby       | `[SH]` | Shell      |
| `[PS]` | PowerShell | `[SQ]` | SQL        |
| `[HT]` | HTML       | `[MD]` | Markdown   |
| `[{}]` | JSON       | `[YM]` | YAML       |

---

### `7` — Export Report
Saves a full plain-text report to disk, including summary, language table, and top-N files.

```
 >  Save report to [.\codebase-report.txt] :

  Saved to: .\codebase-report.txt
```

---

### `8` — Settings

| Setting | Description | Default |
|---------|-------------|---------|
| Scan path | Directory to scan | Current working directory |
| Exclude dirs | Comma-separated folders to skip | `node_modules, .git, bin, obj, dist, build, .venv, __pycache__, .idea, .vs` |
| Top N files | How many files to show in Top Files view | `10` |
| Reset defaults | Restores all settings to their defaults | — |

---

## Supported Languages

| Language | Extensions |
|----------|------------|
| PowerShell | `.ps1` `.psm1` |
| Python | `.py` |
| JavaScript | `.js` `.mjs` `.cjs` `.jsx` |
| TypeScript | `.ts` `.tsx` |
| C# | `.cs` |
| C++ | `.cpp` `.cc` `.cxx` |
| C | `.c` |
| C/C++ Header | `.h` `.hpp` |
| Java | `.java` |
| Kotlin | `.kt` |
| Ruby | `.rb` |
| Go | `.go` |
| Rust | `.rs` |
| PHP | `.php` |
| Swift | `.swift` |
| HTML | `.html` `.htm` |
| CSS / SCSS / Sass / Less | `.css` `.scss` `.sass` `.less` |
| SQL | `.sql` |
| Shell | `.sh` `.bash` `.zsh` |
| Batch | `.bat` `.cmd` |
| R | `.r` |
| Lua | `.lua` |
| Dart | `.dart` |
| YAML | `.yaml` `.yml` |
| JSON | `.json` |
| XML | `.xml` |
| TOML | `.toml` |
| INI | `.ini` |
| Markdown | `.md` `.mdx` |
| Terraform | `.tf` |
| Vue | `.vue` |
| Svelte | `.svelte` |
| Text | `.txt` |

---

## Notes

- Files with unrecognized extensions are silently skipped (not counted in totals).
- The scan reads every file line-by-line; very large repos may take a moment.
- The file tree paginates based on your terminal window height.
- All internal functions use approved PowerShell verbs (`Read-`, `Write-`, `Show-`, `Start-`, `Wait-`, `New-`, `Measure-`) to pass PSScriptAnalyzer checks cleanly.