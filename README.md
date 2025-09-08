# LogMeIn Central One2Many "OS & Usage Inventory" Scripts

This repository contains scripts for LogMeIn Central One2Many tasks to collect OS and usage information from Windows and macOS endpoints.

## Files

- `scripts/central_inventory_windows.ps1` - Windows PowerShell script
- `scripts/central_inventory_macos.sh` - macOS bash script

## Setup Instructions

### 1. Windows Script Setup

1. Copy the contents of `scripts/central_inventory_windows.ps1`
2. In LogMeIn Central, go to **Automation → One2Many → Create New Task**
3. Name: `Signull – OS & Usage Inventory (TXT)`
4. Add Windows step:
   - **Interpreter**: PowerShell
   - **Code**: Paste the Windows script content
   - **Files to collect**: `C:\ProgramData\Signull\inventory.txt`

### 2. macOS Script Setup

1. Copy the contents of `scripts/central_inventory_macos.sh`
2. In the same One2Many task, add macOS step:
   - **Interpreter**: Shell
   - **Code**: Paste the macOS script content
   - **Files to collect**: `/var/tmp/signull_inventory.txt`

### 3. Task Configuration

- **Targets**: Select your computer groups or "All Computers"
- **Schedule**: Run now or set to weekly/monthly
- **File Collection**: Both scripts will create tab-separated text files

## Output Format

Each endpoint produces a single line with tab-separated values:

| Column | Description |
|--------|-------------|
| ComputerName | Hostname of the machine |
| OSName | Operating system name |
| OSVersion | OS version number |
| OSBuild | OS build number |
| OSInstallDate | Installation date (ISO8601 format, blank on macOS) |
| LastBoot | Last boot time (ISO8601 format) |
| CurrentUser | Currently active user |
| LastInteractiveLogon | Last interactive login (best-effort, may be blank) |

## Output File Locations

- **Windows**: `C:\ProgramData\Signull\inventory.txt`
- **macOS**: `/var/tmp/signull_inventory.txt`

## Notes

- Windows script doesn't require admin privileges for basic OS info
- Security log query for LastInteractiveLogon may require elevation/auditing
- macOS doesn't reliably expose installation date
- Both scripts include headers and append data for multiple runs
- Files are automatically collected back to Central after task completion

## Post-Processing

After the task completes, download the collected files from Central and optionally combine them into a single master inventory file.

### Windows (PowerShell)
```powershell
Get-ChildItem . -Recurse -Filter *.txt |
    Select-Object -ExpandProperty FullName |
    ForEach-Object -Begin { $first=$true } -Process {
        $lines = Get-Content $_
        if ($first) { $lines | Out-File .\MasterInventory.txt -Encoding UTF8 }
        else { $lines | Select-Object -Skip 1 | Out-File .\MasterInventory.txt -Encoding UTF8 -Append }
        $first=$false
    }
```

### macOS/Linux
```bash
awk 'FNR==1 && NR!=1 { next } { print }' ./**/*.txt > MasterInventory.txt
```

## Example Output

```
ComputerName	OSName	OSVersion	OSBuild	OSInstallDate	LastBoot	CurrentUser	LastInteractiveLogon
BIS-L2	Windows 11 Pro	10.0.22631	2023-10-05T10:44:21Z	2025-09-01T13:22:40Z	EGGSTON\jdoe	2025-09-02T09:14:03Z
MAC-01	macOS	14.6.1	23G93		2025-09-02T08:17:00-0400	alice
```
