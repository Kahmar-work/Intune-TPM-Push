# central_inventory_windows.ps1
# Collect OS & usage signals to a single TXT line (tab-separated)

# Ensure output dir
$OutDir = "$env:ProgramData\Signull"
$OutFile = Join-Path $OutDir "inventory.txt"
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

# Helpers
function To-ISO8601($dt) {
    if ($null -eq $dt) { return "" }
    try { [DateTime]$dt; return ([DateTime]$dt).ToString("yyyy-MM-ddTHH:mm:ssK") } catch { return "" }
}
function From-WMI($wmiDate) {
    if ([string]::IsNullOrWhiteSpace($wmiDate)) { return "" }
    try { return ([Management.ManagementDateTimeConverter]::ToDateTime($wmiDate)) } catch { return "" }
}
function Clean($s) { if ($null -eq $s) { return "" } return ($s.ToString().Trim() -replace "\s+", " ") }

# OS + system info
$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
$comp = $env:COMPUTERNAME
$osName = Clean $os.Caption
$osVer  = Clean $os.Version
$osBuild = Clean $os.BuildNumber
$osInstall = To-ISO8601 (From-WMI $os.InstallDate)
$lastBoot  = To-ISO8601 (From-WMI $os.LastBootUpTime)

# Current active user (best-effort)
try {
    $who = (quser.exe 2>$null) -join "`n"
    $activeUser = ($who -split "`n" | Select-Object -Skip 1 | Select-String -Pattern ">" -SimpleMatch | ForEach-Object {
        ($_ -replace "\s{2,}", " ").Trim().Split(" ")[0]
    } | Select-Object -First 1)
    if ([string]::IsNullOrWhiteSpace($activeUser)) {
        $activeUser = "$($cs.UserName)"
    }
} catch { $activeUser = "$($cs.UserName)" }
$activeUser = Clean $activeUser

# Last interactive logon (Event ID 4624 Type 2 or 10)
# Requires Security log access; will be blank if auditing disabled or no permission.
$lastInteractive = ""
try {
    $filter = @{
        LogName = "Security"
        Id      = 4624
        StartTime = (Get-Date).AddDays(-30)
    }
    $events = Get-WinEvent -FilterHashtable $filter -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Properties.Count -ge 8 -and
            ($_.Properties[8].Value -in 2,10) # LogonType 2=Interactive, 10=RemoteInteractive
        } |
        Select-Object -First 1
    if ($events) { $lastInteractive = To-ISO8601 $events.TimeCreated }
} catch { }

# Compose TSV line
$fields = @(
    $comp,
    $osName,
    $osVer,
    $osBuild,
    $osInstall,
    $lastBoot,
    $activeUser,
    $lastInteractive
)

$line = ($fields -join "`t")

# Append header only once
if (-not (Test-Path $OutFile)) {
    "ComputerName`tOSName`tOSVersion`tOSBuild`tOSInstallDate`tLastBoot`tCurrentUser`tLastInteractiveLogon" | Out-File -FilePath $OutFile -Encoding UTF8
}
$line | Out-File -FilePath $OutFile -Encoding UTF8 -Append

Write-Host "Wrote: $OutFile"
