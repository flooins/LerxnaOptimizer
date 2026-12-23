# ============================================================
#            Lerxna Optimizer v2.4 - Windows Setup Script
#                    Run as Administrator
# ============================================================
#  Usage
#   .\LerxnaOptimizer.ps1             normal (asks before every change)
#   .\LerxnaOptimizer.ps1 -Preview    shows every change it WOULD make,
#                                     changes nothing
#   .\LerxnaOptimizer.ps1 -SelfTest   automated test, used by GitHub
#                                     Actions (add -RoundTrip to apply
#                                     every tweak, undo it and verify)
#
#  What's new in v2.4
#   - PC check-up: "Why won't my PC sleep? / What woke it up?"
#   - PC report: CPU slowed by heat or power limits, games on a hard disk
#   - Slow PC check: throttling and overlays/recorders running at once
#   - New tweaks: Wi-Fi + USB power saving off while plugged in,
#     Chrome/Brave background apps off
#   - Fixes: Defender wording, Wi-Fi signal/band, Windows 10 paths,
#     fewer runtime warnings, safer "close apps", self-test cleanup
#
#  What's new in v2.3
#   - PC check-up: "Why is my PC slow right now?", "Why am I
#     lagging?" network check, "Fix games that won't start"
#   - PC report: Windows still getting security updates? (+ Windows 11
#     readiness), monitor refresh rate, devices with driver problems
#   - Safer "did Windows undo my tweaks?" re-apply, correct GPU
#     detection, faster disk report, no duplicate warnings, winget fixes
#
#  What's new in v2.2
#   - PC check-up menu (option 9): crash and freeze report, disk
#     space finder, app updates (winget), "did Windows undo my
#     tweaks?", before/after report
#   - "Fix problems found on your PC": repairs what other debloat
#     tools broke (Windows Update, Defender, UAC, services)
#   - More health checks (antivirus, firewall, updates, UAC, Secure
#     Boot/TPM, battery, page file, TRIM, Memory Integrity)
#   - New tweaks: fast GPU for games, windowed game optimizations,
#     Memory Integrity, cross-device features, Storage Sense
#   - Safer tweaks and a stricter Windows self-test
#
#  What's new in v2.1
#   - Every tweak can be undone on its own: old values are saved
#     before anything is changed
#   - Preview mode
#
#  What's new in v2.0
#   - Scans your PC first (Windows version, CPU/GPU, RAM, disk,
#     laptop/desktop, installed games, startup apps) and only
#     asks about things that actually apply to you
#   - Startup & background apps scanner: lists everything that
#     starts with Windows, shows what's running and how much RAM
#     it uses, tells you what's safe to turn off, and turns
#     auto-start off the same way Task Manager does (undo-able)
#   - 40+ tweaks in 8 categories, each with its own Y/N
#   - 3 modes: ask about everything / recommended / express
#   - Bloat app remover that only lists apps you have installed
#   - Junk file cleanup, restore point, undo menu, log file
# ============================================================

param(
    [switch]$Preview,
    [switch]$SelfTest,
    [switch]$RoundTrip
)

# ------------------------------------------------------------
# Compatibility checks + relaunch
# This part only uses very basic PowerShell so it can show a clear
# message on any Windows / PowerShell version instead of crashing.
# ------------------------------------------------------------
function Stop-WithMessage {
    param([string]$Message)
    Write-Host ""
    Write-Host "  $Message" -ForegroundColor Red
    Write-Host ""
    if (-not $SelfTest) { try { Read-Host "  Press Enter to close" | Out-Null } catch {} }
    exit 1
}

if ($env:OS -ne 'Windows_NT') { Stop-WithMessage "Lerxna Optimizer only runs on Windows." }

if ($PSVersionTable.PSVersion.Major -lt 5) {
    Stop-WithMessage ("This needs Windows PowerShell 5.1 (built into Windows 10 and 11). You have version {0}. On Windows 8.1, install 'Windows Management Framework 5.1' from Microsoft first." -f $PSVersionTable.PSVersion)
}

$OSBuild = 0
try { $OSBuild = [int](Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop).CurrentBuildNumber } catch {}
if (-not $OSBuild) { $OSBuild = [Environment]::OSVersion.Version.Build }
if ($OSBuild -lt 9600) {
    Stop-WithMessage "Windows 7 and 8 are not supported (they're missing tools this optimizer needs). Windows 8.1, 10 and 11 are supported."
}

if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Stop-WithMessage "PowerShell is locked down on this PC (Constrained Language Mode - usually set by a school or work IT department). Lerxna Optimizer can't run here."
}

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$IsAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$IsCore    = $PSVersionTable.PSEdition -eq 'Core'
# 32-bit PowerShell on 64-bit Windows writes registry settings to the wrong place
$Is32On64  = [Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess

if ($SelfTest) {
    # Automated test: never relaunch (that would hide the result); just require admin
    if (-not $IsAdmin) { Stop-WithMessage "-SelfTest must run as Administrator." }
} elseif (-not $IsAdmin -or $IsCore -or $Is32On64) {
    # Relaunch in 64-bit Windows PowerShell 5.1, as Administrator
    $psExe = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
    if ($Is32On64) { $psExe = Join-Path $env:windir 'Sysnative\WindowsPowerShell\v1.0\powershell.exe' }
    if (-not (Test-Path -LiteralPath $psExe)) { $psExe = 'powershell.exe' }

    $scriptPath = $PSCommandPath
    if ($scriptPath) {
        # The Administrator window can't see mapped network drives, so copy the script locally first
        $onNetwork = $scriptPath.StartsWith('\\')
        if (-not $onNetwork) {
            try { $onNetwork = ([System.IO.DriveInfo]::new($scriptPath.Substring(0, 1))).DriveType -eq 'Network' } catch {}
        }
        if ($onNetwork) {
            try {
                $localCopy = Join-Path $env:TEMP 'LerxnaOptimizer.ps1'
                Copy-Item -LiteralPath $scriptPath -Destination $localCopy -Force -ErrorAction Stop
                $scriptPath = $localCopy
            } catch {}
        }

        $launchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$scriptPath`"")
        if ($Preview) { $launchArgs += '-Preview' }
        try {
            if ($IsAdmin) { Start-Process -FilePath $psExe -ArgumentList $launchArgs -ErrorAction Stop }
            else          { Start-Process -FilePath $psExe -ArgumentList $launchArgs -Verb RunAs -ErrorAction Stop }
        } catch {
            Stop-WithMessage "Lerxna Optimizer needs Administrator rights. Right-click it and choose 'Run as administrator' (or click Yes on the prompt)."
        }
        exit
    }

    # Pasted into a console instead of run from a file
    if (-not $IsAdmin) { Stop-WithMessage "Please open PowerShell as Administrator and run Lerxna Optimizer again." }
    Write-Host "  Note: for best results run this in 64-bit Windows PowerShell 5.1." -ForegroundColor Yellow
}

$ProgressPreference = 'SilentlyContinue'
try { $Host.UI.RawUI.WindowTitle = 'Lerxna Optimizer v2.4' } catch {}
# Make the window wide enough for the tables (silently ignored where not possible, e.g. Windows Terminal)
try {
    $raw = $Host.UI.RawUI
    if ($raw.WindowSize.Width -lt 120 -and $raw.MaxPhysicalWindowSize.Width -ge 120) {
        if ($raw.BufferSize.Width -lt 120) { $raw.BufferSize = New-Object System.Management.Automation.Host.Size 120, ([Math]::Max($raw.BufferSize.Height, 3000)) }
        $raw.WindowSize = New-Object System.Management.Automation.Host.Size 120, $raw.WindowSize.Height
    }
} catch {}

# ------------------------------------------------------------
# Globals
# ------------------------------------------------------------
$Script:Version   = '2.4'
$Script:DataDir   = Join-Path $env:ProgramData 'LerxnaOptimizer'
try { New-Item -ItemType Directory -Path $Script:DataDir -Force -ErrorAction Stop | Out-Null }
catch {
    # Our own subfolder of TEMP, so "Your temp files" cleanup can't wipe the Undo journal
    $Script:DataDir = Join-Path $env:TEMP 'LerxnaOptimizer'
    try { New-Item -ItemType Directory -Path $Script:DataDir -Force -ErrorAction Stop | Out-Null }
    catch { $Script:DataDir = $env:TEMP }
}
$Script:LogFile    = Join-Path $Script:DataDir ("log_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
$Script:BackupFile = Join-Path $Script:DataDir 'startup_backup.json'
$Script:JournalFile = Join-Path $Script:DataDir 'tweaks_backup.json'   # old values of every tweak, for Undo

# Preview mode: show what would change, change nothing
$Script:Preview        = [bool]$Preview
$Script:NonInteractive = [bool]$SelfTest
$Script:PreviewLog     = New-Object System.Collections.Generic.List[string]
$Script:Previewed      = New-Object System.Collections.Generic.List[string]
$Script:CurrentRecord  = $null    # the tweak whose changes are being recorded right now

$Script:Applied  = New-Object System.Collections.Generic.List[string]
$Script:Skipped  = New-Object System.Collections.Generic.List[string]
$Script:Failed   = New-Object System.Collections.Generic.List[string]
$Script:StartupChanges       = 0
$Script:NeedsExplorerRestart = $false
$Script:NeedsReboot          = $false
$Script:TweakCancelled       = $false
$Script:SummaryShownAt       = -1
$Script:Provisioned          = $null
$Script:LastScan             = @()

$Script:ApprovedHKCU = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
$Script:ApprovedHKLM = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved'
$Script:AdvKey       = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
$Script:UninstallKeys = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

# Processes the scanner will never offer to close
$Script:ProtectedProcs = @(
    'System','Idle','Registry','smss','csrss','wininit','winlogon','services','lsass','LsaIso',
    'svchost','dwm','explorer','fontdrvhost','sihost','ctfmon','RuntimeBroker','SearchHost',
    'SearchApp','SearchIndexer','StartMenuExperienceHost','ShellExperienceHost','TextInputHost',
    'MsMpEng','NisSrv','MpDefenderCoreService','SecurityHealthService','SecurityHealthSystray',
    'audiodg','conhost','powershell','pwsh','WindowsTerminal','OpenConsole','Memory Compression',
    'spoolsv','taskhostw','dllhost','WmiPrvSE','smartscreen','ApplicationFrameHost','SystemSettings',
    'LockApp','backgroundTaskHost','WUDFHost','dasHost','SgrmBroker','CompPkgSrv','MoUsoCoreWorker',
    'TiWorker','TrustedInstaller','UserOOBEBroker','SecurityHealthHost','winlogon','csrss',
    'NVDisplay.Container','atiesrxx','atieclxx','amdfendrsr','igfxEM','RtkAudUService64'
)

# ============================================================
# HELPER FUNCTIONS
# ============================================================

function Write-Log {
    param([string]$Message)
    try { Add-Content -Path $Script:LogFile -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $Message) -ErrorAction SilentlyContinue } catch {}
}

function Pink  { param($msg) Write-Host $msg -ForegroundColor Magenta }
function Done  { param($msg) Write-Host "   [OK] $msg" -ForegroundColor Green;    Write-Log "OK: $msg" }
function Skip  { param($msg) Write-Host "   [--] Skipped: $msg" -ForegroundColor DarkGray; Write-Log "SKIP: $msg" }
function Warn  { param($msg) Write-Host "   [!!] $msg" -ForegroundColor Yellow;   Write-Log "WARN: $msg" }
function Info  { param($msg) Write-Host "   $msg" -ForegroundColor Gray }

function Section {
    param([string]$Title)
    Write-Host ""
    Pink "  =================================================="
    Pink "   $Title"
    Pink "  =================================================="
}

function Get-Short {
    param([string]$Text, [int]$Max)
    if (-not $Text) { return '' }
    if ($Text.Length -le $Max) { return $Text }
    return $Text.Substring(0, $Max - 3) + '...'
}

function Format-Size {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return ("{0:N2} GB" -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ("{0:N0} MB" -f ($Bytes / 1MB)) }
    return ("{0:N0} KB" -f ($Bytes / 1KB))
}

# Yes/No question. Tag: REC (green), CAUTION (yellow), CHOICE (cyan)
function Ask {
    param([string]$Question, [string]$Tag = '', [string]$Note = '')
    if ($Script:NonInteractive) { Write-Log "ASK (auto-no): $Question"; return $false }
    Write-Host ""
    Write-Host "  >> $Question" -ForegroundColor Magenta -NoNewline
    switch ($Tag) {
        'REC'     { Write-Host "  [Recommended]" -ForegroundColor Green -NoNewline }
        'CAUTION' { Write-Host "  [Caution]"     -ForegroundColor Yellow -NoNewline }
        'CHOICE'  { Write-Host "  [Your choice]" -ForegroundColor Cyan -NoNewline }
    }
    Write-Host ""
    if ($Note) {
        foreach ($line in ($Note -split "`n")) { Write-Host "     $line" -ForegroundColor DarkGray }
    }
    while ($true) {
        Write-Host "     [Y/N]: " -ForegroundColor White -NoNewline
        $r = ([string](Read-Host)).Trim()
        if ($r -match '^(y|yes)$') { return $true }
        if ($r -match '^(n|no)$')  { return $false }
        Write-Host "     Please type Y or N." -ForegroundColor DarkYellow
    }
}

# Menu choice - returns the (upper-case) choice
function Read-Choice {
    param([string]$Prompt, [string[]]$Valid)
    if ($Script:NonInteractive) { return '0' }
    while ($true) {
        Write-Host ""
        Write-Host "  $Prompt " -ForegroundColor White -NoNewline
        $r = ([string](Read-Host)).Trim().ToUpper()
        if ($Valid -contains $r) { return $r }
        Write-Host "  Invalid choice, try again." -ForegroundColor DarkYellow
    }
}

# Turns "1,3,5-7" (or "all") into a list of numbers between 1 and Max
function Parse-Selection {
    param([string]$Text, [int]$Max)
    $result = New-Object System.Collections.Generic.List[int]
    if ($Text -match '^\s*(all|\*)\s*$') { for ($i = 1; $i -le $Max; $i++) { $result.Add($i) }; return $result.ToArray() }
    foreach ($part in ($Text -split '[,;\s]+')) {
        if ($part -match '^(\d+)-(\d+)$') {
            $a = [int]$Matches[1]; $b = [int]$Matches[2]
            if ($a -gt $b) { $tmp = $a; $a = $b; $b = $tmp }
            for ($i = $a; $i -le $b; $i++) { if ($i -ge 1 -and $i -le $Max -and -not $result.Contains($i)) { $result.Add($i) } }
        } elseif ($part -match '^\d+$') {
            $i = [int]$part
            if ($i -ge 1 -and $i -le $Max -and -not $result.Contains($i)) { $result.Add($i) }
        }
    }
    return $result.ToArray()
}

# ============================================================
# CHANGE ENGINE
# Every change the optimizer makes goes through these functions.
#  - Preview mode: they print what WOULD change and change nothing.
#  - Normal mode : they save the old value to the undo journal
#                  (tweaks_backup.json) and then make the change,
#                  so every tweak can be undone on its own later.
# ============================================================
$Script:GuidPattern  = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
$Script:ChangeErrors = 0

function Add-PreviewLine {
    param([string]$Verb, [string]$Text)
    $color = if ($Verb -eq 'no change') { 'DarkGray' } else { 'Cyan' }
    Write-Host ("       [{0}] {1}" -f $Verb, $Text) -ForegroundColor $color
    $Script:PreviewLog.Add(("    [{0}] {1}" -f $Verb, $Text))
}

function Get-RegValue {
    param([string]$Key, [string]$Name)
    try {
        $k = Get-Item -LiteralPath $Key -ErrorAction Stop
        # The comma keeps byte arrays (binary values) in one piece; without it
        # PowerShell would unroll them into a plain list of numbers
        return , $k.GetValue($Name, $null)
    } catch { return $null }
}

# ---------------- registry (via .NET, so every value type and the default value work) ----------------
function Split-RegPath {
    param([string]$Path)
    if (-not ($Path -match '^(HKCU|HKLM|HKU|HKCR):\\?(.*)$')) { throw "Unsupported registry path: $Path" }
    $root = $Matches[1]
    $sub  = $Matches[2].TrimEnd('\')
    $hive = switch ($root) {
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKU'  { [Microsoft.Win32.RegistryHive]::Users }
        'HKCR' { [Microsoft.Win32.RegistryHive]::ClassesRoot }
    }
    return @{ Root = $root; Hive = $hive; Sub = $sub; Display = "$root\$sub" }
}

function Open-RegKey {
    param([string]$Path, [switch]$Write, [switch]$Create)
    $p = Split-RegPath $Path
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($p.Hive, [Microsoft.Win32.RegistryView]::Default)
    if ($Create) { return $base.CreateSubKey($p.Sub) }
    return $base.OpenSubKey($p.Sub, [bool]$Write)
}

function Test-RegKey {
    param([string]$Path)
    $k = $null
    try { $k = Open-RegKey $Path } catch {}
    if ($k) { $k.Close(); return $true }
    return $false
}

# DWORDs above 2147483647 (like 0xFFFFFFFF) have to be stored as negative Int32
function ConvertTo-Int32Bits {
    param($Value)
    $n = [int64]$Value
    if ($n -gt [int32]::MaxValue) { $n = $n - 4294967296 }
    return [int32]$n
}

function ConvertTo-RegData {
    param($Value, [string]$Kind)
    switch ($Kind) {
        'DWord'       { return (ConvertTo-Int32Bits $Value) }
        'QWord'       { return [int64]$Value }
        'Binary'      {
            if ($null -eq $Value) { return , ([byte[]]@()) }
            return , ([byte[]]@($Value | ForEach-Object { [byte]$_ }))
        }
        'MultiString' {
            if ($null -eq $Value) { return , ([string[]]@()) }
            return , ([string[]]@($Value))
        }
        default       { return [string]$Value }
    }
}

# Byte arrays are saved as plain numbers in the JSON journal
function ConvertTo-JournalData {
    param($Value, [string]$Kind)
    if ($null -eq $Value) { return $null }
    if ($Kind -eq 'Binary')      { return , ([int[]]@($Value | ForEach-Object { [int]$_ })) }
    if ($Kind -eq 'MultiString') { return , ([string[]]@($Value)) }
    return $Value
}

function Format-RegData {
    param($Value, [string]$Kind)
    switch ($Kind) {
        'DWord' {
            $u = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int32](ConvertTo-Int32Bits $Value)), 0)
            return ('{0} (0x{0:X})' -f $u)
        }
        'QWord'       { return [string]$Value }
        'Binary'      { return ((@($Value) | ForEach-Object { '{0:X2}' -f [int]$_ }) -join ' ') }
        'MultiString' { return ('"' + (@($Value) -join '", "') + '"') }
        default       { return ('"' + [string]$Value + '"') }
    }
}

function Test-RegDataEqual {
    param($A, $B, [string]$Kind)
    return ((Format-RegData $A $Kind) -ceq (Format-RegData $B $Kind))
}

function Get-RegState {
    param([string]$Path, [string]$Name)
    $st = @{ KeyExists = $false; Exists = $false; Kind = $null; Value = $null }
    $k = $null
    try { $k = Open-RegKey $Path } catch {}
    if ($k) {
        try {
            $st.KeyExists = $true
            if (@($k.GetValueNames()) -contains $Name) {
                $st.Exists = $true
                $st.Kind   = [string]$k.GetValueKind($Name)
                $st.Value  = $k.GetValue($Name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            }
        } catch {} finally { $k.Close() }
    }
    return $st
}

function Format-RegState {
    param($State)
    if (-not $State.Exists) { return 'not set' }
    return (Format-RegData $State.Value $State.Kind)
}

function Get-RegLabel {
    param([string]$Path, [string]$Name)
    $n = if ($Name) { $Name } else { '(Default)' }
    return ('{0}\{1}' -f (Split-RegPath $Path).Display, $n)
}

# The first key in the path that doesn't exist yet (so Undo can remove what we created)
function Get-MissingKeyRoot {
    param([string]$Path)
    $p = Split-RegPath $Path
    $cur = ''
    foreach ($part in @($p.Sub -split '\\' | Where-Object { $_ })) {
        $cur = if ($cur) { "$cur\$part" } else { $part }
        $test = "$($p.Root):\$cur"
        if (-not (Test-RegKey $test)) { return $test }
    }
    return $null
}

function Write-RegData {
    param([string]$Path, [string]$Name, $Value, [string]$Kind)
    $k = Open-RegKey $Path -Create
    if (-not $k) { throw "Could not open $Path" }
    try { $k.SetValue($Name, (ConvertTo-RegData $Value $Kind), [Microsoft.Win32.RegistryValueKind]$Kind) }
    finally { $k.Close() }
}

function Remove-RegData {
    param([string]$Path, [string]$Name)
    $k = Open-RegKey $Path -Write
    if ($k) { try { $k.DeleteValue($Name, $false) } finally { $k.Close() } }
}

function Test-RegTreeEmpty {
    param($Key)
    if ($Key.ValueCount -gt 0) { return $false }
    foreach ($n in $Key.GetSubKeyNames()) {
        $sk = $Key.OpenSubKey($n)
        if ($sk) {
            $empty = Test-RegTreeEmpty $sk
            $sk.Close()
            if (-not $empty) { return $false }
        }
    }
    return $true
}

# Deletes a key we created, but only if nothing has been put in it since
function Remove-RegTreeIfEmpty {
    param([string]$Path)
    $k = $null
    try { $k = Open-RegKey $Path } catch {}
    if (-not $k) { return }
    $empty = Test-RegTreeEmpty $k
    $k.Close()
    if (-not $empty) { return }
    $p = Split-RegPath $Path
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($p.Hive, [Microsoft.Win32.RegistryView]::Default)
    $base.DeleteSubKeyTree($p.Sub, $false)
}

# Used by every tweak to set a registry value
function Set-Reg {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    $label = Get-RegLabel $Path $Name
    $old   = Get-RegState $Path $Name
    $same  = $old.Exists -and $old.Kind -eq $Type -and (Test-RegDataEqual $old.Value $Value $Type)
    if ($Script:Preview) {
        if ($same) { Add-PreviewLine 'no change' "$label is already $(Format-RegData $Value $Type)" }
        else       { Add-PreviewLine 'would set' "$label = $(Format-RegData $Value $Type)   (now: $(Format-RegState $old))" }
        return
    }
    if ($same) { Write-Log "REG unchanged $label"; return }
    try {
        $created = if ($old.KeyExists) { $null } else { Get-MissingKeyRoot $Path }
        Write-RegData $Path $Name $Value $Type
        Save-JournalChange @{ Kind = 'Reg'; Path = $Path; Name = $Name; Existed = $old.Exists; OldKind = $old.Kind
                              OldValue = (ConvertTo-JournalData $old.Value $old.Kind); CreatedKey = $created
                              NewExists = $true; NewKind = $Type; NewValue = (ConvertTo-JournalData $Value $Type) }
        Write-Log "REG $label = $(Format-RegData $Value $Type) (was: $(Format-RegState $old))"
    } catch {
        Write-Log "REG FAILED $label : $($_.Exception.Message)"
        $Script:ChangeErrors++
    }
}

# Used by tweaks to delete a registry value
function Remove-Reg {
    param([string]$Path, [string]$Name)
    $label = Get-RegLabel $Path $Name
    $old   = Get-RegState $Path $Name
    if (-not $old.Exists) {
        if ($Script:Preview) { Add-PreviewLine 'no change' "$label is not set" }
        return
    }
    if ($Script:Preview) { Add-PreviewLine 'would delete' "$label   (now: $(Format-RegState $old))"; return }
    try {
        Remove-RegData $Path $Name
        Save-JournalChange @{ Kind = 'Reg'; Path = $Path; Name = $Name; Existed = $true; OldKind = $old.Kind
                              OldValue = (ConvertTo-JournalData $old.Value $old.Kind); CreatedKey = $null; NewExists = $false }
        Write-Log "REG deleted $label (was: $(Format-RegState $old))"
    } catch {
        Write-Log "REG DELETE FAILED $label : $($_.Exception.Message)"
        $Script:ChangeErrors++
    }
}

# ---------------- services ----------------
function Get-ServiceState {
    param([string]$Name)
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $svc) { return $null }
    $key = "HKLM:\SYSTEM\CurrentControlSet\Services\$($svc.Name)"
    $start = Get-RegValue $key 'Start'
    if ($null -eq $start) { $start = 3 }
    return @{
        Start   = [int]$start
        Delayed = ([int](Get-RegValue $key 'DelayedAutostart') -eq 1)
        Running = ($svc.Status -eq 'Running')
    }
}

function Format-StartType {
    param($State)
    switch ([int]$State.Start) {
        2       { if ($State.Delayed) { return 'Automatic (delayed)' } else { return 'Automatic' } }
        3       { return 'Manual' }
        4       { return 'Disabled' }
        default { return 'Boot/System' }
    }
}

function Set-ServiceStartup {
    param([string]$Name, [ValidateSet('Disabled', 'Manual', 'Automatic')][string]$Type, [switch]$Stop)
    $st = Get-ServiceState $Name
    if (-not $st) {
        if ($Script:Preview) { Add-PreviewLine 'no change' "service $Name is not installed" }
        return
    }
    $target   = @{ 'Disabled' = 4; 'Manual' = 3; 'Automatic' = 2 }[$Type]
    $willStop = $Stop -and $st.Running
    $same     = ($st.Start -eq $target) -and -not $willStop
    $now      = Format-StartType $st
    if ($st.Running) { $now += ', running' }
    if ($Script:Preview) {
        if ($same) { Add-PreviewLine 'no change' "service $Name is already $Type" }
        else {
            $extra = if ($willStop) { ' and stop it now' } else { '' }
            Add-PreviewLine 'would set' "service $Name startup = $Type$extra   (now: $now)"
        }
        return
    }
    if ($same) { return }
    Save-JournalChange @{ Kind = 'Service'; Name = $Name; OldStart = $st.Start; OldDelayed = $st.Delayed; WasRunning = $st.Running; NewStart = $target }
    if ($willStop) { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue }
    if ($st.Start -ne $target) {
        try { Set-Service -Name $Name -StartupType $Type -ErrorAction Stop }
        catch {
            try { Write-RegData "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" 'Start' $target 'DWord' }
            catch { $Script:ChangeErrors++; Write-Log "SERVICE FAILED $Name : $($_.Exception.Message)"; return }
        }
    }
    Write-Log "SERVICE $Name -> $Type (was: $now)"
}

function Restore-ServiceState {
    param($Change)
    $name  = [string]$Change.Name
    $start = [int]$Change.OldStart
    $key   = "HKLM:\SYSTEM\CurrentControlSet\Services\$name"
    $type  = switch ($start) { 2 { 'Automatic' } 3 { 'Manual' } 4 { 'Disabled' } default { $null } }
    $ok = $false
    if ($type) { try { Set-Service -Name $name -StartupType $type -ErrorAction Stop; $ok = $true } catch {} }
    if (-not $ok) { Write-RegData $key 'Start' $start 'DWord' }
    if ($start -eq 2 -and $Change.OldDelayed) { Write-RegData $key 'DelayedAutostart' 1 'DWord' }
    if ($Change.WasRunning) { Start-Service -Name $name -ErrorAction SilentlyContinue }
}

# ---------------- scheduled tasks ----------------
function Disable-TaskSafe {
    param([string]$TaskPath, [string]$TaskName)
    if (-not $Script:Has.Tasks) { return }
    $t = $null
    try { $t = Get-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction Stop } catch {}
    if (-not $t) {
        if ($Script:Preview) { Add-PreviewLine 'no change' "scheduled task $TaskPath$TaskName doesn't exist here" }
        return
    }
    if ($t.State -eq 'Disabled') {
        if ($Script:Preview) { Add-PreviewLine 'no change' "scheduled task $TaskPath$TaskName is already disabled" }
        return
    }
    if ($Script:Preview) { Add-PreviewLine 'would disable' "scheduled task $TaskPath$TaskName   (now: $($t.State))"; return }
    try {
        $t | Disable-ScheduledTask -ErrorAction Stop | Out-Null
        Save-JournalChange @{ Kind = 'Task'; TaskPath = $TaskPath; TaskName = $TaskName }
        Write-Log "TASK disabled $TaskPath$TaskName"
    } catch {
        Write-Log "TASK FAILED $TaskPath$TaskName : $($_.Exception.Message)"
        $Script:ChangeErrors++
    }
}

# ---------------- power ----------------
function Get-ActivePowerScheme {
    $ErrorActionPreference = 'Continue'
    $out = (powercfg /getactivescheme 2>$null) -join ' '
    if ($out -match "($Script:GuidPattern)\s*\(([^)]*)\)") { return @{ Guid = $Matches[1]; Name = $Matches[2] } }
    if ($out -match "($Script:GuidPattern)") { return @{ Guid = $Matches[1]; Name = $Matches[1] } }
    return $null
}

# Built-in Balanced plan: always present and can't be deleted
$Script:BalancedScheme = '381b4222-f694-41f0-9685-ff5bb260df2e'

# Is this power plan GUID in "powercfg /list"?
function Test-PowerSchemeListed {
    param([string]$Guid)
    if (-not $Guid) { return $false }
    $ErrorActionPreference = 'Continue'
    $list = (powercfg /list 2>$null) -join "`n"
    return [bool]($list -match [regex]::Escape($Guid))
}

# Finds the existing plan Set-PowerScheme should switch to, or $null if a copy has to be made.
# By GUID only: 1) the built-in plan, 2) our own copy (fixed GUID, same on every language).
# 3) Last resort: a copy made by an older version (random GUID) whose name is exactly $Label.
#    That only ever matched on English Windows, so it can't create duplicates; it just
#    stops older English installs from getting a second copy.
function Resolve-PowerSchemeTarget {
    param([string]$Guid, [string]$Label, [string]$OwnGuid)
    $ErrorActionPreference = 'Continue'
    $lines = @(powercfg /list 2>$null)
    $text = $lines -join "`n"
    if ($text -match [regex]::Escape($Guid)) { return $Guid }
    if ($OwnGuid -and ($text -match [regex]::Escape($OwnGuid))) { return $OwnGuid }
    $byName = '\(\s*' + [regex]::Escape($Label) + '\s*\)'
    foreach ($line in $lines) {
        if (([string]$line -match $byName) -and ([string]$line -match "($Script:GuidPattern)")) { return $Matches[1] }
    }
    return $null
}

# Switches to the plan $Guid. If Windows hides it (e.g. Ultimate Performance), a copy is
# made under the fixed GUID $OwnGuid; Undo deletes that copy again.
function Set-PowerScheme {
    param([string]$Guid, [string]$Label, [string]$OwnGuid)
    $current = Get-ActivePowerScheme
    $target = Resolve-PowerSchemeTarget $Guid $Label $OwnGuid
    $already = $false
    if ($current) {
        $already = ($current.Guid -eq $Guid) -or ($OwnGuid -and $current.Guid -eq $OwnGuid) -or ($target -and $current.Guid -eq $target)
    }
    if ($Script:Preview) {
        $nowName = if ($current) { $current.Name } else { 'unknown' }
        if ($already)          { Add-PreviewLine 'no change'    "power plan is already $Label" }
        elseif (-not $target)  { Add-PreviewLine 'would create' "$Label plan and switch to it   (now: $nowName)" }
        else                   { Add-PreviewLine 'would set'    "power plan = $Label   (now: $nowName)" }
        return $true
    }
    if ($already) { return $true }

    $created = $false
    if (-not $target) {
        if ($OwnGuid) {
            # Documented: powercfg /duplicatescheme SCHEME_GUID [DESTINATION_GUID]
            powercfg /duplicatescheme $Guid $OwnGuid 2>$null | Out-Null
            $code = $LASTEXITCODE
            # The list is the ground truth: if the copy is there it must be journaled (and undone)
            if (Test-PowerSchemeListed $OwnGuid) {
                $target = $OwnGuid
                if ($code -ne 0) { Write-Log "POWER duplicatescheme $Guid exited with $code but the copy exists" }
            } else {
                Write-Log "POWER could not create the $Label plan (powercfg exited with $code)"
            }
        } else {
            $out = (powercfg /duplicatescheme $Guid 2>$null) -join ' '
            if ($LASTEXITCODE -eq 0 -and $out -match "($Script:GuidPattern)") { $target = $Matches[1] }
            else { Write-Log "POWER could not create the $Label plan (powercfg exited with $LASTEXITCODE)" }
        }
        if (-not $target) { return $false }
        $created = $true
    }

    powercfg /setactive $target | Out-Null
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Log "POWER could not switch to $Label ($target), powercfg exited with $code"
        # Don't leave a copy behind that nothing will ever undo
        if ($created) { powercfg /delete $target 2>$null | Out-Null }
        # The plan exists but Windows refused to switch: that's a real failure, not "not available"
        throw "Couldn't switch to the $Label plan (powercfg exited with $code)"
    }
    # Journal order matters: Undo goes newest first, so the old plan is re-activated
    # BEFORE the copy is deleted (Windows won't delete the active plan).
    if ($created) { Save-JournalChange @{ Kind = 'PowerSchemeCreated'; Guid = $target; Name = $Label } }
    if ($current) { Save-JournalChange @{ Kind = 'Power'; OldScheme = $current.Guid; OldName = $current.Name; NewScheme = $target } }
    Write-Log "POWER plan -> $Label $target$(if ($created) { ' (created)' }) (was: $(if ($current) { $current.Name }))"
    return $true
}

# Reads the "plugged in" value of a power setting, in seconds
# Never throws: a missing or hidden setting (powercfg writes an error and exits non-zero) gives $null.
# Local 'Continue': under 'Stop' (e.g. a CI host), Windows PowerShell 5.1 turns powercfg
# stderr into a terminating error even with 2>$null.
function Get-PowerValueAC {
    param([string]$Scheme, [string]$Sub, [string]$Setting)
    $ErrorActionPreference = 'Continue'
    $hex = @()
    $out = @()
    try { $out = @(powercfg /query $Scheme $Sub $Setting 2>$null) } catch { return $null }
    if ($LASTEXITCODE -ne 0) { return $null }
    foreach ($l in $out) {
        if ($l -is [System.Management.Automation.ErrorRecord]) { continue }
        if ([string]$l -match '0x([0-9a-fA-F]+)\s*$') { $hex += $Matches[1] }
    }
    # Last two values are "Current AC" and "Current DC"
    if ($hex.Count -ge 2) { return [Convert]::ToInt64($hex[-2], 16) }
    return $null
}

function Format-Timeout {
    param($Seconds)
    if ($null -eq $Seconds) { return 'unknown' }
    if ([int64]$Seconds -eq 0) { return 'never' }
    return ('{0} min' -f [math]::Round([int64]$Seconds / 60))
}

# Sets how long until sleep/hibernate when plugged in (0 = never)
function Set-PowerTimeoutAC {
    param([ValidateSet('STANDBYIDLE', 'HIBERNATEIDLE')][string]$Setting, [string]$Label, [int]$Seconds)
    # Any plugged-in power value goes through Set-PowerValueAC; these are in the Sleep subgroup
    $null = Set-PowerValueAC 'SUB_SLEEP' $Setting $Label $Seconds
}

function Get-HibernateOn {
    $v = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
    if ($null -ne $v) { return ([int]$v -eq 1) }
    return [bool](Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction SilentlyContinue)
}

function Set-Hibernation {
    param([bool]$On)
    $was = Get-HibernateOn
    $word = if ($On) { 'on' } else { 'off' }
    if ($Script:Preview) {
        if ($was -eq $On) { Add-PreviewLine 'no change' "hibernation is already $word" }
        else { Add-PreviewLine 'would run' "powercfg /h $word   (hibernation is now $(if ($was) { 'on' } else { 'off' }))" }
        return
    }
    if ($was -eq $On) { return }
    powercfg /h $word | Out-Null
    if ($LASTEXITCODE -ne 0) {
        $Script:ChangeErrors++
        Write-Log "POWER FAILED hibernation $word : powercfg exited with $LASTEXITCODE"
        return
    }
    Save-JournalChange @{ Kind = 'Hibernate'; WasOn = $was; NewOn = $On }
    Write-Log "POWER hibernation $word"
}

# ---------------- things that can't be undone automatically ----------------
function Invoke-Step {
    param([string]$Description, [scriptblock]$Block)
    if ($Script:Preview) { Add-PreviewLine 'would run' $Description; return }
    & $Block
    Save-JournalChange @{ Kind = 'Note'; Text = $Description }
    Write-Log "STEP $Description"
}

function Restart-Explorer {
    $Script:NeedsExplorerRestart = $false
    if ($Script:Preview -or $Script:NonInteractive) { return }
    Pink "`n  Restarting Explorer to apply visual changes..."
    # Only this user's session: other users (fast user switching) keep their Explorer
    $sid = $null
    try { $sid = (Get-Process -Id $PID -ErrorAction Stop).SessionId } catch {}
    $mine = {
        @(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue |
            Where-Object { $null -eq $sid -or $_.SessionId -eq $sid })
    }
    $killed = @(& $mine)
    $killedIds = @($killed | ForEach-Object { $_.Id })
    foreach ($proc in $killed) {
        try { Stop-Process -Id $proc.Id -Force -ErrorAction Stop } catch {}
    }
    # Windows normally restarts the shell by itself (AutoRestartShell), un-elevated.
    # Wait up to ~10 s for that before starting it ourselves.
    $back = $false
    $tries = if ($killed.Count -gt 0) { 20 } else { 0 }
    for ($i = 0; $i -lt $tries; $i++) {
        Start-Sleep -Milliseconds 500
        # A new process id, so a killed one that hasn't fully exited yet doesn't count
        $new = @(& $mine | Where-Object { $killedIds -notcontains $_.Id })
        if ($new.Count -gt 0) { $back = $true; break }
    }
    if (-not $back) {
        try { Start-Process 'explorer.exe' -ErrorAction Stop } catch { Warn "Could not restart Explorer: $($_.Exception.Message)" }
    }
}

# ============================================================
# UNDO JOURNAL
# One record per tweak: { Title, Date, Explorer, Changes[] }
# ============================================================
function Get-TweakJournal {
    if (-not (Test-Path -LiteralPath $Script:JournalFile)) { return @() }
    try {
        $data = Get-Content -LiteralPath $Script:JournalFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        return @($data)
    } catch { return @() }
}

function Save-TweakJournal {
    param($Records)
    $arr = @($Records | Where-Object { $_ })
    if ($arr.Count -eq 0) { Remove-Item -LiteralPath $Script:JournalFile -Force -ErrorAction SilentlyContinue; return }
    ConvertTo-Json -InputObject $arr -Depth 8 | Set-Content -LiteralPath $Script:JournalFile -Encoding UTF8
}

function Start-TweakRecord {
    param([string]$Title, [bool]$Explorer)
    $Script:CurrentRecord = $null
    if ($Script:Preview) { return }
    $existing = @(Get-TweakJournal | Where-Object { $_.Title -eq $Title }) | Select-Object -First 1
    $changes = @()
    if ($existing) { $changes = @($existing.Changes | Where-Object { $_ }) }
    # Windows build at the time, so the drift check can say "Windows was updated since"
    $build = $null
    if ($Script:Sys -and $Script:Sys.Build) { $build = [int]$Script:Sys.Build }
    $Script:CurrentRecord = [pscustomobject]@{
        Title = $Title; Date = (Get-Date).ToString('yyyy-MM-dd HH:mm'); Explorer = $Explorer; Changes = $changes; Build = $build
    }
}

function Get-ChangeId {
    param($Change)
    switch ($Change.Kind) {
        'Reg'        { return ("Reg|{0}|{1}" -f $Change.Path, $Change.Name).ToLower() }
        'Service'    { return ("Service|{0}" -f $Change.Name).ToLower() }
        'Task'       { return ("Task|{0}{1}" -f $Change.TaskPath, $Change.TaskName).ToLower() }
        'Power'      { return 'Power|scheme' }
        'PowerSchemeCreated' { return ("PowerSchemeCreated|{0}" -f $Change.Guid).ToLower() }
        'PowerValue' { return ("PowerValue|{0}|{1}" -f $Change.Scheme, $Change.Setting).ToLower() }
        'Hibernate'  { return 'Hibernate' }
        'WakeDevice' { return ("WakeDevice|{0}" -f $Change.Name).ToLower() }
        default      { return ("Note|{0}" -f $Change.Text) }
    }
}

function Save-JournalChange {
    param([hashtable]$Change)
    if (-not $Script:CurrentRecord) { return }
    $id = Get-ChangeId $Change
    # If this tweak was applied before, keep the ORIGINAL value from the first time
    # (so Undo still goes back to how the PC was before any tweak). Only the New*
    # fields - what the tweak set - are refreshed, for the "Did Windows undo my tweaks?" check.
    $existing = @($Script:CurrentRecord.Changes | Where-Object { $_.Id -eq $id }) | Select-Object -First 1
    if ($existing) {
        $newKeys = @($Change.Keys | Where-Object { [string]$_ -like 'New*' })
        if ($newKeys.Count -eq 0) { return }
        foreach ($k in $newKeys) {
            if ($existing.PSObject.Properties[[string]$k]) { $existing.PSObject.Properties.Remove([string]$k) }
            $existing.PSObject.Properties.Add([System.Management.Automation.PSNoteProperty]::new([string]$k, $Change[$k]))
        }
    } else {
        $Change.Id = $id
        $Script:CurrentRecord.Changes = @($Script:CurrentRecord.Changes) + @([pscustomobject]$Change)
    }
    # Saved straight away, so even if something crashes halfway the change can still be undone
    $others = @(Get-TweakJournal | Where-Object { $_.Title -ne $Script:CurrentRecord.Title })
    Save-TweakJournal (@($others) + @($Script:CurrentRecord))
}

function Get-ChangeDescription {
    param($Change)
    switch ($Change.Kind) {
        'Reg' {
            $label = Get-RegLabel $Change.Path $Change.Name
            if ($Change.Existed) { return "restore $label = $(Format-RegData (ConvertTo-RegData $Change.OldValue $Change.OldKind) $Change.OldKind)" }
            return "delete $label (it didn't exist before)"
        }
        'Service' {
            $st = @{ Start = [int]$Change.OldStart; Delayed = [bool]$Change.OldDelayed }
            $extra = if ($Change.WasRunning) { ' and start it' } else { '' }
            return "set service $($Change.Name) back to $(Format-StartType $st)$extra"
        }
        'Task'       { return "re-enable scheduled task $($Change.TaskPath)$($Change.TaskName)" }
        'Power'      { return "switch the power plan back to $($Change.OldName)" }
        'PowerSchemeCreated' { return "delete the '$($Change.Name)' power plan this created" }
        'PowerValue' { return "set $(Get-PowerValueLabel $Change.Setting) (plugged in) back to $(Format-PowerValue $Change.Setting $Change.OldAC)" }
        'Hibernate'  { return "turn hibernation back $(if ($Change.WasOn) { 'on' } else { 'off' })" }
        'WakeDevice' { return "let $($Change.Name) wake the PC again" }
        default      { return [string]$Change.Text }
    }
}

function Undo-Change {
    param($Change)
    switch ($Change.Kind) {
        'Reg' {
            if ($Change.Existed) {
                Write-RegData $Change.Path $Change.Name (ConvertTo-RegData $Change.OldValue $Change.OldKind) $Change.OldKind
            } else {
                Remove-RegData $Change.Path $Change.Name
                if ($Change.CreatedKey) { Remove-RegTreeIfEmpty $Change.CreatedKey }
            }
        }
        'Service'    { Restore-ServiceState $Change }
        'Task'       { Enable-ScheduledTask -TaskPath $Change.TaskPath -TaskName $Change.TaskName -ErrorAction Stop | Out-Null }
        'Power' {
            $target = $Change.OldScheme
            # The old plan is gone (e.g. a copy that was deleted since): Balanced is the safe fallback
            if (-not (Test-PowerSchemeListed $target)) {
                Write-Log "UNDO power plan $($Change.OldName) ($target) no longer exists, switching to Balanced instead"
                $target = $Script:BalancedScheme
            }
            powercfg /setactive $target | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
        }
        'PowerSchemeCreated' {
            # Already gone (deleted by hand, or never kept): nothing to do
            if (-not (Test-PowerSchemeListed $Change.Guid)) { return }
            # Normally the old plan was re-activated just before this. If the copy is still
            # active anyway (tweaks undone out of order), Windows won't delete it: go to Balanced.
            $cur = Get-ActivePowerScheme
            if ($cur -and $cur.Guid -eq $Change.Guid) {
                powercfg /setactive $Script:BalancedScheme | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
            }
            powercfg /delete $Change.Guid | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
        }
        'PowerValue' {
            # The plan this value belonged to was deleted (a copy this app made): nothing to restore
            if (-not (Test-PowerSchemeListed $Change.Scheme)) { return }
            powercfg /setacvalueindex $Change.Scheme (Get-PowerValueSub $Change) $Change.Setting $Change.OldAC | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
            $cur = Get-ActivePowerScheme
            if ($cur) {
                powercfg /setactive $cur.Guid | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
            }
        }
        'Hibernate'  {
            powercfg /h $(if ($Change.WasOn) { 'on' } else { 'off' }) | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "powercfg exited with $LASTEXITCODE" }
        }
        'WakeDevice' { Undo-WakeDeviceChange $Change }
    }
}

# Undoes one tweak (all its changes, newest first). Returns how many changes failed.
function Undo-TweakRecord {
    param($Record)
    $changes = @($Record.Changes | Where-Object { $_ })
    [array]::Reverse($changes)
    $fails = 0
    $notes = @()
    foreach ($c in $changes) {
        if ($c.Kind -eq 'Note') { $notes += [string]$c.Text; continue }
        $desc = Get-ChangeDescription $c
        if ($Script:Preview) { Add-PreviewLine 'would' $desc; continue }
        try { Undo-Change $c; Write-Log "UNDO $desc" }
        catch {
            $fails++
            Write-Log "UNDO FAILED $desc : $($_.Exception.Message)"
            Warn "Couldn't $desc ($($_.Exception.Message))"
        }
    }
    foreach ($n in $notes) { Info "Can't be undone automatically: $n" }
    if (-not $Script:Preview) {
        Save-TweakJournal @(Get-TweakJournal | Where-Object { $_.Title -ne $Record.Title })
        if ($Record.Explorer) { $Script:NeedsExplorerRestart = $true }
    }
    return $fails
}

# Used by the self-test: is this change back to how it was?
function Test-ChangeRestored {
    param($Change)
    switch ($Change.Kind) {
        'Reg' {
            $now = Get-RegState $Change.Path $Change.Name
            if ($Change.Existed) {
                return ($now.Exists -and $now.Kind -eq $Change.OldKind -and
                        (Test-RegDataEqual $now.Value (ConvertTo-RegData $Change.OldValue $Change.OldKind) $Change.OldKind))
            }
            return (-not $now.Exists)
        }
        'Service' {
            $now = Get-ServiceState $Change.Name
            return ($null -ne $now -and $now.Start -eq [int]$Change.OldStart)
        }
        'Task' {
            $t = $null
            try { $t = Get-ScheduledTask -TaskPath $Change.TaskPath -TaskName $Change.TaskName -ErrorAction Stop } catch {}
            return ($null -ne $t -and $t.State -ne 'Disabled')
        }
        'Power' {
            $cur = Get-ActivePowerScheme
            if ($null -eq $cur) { return $false }
            # Undo falls back to Balanced when the old plan no longer exists
            if (-not (Test-PowerSchemeListed $Change.OldScheme)) { return ($cur.Guid -eq $Script:BalancedScheme) }
            return ($cur.Guid -eq $Change.OldScheme)
        }
        'PowerSchemeCreated' { return (-not (Test-PowerSchemeListed $Change.Guid)) }
        'PowerValue' {
            if (-not (Test-PowerSchemeListed $Change.Scheme)) { return $true }   # its plan was a copy that got deleted
            return ((Get-PowerValueAC $Change.Scheme (Get-PowerValueSub $Change) $Change.Setting) -eq [int64]$Change.OldAC)
        }
        'Hibernate'  { return ((Get-HibernateOn) -eq [bool]$Change.WasOn) }
        'WakeDevice' { return [bool](Test-WakeDeviceRestored $Change) }
        default      { return $true }
    }
}

# ------------------------------------------------------------
# File helpers
# ------------------------------------------------------------
function Test-FileExists {
    param([string]$Path)
    if (-not $Path) { return $false }
    try { return [System.IO.File]::Exists($Path) } catch { return $false }
}

function Get-FileInfo {
    param([string]$Path)
    $r = @{ Company = ''; Description = '' }
    if (Test-FileExists $Path) {
        try {
            $vi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($Path)
            if ($vi.CompanyName)     { $r.Company     = $vi.CompanyName.Trim() }
            if ($vi.FileDescription) { $r.Description = $vi.FileDescription.Trim() }
        } catch {}
    }
    return $r
}

# Works out which program a startup command actually runs
function Get-ExeFromCommand {
    param([string]$Command)
    if ([string]::IsNullOrWhiteSpace($Command)) { return '' }
    $c = [Environment]::ExpandEnvironmentVariables($Command.Trim())
    $path = ''
    if ($c.StartsWith('"')) {
        $end = $c.IndexOf('"', 1)
        if ($end -gt 1) { $path = $c.Substring(1, $end - 1) } else { $path = $c.Trim('"') }
    } elseif ($c -match '^(.+?\.(exe|com|bat|cmd|vbs|js|ps1|lnk|dll))(?=\s|,|$)') {
        $path = $Matches[1]
    } else {
        $path = ($c -split '\s+')[0]
    }

    # For things like rundll32 / wscript / cmd, find the real target in the arguments
    $leaf = ($path -split '[\\/]')[-1]
    if ($leaf -match '^(rundll32|wscript|cscript|cmd|powershell|pwsh|conhost|mshta|regsvr32|javaw?)(\.exe)?$') {
        $idx  = $c.IndexOf($leaf, [StringComparison]::OrdinalIgnoreCase)
        $rest = if ($idx -ge 0) { $c.Substring([Math]::Min($c.Length, $idx + $leaf.Length)) } else { $c }
        $m = [regex]::Matches($rest, '[A-Za-z]:\\[^"<>|*?\r\n]+?\.(exe|dll|vbs|js|ps1|bat|cmd|jar)')
        if ($m.Count -gt 0) { $path = $m[0].Value }
    }

    if ($path -and $path -notmatch '^[A-Za-z]:\\|^\\\\') {
        $cmd = Get-Command $path -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $path = $cmd.Source }
    }
    return $path
}

function Get-FolderSize {
    param([string[]]$Paths)
    $total = 0
    foreach ($p in $Paths) {
        if ($p -and (Test-Path -LiteralPath $p)) {
            $sum = (Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
            if ($sum) { $total += $sum }
        }
    }
    return [double]$total
}

# Our own data files, by full path (not "everything in the data folder")
function Get-ProtectedDataFiles {
    $list = @($Script:JournalFile, $Script:BackupFile, $Script:LogFile)
    if (Get-Command Get-PerfSnapshotFile -ErrorAction SilentlyContinue) {
        try { $list += [string](Get-PerfSnapshotFile) } catch {}
    }
    return $list
}

# True if $Path is our data folder ($Script:DataDir) or one of its parent
# folders, or one of our own data files (Undo journal, startup backup, log,
# performance snapshots, self-test journal copies), so cleanup never deletes
# them - even when the data folder had to fall back to TEMP itself.
# -Files: the list from Get-ProtectedDataFiles, so Clear-Folder reads it once per run
# instead of once per item (left out, it is read fresh here)
function Test-IsProtectedPath {
    param([string]$Path, $Files = $null)
    if (-not $Path) { return $false }
    $p = $Path.TrimEnd('\', '/')
    if (-not $p) { return $false }
    $cmp = [System.StringComparison]::OrdinalIgnoreCase

    $dataFiles = $Files
    if ($null -eq $dataFiles) { $dataFiles = @(Get-ProtectedDataFiles) }
    foreach ($f in @($dataFiles)) {
        if (-not $f) { continue }
        $ft = ([string]$f).TrimEnd('\', '/')
        if ($ft -and [string]::Equals($p, $ft, $cmp)) { return $true }
    }
    # Copies of the journal the self-test sets aside (tweaks_backup.json.before-selftest)
    if ($Script:JournalFile) {
        $j = ([string]$Script:JournalFile).TrimEnd('\', '/')
        if ($j -and $p.StartsWith($j + '.', $cmp)) { return $true }
    }

    if (-not $Script:DataDir) { return $false }
    $d = ([string]$Script:DataDir).TrimEnd('\', '/')
    if (-not $d) { return $false }
    if ([string]::Equals($p, $d, $cmp)) { return $true }
    return $d.StartsWith($p + '\', $cmp)
}

function Clear-Folder {
    param([string[]]$Paths)
    # Read fresh on every call (never cached between runs), so it always matches the current data files
    $protected = @(Get-ProtectedDataFiles)
    foreach ($p in $Paths) {
        if ($p -and (Test-Path -LiteralPath $p)) {
            Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
                if (-not (Test-IsProtectedPath $_.FullName -Files $protected)) {
                    Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }
}

# ------------------------------------------------------------
# Compatibility helpers
# ------------------------------------------------------------
# Which optional Windows tools exist on this PC (some are missing on
# Windows 8.1, Server, LTSC and stripped-down Windows builds)
$Script:Has = @{
    Tasks       = [bool](Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue)
    Appx        = [bool](Get-Command Get-AppxPackage -ErrorAction SilentlyContinue)
    Provisioned = [bool](Get-Command Get-AppxProvisionedPackage -ErrorAction SilentlyContinue)
    Storage     = [bool](Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue)
    RecycleBin  = [bool](Get-Command Clear-RecycleBin -ErrorAction SilentlyContinue)
}

# WMI query that never crashes: tries CIM, then old-style WMI, else returns nothing
function Get-CimSafe {
    param([string]$Class, [string]$Filter = '', [string]$Namespace = 'root/cimv2')
    try {
        if ($Filter) { return Get-CimInstance -Namespace $Namespace -ClassName $Class -Filter $Filter -ErrorAction Stop }
        return Get-CimInstance -Namespace $Namespace -ClassName $Class -ErrorAction Stop
    } catch {
        try {
            if (Get-Command Get-WmiObject -ErrorAction SilentlyContinue) {
                $ns = $Namespace -replace '/', '\'
                if ($Filter) { return Get-WmiObject -Namespace $ns -Class $Class -Filter $Filter -ErrorAction Stop }
                return Get-WmiObject -Namespace $ns -Class $Class -ErrorAction Stop
            }
        } catch {}
    }
    return $null
}

function Get-InstalledAppx {
    if (-not $Script:Has.Appx) { return @() }
    $list = @()
    try { $list = @(Get-AppxPackage -AllUsers -ErrorAction Stop) } catch {}
    if ($list.Count -eq 0) { try { $list = @(Get-AppxPackage -ErrorAction Stop) } catch {} }
    return $list
}

function Get-AllTasks {
    if (-not $Script:Has.Tasks) { return @() }
    try { return @(Get-ScheduledTask -ErrorAction Stop) } catch { return @() }
}

# ============================================================
# PC SCAN
# ============================================================
function Get-SystemProfile {
    Write-Host "  Scanning your PC, this takes a few seconds..." -ForegroundColor Gray
    $s = @{}

    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1

    # Windows name/build (registry fallback if WMI is broken)
    $s.Build = 0
    if ($os -and $os.BuildNumber) { $s.Build = [int]$os.BuildNumber }
    if (-not $s.Build) { $s.Build = [int](Get-RegValue $cv 'CurrentBuildNumber') }
    if (-not $s.Build) { $s.Build = [Environment]::OSVersion.Version.Build }
    $s.IsWin11 = $s.Build -ge 22000
    $s.OSName = if ($os -and $os.Caption) { ([string]$os.Caption).Trim() } else { [string](Get-RegValue $cv 'ProductName') }
    if ($s.IsWin11) { $s.OSName = $s.OSName -replace 'Windows 10', 'Windows 11' }   # registry still says "10" on Win11
    if (-not $s.OSName) { $s.OSName = 'Windows' }
    $s.Edition   = [string](Get-RegValue $cv 'EditionID')
    $s.IsHome    = $s.Edition -match '^Core'          # Home editions are "Core..."
    $s.IsServer  = ($s.OSName -match 'Server') -or ($os -and $os.ProductType -gt 1)
    $s.Arch      = $env:PROCESSOR_ARCHITECTURE
    if ($env:PROCESSOR_ARCHITEW6432) { $s.Arch = $env:PROCESSOR_ARCHITEW6432 }

    # RAM
    $s.RamGB = 0; $s.FreeRamGB = 0
    if ($os -and $os.TotalVisibleMemorySize) {
        $s.RamGB     = [math]::Round([double]$os.TotalVisibleMemorySize / 1MB, 1)
        $s.FreeRamGB = [math]::Round([double]$os.FreePhysicalMemory / 1MB, 1)
    }

    # Uptime (CIM gives a date, old WMI gives a string)
    $s.UptimeDays = 0; $s.UptimeText = 'Unknown'
    try {
        $boot = $os.LastBootUpTime
        if ($boot -is [string]) { $boot = [Management.ManagementDateTimeConverter]::ToDateTime($boot) }
        if ($boot -is [datetime]) {
            $up = (Get-Date) - $boot
            $s.UptimeDays = [int][math]::Floor($up.TotalDays)
            $s.UptimeText = "{0} day(s), {1} hour(s)" -f $s.UptimeDays, $up.Hours
        }
    } catch {}

    # Laptop or desktop
    $cs = Get-CimSafe 'Win32_ComputerSystem' | Select-Object -First 1
    $chassis = @(Get-CimSafe 'Win32_SystemEnclosure' | ForEach-Object { $_.ChassisTypes })
    $portable = [bool]($chassis | Where-Object { @(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32) -contains $_ })
    $hasBattery = [bool](Get-CimSafe 'Win32_Battery')
    $s.IsLaptop = $portable -or ($cs -and $cs.PCSystemType -eq 2) -or ($hasBattery -and -not $chassis.Count)

    # Who is signed in vs. who is running this (matters for per-user settings)
    $s.RunningAs   = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $s.ConsoleUser = if ($cs -and $cs.UserName) { [string]$cs.UserName } else { '' }

    $cpu = Get-CimSafe 'Win32_Processor' | Select-Object -First 1
    $s.CPU = if ($cpu -and $cpu.Name) { ([string]$cpu.Name).Trim() } else { [string](Get-RegValue 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' 'ProcessorNameString') }
    if (-not $s.CPU) { $s.CPU = 'Unknown' }
    $s.GPUs = @(Get-CimSafe 'Win32_VideoController' | ForEach-Object { $_.Name } | Where-Object { $_ })
    $s.HasNvidia    = [bool]($s.GPUs -match 'NVIDIA')
    $s.HasAMDGpu    = [bool]($s.GPUs -match 'AMD|Radeon')
    $s.HasDedicated = [bool](@($s.GPUs | Where-Object { Test-GpuDedicated $_ }).Count)

    # System drive
    $s.DiskType = 'Unknown'
    if ($Script:Has.Storage) { try {
        $part = Get-Partition -DriveLetter $env:SystemDrive.Substring(0, 1) -ErrorAction Stop
        $pd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { [string]$_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if ($pd) {
            $s.DiskType = [string]$pd.MediaType
            if ([string]$pd.BusType -eq 'NVMe') { $s.DiskType = 'NVMe SSD' }
        }
    } catch {} }
    $s.IsSSD = $s.DiskType -match 'SSD|NVMe'
    $s.IsHDD = $s.DiskType -eq 'HDD'
    $ld = Get-CimSafe 'Win32_LogicalDisk' "DeviceID='$($env:SystemDrive)'" | Select-Object -First 1
    if (-not $ld) { try { $ld = [System.IO.DriveInfo]::new($env:SystemDrive) | Select-Object @{ n = 'Size'; e = { $_.TotalSize } }, @{ n = 'FreeSpace'; e = { $_.AvailableFreeSpace } } } catch {} }
    if ($ld -and $ld.Size) {
        $s.DiskFreeGB = [math]::Round($ld.FreeSpace / 1GB, 1)
        $s.DiskSizeGB = [math]::Round($ld.Size / 1GB, 0)
        $s.DiskFreePct = [math]::Round(100 * $ld.FreeSpace / $ld.Size, 0)
    } else { $s.DiskFreeGB = 0; $s.DiskSizeGB = 0; $s.DiskFreePct = 100 }

    # Installed programs
    $s.Programs = @(Get-ItemProperty -Path $Script:UninstallKeys -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName } | ForEach-Object { [string]$_.DisplayName } | Sort-Object -Unique)

    $launchers = [ordered]@{
        'Steam'           = '^Steam$'
        'Epic Games'      = 'Epic Games Launcher'
        'Battle.net'      = 'Battle\.net'
        'EA app'          = '^EA app$|^Origin$'
        'Ubisoft Connect' = 'Ubisoft Connect|Uplay'
        'Riot Games'      = 'Riot Client|VALORANT|League of Legends'
        'GOG Galaxy'      = 'GOG GALAXY'
    }
    $s.GameLaunchers = @()
    foreach ($k in $launchers.Keys) { if ($s.Programs -match $launchers[$k]) { $s.GameLaunchers += $k } }

    $s.HasOneDrive = (Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe") -or
                     (Test-Path "$env:ProgramFiles\Microsoft OneDrive\OneDrive.exe") -or
                     (Test-Path "${env:ProgramFiles(x86)}\Microsoft OneDrive\OneDrive.exe") -or
                     [bool](Get-Process -Name 'OneDrive' -ErrorAction SilentlyContinue)
    $s.HasEdge = (Test-Path "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe") -or
                 (Test-Path "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe")

    $s.Appx = @(Get-InstalledAppx)
    $s.HasXbox = [bool]($s.Appx | Where-Object { $_.Name -like 'Microsoft.Xbox*' -or $_.Name -eq 'Microsoft.GamingApp' })

    # Memory Integrity (HVCI, "Core isolation"): service 2 in SecurityServicesRunning
    $s.HvciRunning = $false
    try {
        $dg = Get-CimSafe 'Win32_DeviceGuard' -Namespace 'root/Microsoft/Windows/DeviceGuard' | Select-Object -First 1
        if ($dg -and (@($dg.SecurityServicesRunning) -contains 2)) { $s.HvciRunning = $true }
    } catch {}

    $s.Health = @()

    return $s
}

# ============================================================
# HEALTH CHECKS (shown in the PC report)
# Each result: Status = OK / WARN / INFO, Text = what to tell the user
# ============================================================
function Get-HealthChecks {
    $results = [System.Collections.Generic.List[object]]::new()
    $add = { param($Status, $Text) $results.Add([pscustomobject]@{ Status = $Status; Text = $Text }) }

    # Read the repair state once. Problems it reports (UAC off, Defender turned off
    # by policy) get one WARN at the end with the "option 2 can fix this" hint,
    # so the matching checks below skip their own WARN for them.
    $repair = $null
    try { $repair = Get-RepairState } catch { Write-Log "HEALTH repair state failed: $($_.Exception.Message)" }
    # Set by the antivirus check below; tells the repair WARN whether Defender still runs
    $defenderActive = $false

    # ---- Disk health (SMART) ----
    try {
        $disksChecked = 0
        if ($Script:Has.Storage) {
            foreach ($pd in @(Get-PhysicalDisk -ErrorAction Stop)) {
                $disksChecked++
                $name = ([string]$pd.FriendlyName).Trim()
                $health = [string]$pd.HealthStatus
                $details = @()
                $worn = $false; $hot = $false
                try {
                    $rc = $pd | Get-StorageReliabilityCounter -ErrorAction Stop
                    if ($null -ne $rc.Wear -and [int]$rc.Wear -gt 0) {
                        $details += "$($rc.Wear)% worn"
                        if ([int]$rc.Wear -ge 90) { $worn = $true }
                    }
                    if ($rc.Temperature -and [int]$rc.Temperature -gt 0) {
                        $details += "$($rc.Temperature) C"
                        if ([int]$rc.Temperature -ge 70) { $hot = $true }
                    }
                } catch {}
                $detailText = if ($details.Count) { " ($($details -join ', '))" } else { '' }
                if ($health -eq 'Healthy' -and -not $worn -and -not $hot) {
                    & $add 'OK' "Disk '$name': healthy$detailText"
                } elseif ($health -eq 'Healthy') {
                    $why = if ($worn) { 'almost worn out - back up your files and plan a replacement' } else { 'running hot - check airflow' }
                    & $add 'WARN' "Disk '$name': $why$detailText"
                } else {
                    & $add 'WARN' "Disk '$name': Windows reports it as '$health'$detailText - BACK UP YOUR FILES NOW, the drive may be failing"
                }
            }
        }
        if ($disksChecked -eq 0) {
            # Fallback: classic SMART failure prediction
            foreach ($d in @(Get-CimSafe 'MSStorageDriver_FailurePredictStatus' -Namespace 'root/wmi')) {
                $disksChecked++
                if ($d.PredictFailure) { & $add 'WARN' "A disk reports a SMART failure warning - BACK UP YOUR FILES NOW" }
                else { & $add 'OK' 'Disk SMART status: no failure predicted' }
            }
        }
        if ($disksChecked -eq 0) { & $add 'INFO' "Disk health: Windows doesn't report it on this PC" }
    } catch { Write-Log "HEALTH disk check failed: $($_.Exception.Message)" }

    # ---- Games on a hard disk (report only) ----
    try { foreach ($r in @(Get-GameDriveHealthChecks)) { if ($r) { $results.Add($r) } } } catch { Write-Log "HEALTH game drive check failed: $($_.Exception.Message)" }

    # ---- GPU driver ----
    try {
        foreach ($g in @(Get-CimSafe 'Win32_VideoController')) {
            $name = ([string]$g.Name).Trim()
            if (-not $name -or $name -match 'Remote Display|Hyper-V|Parsec|Virtual Display|Meta Virtual|Citrix|VMware SVGA|VirtualBox') { continue }
            if ($name -match 'Microsoft Basic (Display|Render)') {
                & $add 'WARN' "Graphics: no proper driver installed (using 'Microsoft Basic Display Adapter') - install your NVIDIA/AMD/Intel driver"
                continue
            }
            $date = $g.DriverDate
            if ($date -is [string]) { try { $date = [Management.ManagementDateTimeConverter]::ToDateTime($date) } catch { $date = $null } }
            if ($date -isnot [datetime]) { & $add 'INFO' "GPU '$name': driver $($g.DriverVersion)"; continue }
            $months = [int][math]::Floor(((Get-Date) - $date).TotalDays / 30.4)
            $where = if ($name -match 'NVIDIA') { 'the NVIDIA app or nvidia.com' }
                     elseif ($name -match 'AMD|Radeon') { 'AMD Software: Adrenalin Edition or amd.com' }
                     elseif ($name -match 'Intel') { 'the Intel Driver & Support Assistant (or your laptop maker)' }
                     else { "the maker's website" }
            $text = "GPU '$name': driver from $($date.ToString('yyyy-MM-dd')) ($months month(s) old)"
            if ($months -ge 12)    { & $add 'WARN' "$text - update it from $where" }
            elseif ($months -ge 6) { & $add 'INFO' "$text - a newer one is probably available from $where" }
            else                   { & $add 'OK'   $text }
        }
    } catch { Write-Log "HEALTH gpu check failed: $($_.Exception.Message)" }

    # ---- Devices with problems / missing drivers (report only) ----
    try { foreach ($r in @(Get-DeviceHealthChecks)) { if ($r) { $results.Add($r) } } } catch { Write-Log "HEALTH device check failed: $($_.Exception.Message)" }

    # ---- RAM speed (XMP / EXPO) ----
    try {
        $sticks = @(Get-CimSafe 'Win32_PhysicalMemory' | Where-Object { $_.Speed })
        if ($sticks.Count) {
            $rated   = [int](($sticks | Measure-Object -Property Speed -Minimum).Minimum)
            $current = [int](($sticks | Where-Object { $_.ConfiguredClockSpeed } | Measure-Object -Property ConfiguredClockSpeed -Minimum).Minimum)
            if ($current -gt 0 -and $current * 2 -eq $rated) { $current = $rated }   # some PCs report MHz instead of MT/s
            $isDesktop = -not $Script:Sys.IsLaptop
            if ($current -gt 0 -and $current -lt $rated) {
                if ($isDesktop) { & $add 'WARN' "RAM runs at $current MT/s but is rated for $rated MT/s - turn on XMP (Intel) / EXPO (AMD) in your BIOS for free performance" }
                else            { & $add 'INFO' "RAM runs at $current MT/s (rated $rated MT/s) - laptops usually can't change this" }
            } elseif ($current -gt 0) {
                # Windows can only see the standard (JEDEC) speed, so a kit sold as faster can still have XMP/EXPO off
                $jedec = @(1600, 1866, 2133, 2400, 2666, 2933, 3200, 4800, 5200, 5600)
                if ($isDesktop -and $jedec -contains $current) {
                    & $add 'INFO' "RAM runs at $current MT/s (a standard speed). If your RAM kit is sold as faster (check its box/label), turn on XMP/EXPO in the BIOS"
                } else {
                    & $add 'OK' "RAM runs at $current MT/s"
                }
            }
        }
    } catch { Write-Log "HEALTH ram check failed: $($_.Exception.Message)" }

    # ---- Antivirus (Defender + anything registered with Security Center) ----
    try {
        $avOn = New-Object System.Collections.Generic.List[string]
        $avGotData = $false
        $mpOk = $false
        $defenderAge = -1
        if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {
            try {
                $mp = Get-MpComputerStatus -ErrorAction Stop
                if ($mp) {
                    $mpOk = $true
                    $avGotData = $true
                    if ($mp.AntivirusEnabled -and $mp.RealTimeProtectionEnabled) {
                        $defenderActive = $true
                        $avOn.Add('Microsoft Defender')
                        $upd = $mp.AntivirusSignatureLastUpdated
                        if ($upd -is [datetime] -and $upd.Year -gt 2000) {
                            $defenderAge = [int][math]::Floor(((Get-Date) - $upd).TotalDays)
                        }
                    }
                }
            } catch { Write-Log "HEALTH defender status unavailable: $($_.Exception.Message)" }
        }
        # SecurityCenter2 only exists on client Windows (not Server) - Get-CimSafe then returns nothing
        foreach ($av in @(Get-CimSafe 'AntiVirusProduct' -Namespace 'root/SecurityCenter2' | Where-Object { $_ })) {
            $avName = ([string]$av.displayName).Trim()
            if (-not $avName) { continue }
            if ($mpOk -and $avName -match 'Defender') { continue }   # already read from Get-MpComputerStatus
            $avGotData = $true
            try {
                $st = ConvertFrom-AvProductState ([int]$av.productState)
                if ($st.RealTimeOn -and -not $avOn.Contains($avName)) { $avOn.Add($avName) }
            } catch {}
        }
        if ($avOn.Count -gt 0) {
            $verb = if ($avOn.Count -gt 1) { 'are' } else { 'is' }
            & $add 'OK' "Antivirus: $($avOn -join ', ') $verb on"
        } elseif ($repair -and $repair.Defender) {
            # A policy turned Defender off: the repair WARN at the end covers it
            # (when Defender still runs, the OK line above shows and that WARN says "on, but")
            # (turning it on in Windows Security can't work while the policy is set)
        } elseif ($avGotData) {
            & $add 'WARN' 'No antivirus protection is turned on - turn on Microsoft Defender in Windows Security > Virus & threat protection'
        } else {
            & $add 'INFO' "Antivirus status: Windows doesn't report it on this PC"
        }
        if ($defenderActive -and $defenderAge -gt 7) {
            & $add 'WARN' "Defender virus definitions are $defenderAge days old - update them in Windows Security > Virus & threat protection > Protection updates"
        }
    } catch { Write-Log "HEALTH antivirus check failed: $($_.Exception.Message)" }

    # ---- Firewall ----
    try {
        if (Get-Command Get-NetFirewallProfile -ErrorAction SilentlyContinue) {
            $fwProfiles = @(Get-NetFirewallProfile -PolicyStore ActiveStore -ErrorAction Stop | Where-Object { $_ })
            if ($fwProfiles.Count) {
                # Enabled can be a bool or a GpoBoolean enum depending on the Windows version, so compare as text
                $fwOff = @($fwProfiles | Where-Object { $e = [string]$_.Enabled; $e -eq 'False' -or $e -eq '0' })
                if ($fwOff.Count -eq 0) {
                    & $add 'OK' 'Windows Firewall: on'
                } else {
                    $otherFw = @(Get-CimSafe 'FirewallProduct' -Namespace 'root/SecurityCenter2' | Where-Object { $_ -and $_.displayName } |
                        ForEach-Object { ([string]$_.displayName).Trim() } | Where-Object { $_ -and $_ -notmatch 'Windows Firewall|Windows Defender Firewall|Microsoft Defender Firewall' } | Sort-Object -Unique)
                    foreach ($p in $fwOff) {
                        if ($otherFw.Count) {
                            & $add 'INFO' "Windows Firewall is off for $($p.Name) networks - $($otherFw -join ', ') is handling the firewall instead"
                        } else {
                            & $add 'WARN' "Windows Firewall is off for $($p.Name) networks - turn it back on in Windows Security > Firewall & network protection"
                        }
                    }
                }
            }
        }
    } catch { Write-Log "HEALTH firewall check failed: $($_.Exception.Message)" }

    # ---- Restart pending for Windows Update ----
    try {
        if ((Test-RegKey 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or
            (Test-RegKey 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')) {
            & $add 'WARN' 'Windows is waiting for a restart to finish installing updates - restart before gaming or benchmarking.'
        }
    } catch { Write-Log "HEALTH pending restart check failed: $($_.Exception.Message)" }

    # ---- Last Windows update ----
    try {
        if (Get-Command Get-HotFix -ErrorAction SilentlyContinue) {
            # InstalledOn is often empty (and can fail to parse) - skip those
            $hfDates = @(Get-HotFix -ErrorAction Stop | ForEach-Object { $d = $null; try { $d = $_.InstalledOn } catch {}; if ($d -is [datetime]) { $d } })
            if ($hfDates.Count) {
                $newest = $hfDates | Sort-Object -Descending | Select-Object -First 1
                $hfDays = [int][math]::Floor(((Get-Date) - $newest).TotalDays)
                if ($hfDays -gt 60) { & $add 'WARN' "Last Windows update was $hfDays days ago - check Windows Update" }
                else                { & $add 'OK'   "Last Windows update: $($newest.ToString('yyyy-MM-dd'))" }
            }
        }
    } catch { Write-Log "HEALTH windows update check failed: $($_.Exception.Message)" }

    # ---- Is this Windows version still getting security updates? (+ Windows 11 readiness on Windows 10) ----
    try { foreach ($r in @(Get-SupportHealthChecks)) { if ($r) { $results.Add($r) } } }
    catch { Write-Log "HEALTH support status check failed: $($_.Exception.Message)" }

    # ---- User Account Control (missing values = Windows default, which is on) ----
    # Skipped when the repair state already found it: its WARN at the end covers it
    if (-not ($repair -and $repair.UAC)) {
        try {
            $uacKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
            $lua = Get-RegValue $uacKey 'EnableLUA'
            $cpba = Get-RegValue $uacKey 'ConsentPromptBehaviorAdmin'
            if ($null -ne $lua -and [int]$lua -eq 0) {
                & $add 'WARN' "User Account Control is turned off - Microsoft Store apps and Game Pass games won't start, and the PC is less protected"
            } elseif ($null -ne $cpba -and [int]$cpba -eq 0) {
                & $add 'WARN' 'UAC never asks before admin changes - less protected'
            }
        } catch { Write-Log "HEALTH uac check failed: $($_.Exception.Message)" }
    }

    # ---- Secure Boot / TPM (anti-cheat + Windows 11 needs) - info only ----
    if (($Script:Sys -and @($Script:Sys.GameLaunchers).Count -gt 0) -or ($Script:Sys -and $Script:Sys.IsWin11)) {
        try {
            # Read from the registry: Confirm-SecureBootUEFI throws on legacy BIOS and needs extra rights
            $sb = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' 'UEFISecureBootEnabled'
            if ($null -ne $sb -and [int]$sb -eq 1) {
                & $add 'OK' 'Secure Boot: on'
            } elseif ($null -ne $sb) {
                & $add 'INFO' "Secure Boot is off - some games' anti-cheat (Valorant on Windows 11, Battlefield 6, recent Call of Duty) need it; turn it on in your BIOS"
            } else {
                & $add 'INFO' "Secure Boot: not reported (the PC may be in legacy BIOS/CSM mode) - some games' anti-cheat (Valorant on Windows 11, Battlefield 6, recent Call of Duty) need UEFI with Secure Boot"
            }
        } catch { Write-Log "HEALTH secure boot check failed: $($_.Exception.Message)" }

        try {
            $tpm = Get-CimSafe 'Win32_Tpm' -Namespace 'root/cimv2/Security/MicrosoftTpm' | Where-Object { $_ } | Select-Object -First 1
            if ($tpm) {
                $tpmVer = ''
                if ($tpm.SpecVersion) { $tpmVer = ([string]$tpm.SpecVersion).Split(',')[0].Trim() }
                $tpmLabel = if ($tpmVer) { "TPM $tpmVer" } else { 'TPM' }
                if ($tpm.IsEnabled_InitialValue -eq $false) {
                    & $add 'INFO' "$tpmLabel is turned off - Windows 11 and some games' anti-cheat need it; turn it on in your BIOS (fTPM / PTT / Security Device)"
                } elseif ($tpmVer -like '2.0*') {
                    & $add 'OK' 'TPM 2.0: on'
                } else {
                    & $add 'INFO' "${tpmLabel}: on (Windows 11 and some games' anti-cheat need TPM 2.0)"
                }
            } else {
                & $add 'INFO' 'No TPM found'
            }
        } catch { Write-Log "HEALTH tpm check failed: $($_.Exception.Message)" }
    }

    # ---- Laptop battery wear ----
    try {
        if ($Script:Sys -and $Script:Sys.IsLaptop -and (Get-CimSafe 'Win32_Battery' | Where-Object { $_ })) {
            $designCap = 0.0
            foreach ($b in @(Get-CimSafe 'BatteryStaticData' -Namespace 'root/wmi' | Where-Object { $_ })) {
                if ($b.DesignedCapacity) { $designCap += [double]$b.DesignedCapacity }
            }
            $fullCap = 0.0
            foreach ($b in @(Get-CimSafe 'BatteryFullChargedCapacity' -Namespace 'root/wmi' | Where-Object { $_ })) {
                if ($b.FullChargedCapacity) { $fullCap += [double]$b.FullChargedCapacity }
            }
            if ($designCap -gt 0 -and $fullCap -gt 0) {
                $batPct = [int][math]::Round(100 * $fullCap / $designCap)
                if ($batPct -gt 100) { $batPct = 100 }   # new batteries can read a little above their rating
                if ($batPct -lt 60)     { & $add 'WARN' "Battery holds $batPct% of its original charge - consider replacing it" }
                elseif ($batPct -le 80) { & $add 'INFO' "Battery holds $batPct% of its original charge (some wear, normal for an older laptop)" }
                else                    { & $add 'OK'   "Battery health: $batPct% of its original charge" }
            }
        }
    } catch { Write-Log "HEALTH battery check failed: $($_.Exception.Message)" }

    # ---- Page file turned off ----
    try {
        $pcs = Get-CimSafe 'Win32_ComputerSystem' | Where-Object { $_ } | Select-Object -First 1
        if ($pcs -and -not $pcs.AutomaticManagedPagefile -and @(Get-CimSafe 'Win32_PageFileUsage' | Where-Object { $_ }).Count -eq 0) {
            & $add 'WARN' "No page file - games and apps can crash with 'out of memory' even with free RAM. Set Virtual memory back to 'System managed' (System > Advanced system settings > Performance > Advanced)."
        }
    } catch { Write-Log "HEALTH page file check failed: $($_.Exception.Message)" }

    # ---- Visual C++ / DirectX runtimes (fix: PC check-up > Fix games that won't start) ----
    try { foreach ($r in @(Get-RuntimeHealthChecks)) { if ($r) { $results.Add($r) } } }
    catch { Write-Log "HEALTH runtime check failed: $($_.Exception.Message)" }

    # ---- TRIM on SSDs (report only) ----
    try {
        if ($Script:Sys -and $Script:Sys.IsSSD) {
            $trimLines = @(& fsutil.exe behavior query DisableDeleteNotify 2>$null | ForEach-Object { [string]$_ })
            # Newer Windows prints one line for NTFS and one for ReFS - only the NTFS one matters for the system drive
            $trimOff = @($trimLines | Where-Object { $_ -match 'DisableDeleteNotify\s*=\s*1' -and $_ -notmatch 'ReFS' })
            if ($trimOff.Count) {
                & $add 'WARN' 'TRIM is turned off for your SSD - it slows the drive down over time. Fix: run  fsutil behavior set DisableDeleteNotify 0  as admin.'
            }
        }
    } catch { Write-Log "HEALTH trim check failed: $($_.Exception.Message)" }

    # ---- Memory Integrity (HVCI) ----
    try {
        # Reuse the PC scan's answer when there is one (saves a slow WMI query)
        $hvciOn = $false
        if ($Script:Sys -is [hashtable] -and $Script:Sys.ContainsKey('HvciRunning')) {
            $hvciOn = [bool]$Script:Sys.HvciRunning
        } else {
            $dg = Get-CimSafe 'Win32_DeviceGuard' -Namespace 'root/Microsoft/Windows/DeviceGuard' | Where-Object { $_ } | Select-Object -First 1
            $hvciOn = [bool]($dg -and (@($dg.SecurityServicesRunning) -contains 2))
        }
        if ($hvciOn) {
            & $add 'INFO' 'Memory Integrity (Core isolation) is on - more secure, but can cost a few % FPS in some games.'
        }
    } catch { Write-Log "HEALTH memory integrity check failed: $($_.Exception.Message)" }

    # ---- Display running below its refresh rate (report only) ----
    try { foreach ($r in @(Get-DisplayHealthChecks)) { if ($r) { $results.Add($r) } } }
    catch { Write-Log "HEALTH display check failed: $($_.Exception.Message)" }

    # ---- Processor slowed down by heat or power limits (report only) ----
    try { foreach ($r in @(Get-ThrottleHealthChecks)) { if ($r) { $results.Add($r) } } }
    catch { Write-Log "HEALTH throttle check failed: $($_.Exception.Message)" }

    # ---- Crashes and freezes in the last 30 days (details: PC check-up > Crash report) ----
    try { foreach ($c in @(Get-CrashHealthChecks)) { if ($c) { $results.Add($c) } } }
    catch { Write-Log "HEALTH crash check failed: $($_.Exception.Message)" }

    # ---- Damage left by other optimizer / debloat tools (fixable in option 2) ----
    # Only with the state read above, so a UAC/Defender problem is never reported twice
    try { if ($repair) { foreach ($r in @(Get-RepairHealthChecks -State $repair -DefenderActive $defenderActive)) { if ($r) { $results.Add($r) } } } }
    catch { Write-Log "HEALTH repair check failed: $($_.Exception.Message)" }

    return $results
}

function Get-HiberInfo {
    $hf = Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction SilentlyContinue
    if ($hf) { return @{ On = $true; GB = [math]::Round($hf.Length / 1GB, 1) } }
    # Fallback if the file can't be read: check the registry switch
    if ((Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled') -eq 1) {
        return @{ On = $true; GB = [math]::Round($Script:Sys.RamGB * 0.4, 1) }
    }
    return @{ On = $false; GB = 0 }
}

function Show-Banner {
    Clear-Host
    Write-Host ""
    Pink  "  =================================================="
    Pink  '   _'
    Pink  '  | |      ___  _ __ __  __ _ __    __ _'
    Pink  '  | |     / _ \| ''__|\ \/ /| ''_ \  / _` |'
    Pink  '  | |___ |  __/| |    >  < | | | || (_| |'
    Pink  '  |_____| \___||_|   /_/\_\|_| |_| \__,_|'
    Pink  ""
    Pink  "        O p t i m i z e r  v$($Script:Version)"
    Pink  "  =================================================="
    if ($Script:Preview) {
        Write-Host "   PREVIEW MODE - shows what would change, changes nothing" -ForegroundColor Cyan
    }
    Write-Host ""
}

function Show-SystemReport {
    $s = $Script:Sys
    Section "Your PC"
    $gpuText = if ($s.GPUs.Count) { $s.GPUs -join ' + ' } else { 'Unknown' }
    $kind    = if ($s.IsLaptop) { 'Laptop' } else { 'Desktop' }
    Write-Host ("   Windows  : {0} (build {1}, {2})" -f $s.OSName, $s.Build, $s.Arch)
    Write-Host ("   Type     : {0}" -f $kind)
    Write-Host ("   CPU      : {0}" -f $s.CPU)
    Write-Host ("   GPU      : {0}" -f $gpuText)
    Write-Host ("   RAM      : {0} GB ({1} GB free right now)" -f $s.RamGB, $s.FreeRamGB)
    Write-Host ("   Disk     : {0} {1} - {2} GB free of {3} GB ({4}%)" -f $env:SystemDrive, $s.DiskType, $s.DiskFreeGB, $s.DiskSizeGB, $s.DiskFreePct)
    Write-Host ("   Uptime   : {0}" -f $s.UptimeText)
    if ($s.GameLaunchers.Count) { Write-Host ("   Gaming   : {0}" -f ($s.GameLaunchers -join ', ')) }

    # Health checks
    if (-not $s.Health -or @($s.Health).Count -eq 0) { $s.Health = @(Get-HealthChecks) }
    if (@($s.Health).Count) {
        Write-Host ""
        Write-Host "   Health:" -ForegroundColor White
        foreach ($h in $s.Health) {
            $tag   = switch ($h.Status) { 'OK' { '[OK]' } 'WARN' { '[!!]' } default { '[i] ' } }
            $color = switch ($h.Status) { 'OK' { 'Green' } 'WARN' { 'Yellow' } default { 'Gray' } }
            Write-Host "    $tag " -ForegroundColor $color -NoNewline
            Write-Host $h.Text
            Write-Log "HEALTH $($h.Status): $($h.Text)"
        }
    }

    $on   = @($Script:LastScan | Where-Object { $_.Enabled })
    $safe = @($on | Where-Object { $_.Rec -eq 'Disable' })
    $run  = @($on | Where-Object { $_.Running })
    $runMB = ($run | Measure-Object -Property MemMB -Sum).Sum
    if (-not $runMB) { $runMB = 0 }
    Write-Host ("   Startup  : {0} things start with Windows ({1} running now using ~{2} MB, {3} safe to turn off)" -f $on.Count, $run.Count, $runMB, $safe.Count)

    # Tips based on the scan
    $tips = @()
    if ($s.UptimeDays -ge 7)            { $tips += "Your PC hasn't fully restarted in $($s.UptimeDays) days - a restart alone often fixes slowdowns." }
    if ($s.RamGB -lt 8)                 { $tips += "You have $($s.RamGB) GB of RAM - turning off startup apps will make a big difference." }
    if ($s.IsHDD)                       { $tips += "Windows is on a hard drive (HDD). Moving to an SSD is the single biggest speed upgrade you can make." }
    if ($s.DiskFreePct -lt 15)          { $tips += "Your $($env:SystemDrive) drive is only $($s.DiskFreePct)% free - run 'Clean junk files' from the menu." }
    if ($safe.Count -ge 3)              { $tips += "$($safe.Count) startup items are safe to turn off - try the Startup scanner (option 3)." }
    if ($s.IsLaptop)                    { $tips += "Laptop detected - tweaks that drain battery won't be marked as recommended." }
    if ($s.GameLaunchers.Count)         { $tips += "Games detected - don't miss the Gaming tweaks." }
    if ($s.IsHome)                      { $tips += "Windows Home edition: a few privacy settings are 'policies' that Home only partly follows. They're still safe to apply." }
    if ($s.IsServer)                    { $tips += "Windows Server detected - only apply tweaks you understand; some (Xbox, Store apps) don't exist here." }
    if (-not $Script:Has.Appx)          { $tips += "This Windows has no Store app support, so app removal is hidden." }
    if ($s.ConsoleUser -and $s.RunningAs -and ($s.ConsoleUser -ne $s.RunningAs)) {
        $tips += "You're signed in as $($s.ConsoleUser) but running this as $($s.RunningAs). Per-user settings (dark mode, taskbar, your startup apps) will apply to $($s.RunningAs)."
    }
    try { $driftTip = Get-DriftTip; if ($driftTip) { $tips += $driftTip } } catch {}
    if ($tips.Count) {
        Write-Host ""
        Write-Host "   Tips for your PC:" -ForegroundColor Cyan
        foreach ($t in $tips) { Write-Host "    * $t" -ForegroundColor Cyan }
    }

    Write-Log ("PC: {0} build {1} | {2} | CPU {3} | GPU {4} | RAM {5}GB | Disk {6} {7}GB free" -f $s.OSName, $s.Build, $kind, $s.CPU, $gpuText, $s.RamGB, $s.DiskType, $s.DiskFreeGB)
}

# ============================================================
# RESTORE POINT
# ============================================================
function New-RestorePoint {
    if ($Script:Preview) { Add-PreviewLine 'would create' 'a System Restore point'; return }
    Pink "`n  Creating a restore point (this can take a minute)..."
    # Windows allows only one restore point per 24 h unless this is 0. Set it only
    # for the duration of this call and put the old value back afterwards.
    $rpKey  = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $rpName = 'SystemRestorePointCreationFrequency'
    $rpOld  = $null
    try {
        $rpOld = Get-RegState $rpKey $rpName
        Write-RegData $rpKey $rpName 0 'DWord'
    } catch { Write-Log "RESTORE frequency override failed: $($_.Exception.Message)"; $rpOld = $null }
    try {
        if (Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue) {
            Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
            Checkpoint-Computer -Description 'Before Lerxna Optimizer' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        } else {
            Invoke-CimMethod -Namespace 'root/default' -ClassName 'SystemRestore' -MethodName 'Enable' -Arguments @{ Drive = "$env:SystemDrive\" } -ErrorAction SilentlyContinue | Out-Null
            $r = Invoke-CimMethod -Namespace 'root/default' -ClassName 'SystemRestore' -MethodName 'CreateRestorePoint' `
                -Arguments @{ Description = 'Before Lerxna Optimizer'; RestorePointType = [uint32]12; EventType = [uint32]100 } -ErrorAction Stop
            if ($r.ReturnValue -ne 0) { throw "Windows returned code $($r.ReturnValue)" }
        }
        Done "Restore point created. You can roll back from: Control Panel > Recovery > Open System Restore."
    } catch {
        Warn "Could not create a restore point: $($_.Exception.Message)"
        Info "System Protection might be turned off for $($env:SystemDrive). You can still continue."
    } finally {
        if ($rpOld) {
            try {
                if ($rpOld.Exists) { Write-RegData $rpKey $rpName (ConvertTo-RegData $rpOld.Value $rpOld.Kind) $rpOld.Kind }
                else { Remove-RegData $rpKey $rpName }
            } catch { Write-Log "RESTORE frequency reset failed: $($_.Exception.Message)" }
        }
    }
}

# ============================================================
# TWEAK DEFINITIONS
# ============================================================
# Each tweak: Cat, Title, Q (question), Note, Rec (recommended),
# Caution, Show (only asked if true), Interactive, Explorer,
# Reboot, Action (scriptblock)

$Script:Categories = @(
    'Fix problems found on your PC'
    'Performance'
    'Gaming'
    'Privacy & Telemetry'
    'Ads, Tips & Suggestions'
    'Appearance & Explorer'
    'Apps & Bloatware'
    'Windows Update'
    'Advanced (power users)'
)

$Script:TelemetryTasks = @(
    '\Microsoft\Windows\Application Experience\|Microsoft Compatibility Appraiser'
    '\Microsoft\Windows\Application Experience\|Microsoft Compatibility Appraiser Exp'
    '\Microsoft\Windows\Application Experience\|ProgramDataUpdater'
    '\Microsoft\Windows\Customer Experience Improvement Program\|Consolidator'
    '\Microsoft\Windows\Customer Experience Improvement Program\|UsbCeip'
    '\Microsoft\Windows\Autochk\|Proxy'
    '\Microsoft\Windows\DiskDiagnostic\|Microsoft-Windows-DiskDiagnosticDataCollector'
    '\Microsoft\Windows\Feedback\Siuf\|DmClient'
    '\Microsoft\Windows\Feedback\Siuf\|DmClientOnScenarioDownload'
    '\Microsoft\Windows\Sustainability\|SustainabilityTelemetry'
)

# Built-in apps. Useful = $true means "Remove the junk only" keeps it.
$Script:BloatApps = @(
    @{ Id = 'Microsoft.3DBuilder';                     Name = '3D Builder' }
    @{ Id = 'Microsoft.BingWeather';                   Name = 'Weather' }
    @{ Id = 'Microsoft.BingNews';                      Name = 'News' }
    @{ Id = 'Microsoft.BingFinance';                   Name = 'Money' }
    @{ Id = 'Microsoft.BingSports';                    Name = 'Sports' }
    @{ Id = 'Microsoft.BingTravel';                    Name = 'Travel' }
    @{ Id = 'Microsoft.BingFoodAndDrink';              Name = 'Food & Drink' }
    @{ Id = 'Microsoft.BingHealthAndFitness';          Name = 'Health & Fitness' }
    @{ Id = 'Microsoft.BingSearch';                    Name = 'Bing Search' }
    @{ Id = 'Microsoft.GetHelp';                       Name = 'Get Help' }
    @{ Id = 'Microsoft.Getstarted';                    Name = 'Tips' }
    @{ Id = 'Microsoft.MicrosoftOfficeHub';            Name = 'Microsoft 365 (Office) hub' }
    @{ Id = 'Microsoft.MicrosoftSolitaireCollection';  Name = 'Solitaire Collection' }
    @{ Id = 'Microsoft.MixedReality.Portal';           Name = 'Mixed Reality Portal' }
    @{ Id = 'Microsoft.Office.OneNote';                Name = 'OneNote (Store version)' }
    @{ Id = 'Microsoft.OneConnect';                    Name = 'Mobile Plans' }
    @{ Id = 'Microsoft.People';                        Name = 'People' }
    @{ Id = 'Microsoft.Print3D';                       Name = 'Print 3D' }
    @{ Id = 'Microsoft.SkypeApp';                      Name = 'Skype' }
    @{ Id = 'microsoft.windowscommunicationsapps';     Name = 'Mail & Calendar (old)' }
    @{ Id = 'Microsoft.WindowsFeedbackHub';            Name = 'Feedback Hub' }
    @{ Id = 'Microsoft.WindowsMaps';                   Name = 'Maps' }
    @{ Id = 'Microsoft.ZuneVideo';                     Name = 'Movies & TV' }
    @{ Id = 'Microsoft.MSPaint';                       Name = 'Paint 3D' }
    @{ Id = 'Microsoft.Whiteboard';                    Name = 'Whiteboard' }
    @{ Id = 'MicrosoftTeams';                          Name = 'Teams (personal, old)' }
    @{ Id = 'MSTeams';                                 Name = 'Teams (new)' }
    @{ Id = 'Microsoft.549981C3F5F10';                 Name = 'Cortana' }
    @{ Id = 'Microsoft.PowerAutomateDesktop';          Name = 'Power Automate' }
    @{ Id = 'Clipchamp.Clipchamp';                     Name = 'Clipchamp' }
    @{ Id = 'Microsoft.MicrosoftJournal';              Name = 'Journal' }
    @{ Id = 'Microsoft.Windows.DevHome';               Name = 'Dev Home' }
    @{ Id = 'Microsoft.Copilot';                       Name = 'Copilot app' }
    @{ Id = 'MicrosoftCorporationII.MicrosoftFamily';  Name = 'Microsoft Family' }
    @{ Id = '*CandyCrush*';                            Name = 'Candy Crush games' }
    @{ Id = '*BubbleWitch*';                           Name = 'Bubble Witch' }
    @{ Id = '*MarchofEmpires*';                        Name = 'March of Empires' }
    @{ Id = '*Disney*';                                Name = 'Disney+' }
    @{ Id = '*TikTok*';                                Name = 'TikTok' }
    @{ Id = '*Facebook*';                              Name = 'Facebook' }
    @{ Id = '*Instagram*';                             Name = 'Instagram' }
    @{ Id = '*LinkedIn*';                              Name = 'LinkedIn' }
    @{ Id = 'AmazonVideo.PrimeVideo';                  Name = 'Prime Video' }
    @{ Id = '*McAfee*';                                Name = 'McAfee (trial)' }
    # "Useful" apps - only removed if you pick them
    @{ Id = 'Microsoft.MicrosoftStickyNotes';          Name = 'Sticky Notes';        Useful = $true }
    @{ Id = 'Microsoft.Todos';                         Name = 'Microsoft To Do';     Useful = $true }
    @{ Id = 'Microsoft.WindowsAlarms';                 Name = 'Clock / Alarms';      Useful = $true }
    @{ Id = 'Microsoft.WindowsCamera';                 Name = 'Camera';              Useful = $true }
    @{ Id = 'Microsoft.WindowsSoundRecorder';          Name = 'Sound Recorder';      Useful = $true }
    @{ Id = 'Microsoft.YourPhone';                     Name = 'Phone Link';          Useful = $true }
    @{ Id = 'Microsoft.ZuneMusic';                     Name = 'Media Player';        Useful = $true }
    @{ Id = 'Microsoft.OutlookForWindows';             Name = 'Outlook (new)';       Useful = $true }
    @{ Id = 'MicrosoftCorporationII.QuickAssist';      Name = 'Quick Assist';        Useful = $true }
    @{ Id = '*Netflix*';                               Name = 'Netflix';             Useful = $true }
    @{ Id = '*Spotify*';                               Name = 'Spotify';             Useful = $true }
)

# Xbox Identity Provider and Xbox TCUI are left alone on purpose:
# many PC games need them to sign in.
$Script:XboxApps = @(
    @{ Id = 'Microsoft.GamingApp';                Name = 'Xbox app (Game Pass)'; Useful = $true }
    @{ Id = 'Microsoft.XboxApp';                  Name = 'Xbox Console Companion' }
    @{ Id = 'Microsoft.XboxGamingOverlay';        Name = 'Xbox Game Bar';        Useful = $true }
    @{ Id = 'Microsoft.XboxGameOverlay';          Name = 'Xbox Game Overlay' }
    @{ Id = 'Microsoft.XboxSpeechToTextOverlay';  Name = 'Xbox Speech-to-Text overlay' }
)

function Get-BloatServiceTargets {
    $targets = [System.Collections.Generic.List[object]]::new()
    # Game Pass / Xbox app installed: keep Gaming Services and the Xbox tasks (game installs, cloud saves).
    # Checks Microsoft.GamingApp only: the wider Xbox app check also matches XboxIdentityProvider, which most PCs have.
    $gamePass = $false
    if ($Script:Sys -and $Script:Sys.Appx) {
        $gamePass = [bool](@($Script:Sys.Appx) | Where-Object { $_.Name -eq 'Microsoft.GamingApp' })
    }
    $gameSvcs  = @('GamingServices', 'GameInputSvc')
    $gameTasks = @('*Xbox*', 'XblGameSaveTask')
    $services = @(
        @{ N = 'AdobeARMservice'; L = 'Adobe Acrobat update service'; T = 'Disabled' }
        @{ N = 'AUEPLauncher';    L = 'AMD User Experience Program';  T = 'Disabled' }
        @{ N = 'GamingServices';  L = 'Xbox Gaming Services (to Manual)'; T = 'Manual' }
        @{ N = 'GameInputSvc';    L = 'GameInput service (to Manual)';    T = 'Manual' }
    )
    foreach ($svc in $services) {
        if ($gamePass -and ($gameSvcs -contains $svc.N)) { continue }
        $found = Get-Service -Name $svc.N -ErrorAction SilentlyContinue
        if ($found -and $found.StartType -ne $svc.T -and $found.StartType -ne 'Disabled') {
            $targets.Add(@{ Kind = 'Service'; Name = $svc.N; Label = $svc.L; StartType = $svc.T })
        }
    }
    $tasks = @(Get-AllTasks | Where-Object { $_.State -ne 'Disabled' })
    $patterns = @(
        @{ P = '*Xbox*';                           L = 'Xbox background tasks' }
        @{ P = 'XblGameSaveTask';                  L = 'Xbox game save sync task' }
        @{ P = 'MicrosoftEdgeUpdateTaskMachine*';  L = 'Edge updater tasks' }
        @{ P = 'Adobe Acrobat Update Task';        L = 'Adobe updater task' }
        @{ P = 'Launch Adobe CCXProcess';          L = 'Adobe CCXProcess task' }
        @{ P = 'AMDInstallUEP';                    L = 'AMD telemetry tasks' }
        @{ P = 'StartAUEP';                        L = 'AMD telemetry tasks' }
        @{ P = 'NvTmRep*';                         L = 'NVIDIA telemetry tasks' }
        @{ P = 'NvTmMon*';                         L = 'NVIDIA telemetry tasks' }
    )
    foreach ($p in $patterns) {
        if ($gamePass -and ($gameTasks -contains $p.P)) { continue }
        foreach ($t in @($tasks | Where-Object { $_.TaskName -like $p.P })) {
            $targets.Add(@{ Kind = 'Task'; Name = $t.TaskName; Path = $t.TaskPath; Label = $p.L })
        }
    }
    return $targets
}

function Remove-AppxSafe {
    param([string]$Pattern, [string]$Name = $Pattern)
    if ($Script:Preview) { Add-PreviewLine 'would remove' "app: $Name"; return }
    Save-JournalChange @{ Kind = 'Note'; Text = "Removed app '$Name' - reinstall it from the Microsoft Store if you want it back" }
    foreach ($p in @($Script:Sys.Appx | Where-Object { $_.Name -like $Pattern })) {
        try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop }
        catch {
            try { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop }
            catch { Write-Log "APPX FAILED $($p.Name): $($_.Exception.Message)" }
        }
    }
    if ($null -eq $Script:Provisioned) {
        $Script:Provisioned = @()
        if ($Script:Has.Provisioned) { try { $Script:Provisioned = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop) } catch {} }
    }
    foreach ($pp in @($Script:Provisioned | Where-Object { $_.DisplayName -like $Pattern })) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $pp.PackageName -ErrorAction Stop | Out-Null } catch {}
    }
    Write-Log "APPX removed $Pattern"
}

function Invoke-AppRemoval {
    param($List, [string]$Title)
    $found = @($List | Where-Object {
        $pattern = $_.Id
        @($Script:Sys.Appx | Where-Object { $_.Name -like $pattern }).Count -gt 0
    })
    if ($found.Count -eq 0) {
        Info "None of these $Title apps are installed - nothing to remove."
        $Script:TweakCancelled = $true
        return
    }
    Write-Host ""
    Write-Host "   Found $($found.Count) $Title app(s) on this PC:" -ForegroundColor White
    $i = 0
    foreach ($a in $found) {
        $i++
        $tag = if ($a.Useful) { '   (useful to some people)' } else { '' }
        Write-Host ("   {0,3}. {1}" -f $i, $a.Name) -NoNewline
        Write-Host $tag -ForegroundColor DarkYellow
    }
    if ($Script:Preview) {
        Add-PreviewLine 'would ask' "which of these $($found.Count) apps to remove: $(($found | ForEach-Object { $_.Name }) -join ', ')"
        return
    }
    Write-Host ""
    Write-Host "   [1] Remove the junk only (keeps the ones marked useful)"
    Write-Host "   [2] Ask me about each one"
    Write-Host "   [3] Type the numbers to remove"
    Write-Host "   [4] Remove everything listed"
    Write-Host "   [0] Cancel"
    $c = Read-Choice "Choose [0-4]:" @('0', '1', '2', '3', '4')
    $toRemove = @()
    switch ($c) {
        '1' { $toRemove = @($found | Where-Object { -not $_.Useful }) }
        '2' { foreach ($a in $found) { if (Ask "Remove $($a.Name)?") { $toRemove += $a } } }
        '3' {
            $txt = Read-Host "  Numbers to remove (e.g. 1,3,5-7)"
            foreach ($n in @(Parse-Selection $txt $found.Count)) { $toRemove += $found[$n - 1] }
        }
        '4' { $toRemove = $found }
    }
    if ($toRemove.Count -eq 0) { $Script:TweakCancelled = $true; return }
    foreach ($a in $toRemove) {
        Write-Host "     Removing $($a.Name)..." -ForegroundColor DarkGray
        Remove-AppxSafe $a.Id $a.Name
    }
    $Script:Sys.Appx = @(Get-InstalledAppx)
    Info "Removed $($toRemove.Count) app(s). You can reinstall any of them from the Microsoft Store."
}

function Initialize-Tweaks {
    $s    = $Script:Sys
    $hib  = Get-HiberInfo
    $mi   = Get-MemoryIntegrityState
    $bloatTargets = @(Get-BloatServiceTargets)
    # A school/work policy can turn Storage Sense off; then the setting would do nothing
    $policyBlocksSS = (Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense' 'AllowStorageSenseGlobal') -eq 0
    $bloatLabels  = @($bloatTargets | ForEach-Object { $_.Label } | Select-Object -Unique)
    $laptopWarn   = if ($s.IsLaptop) { "`nYou're on a laptop: this uses more battery." } else { '' }
    $diskNote     = if ($s.IsHDD) { "Your Windows drive is a hard drive (HDD) - SysMain helps apps open faster there. Keeping it is recommended." }
                    elseif ($s.IsSSD) { "Your Windows drive is an SSD - SysMain gives very little benefit here." }
                    else { "Helps on hard drives, does very little on SSDs." }

    # Hybrid-graphics laptop (integrated + dedicated GPU): find games that may run on the slow GPU
    $iGpuCount = @($s.GPUs | Where-Object { Test-GpuIntegrated $_ }).Count
    $hybrid    = [bool]($s.IsLaptop -and $s.HasDedicated -and $iGpuCount -ge 1 -and $s.Build -ge 17763)
    $games     = @()
    if ($hybrid) { $games = @(Get-DetectedGames) }
    $dGpuName  = @($s.GPUs | Where-Object { Test-GpuDedicated $_ }) | Select-Object -First 1
    if (-not $dGpuName) { $dGpuName = 'dedicated graphics card' }
    $gameNames = (@($games | Select-Object -First 8 | ForEach-Object { [System.IO.Path]::GetFileName($_) }) -join ', ')
    if ($games.Count -gt 8) { $gameNames += ", and $($games.Count - 8) more" }
    $repair       = Get-RepairState

    $Script:Tweaks = @(
        # ---------------- FIX PROBLEMS FOUND ON YOUR PC ----------------
        # Undoes damage done by other "debloat" tools. Each one only shows
        # up when the problem really exists on this PC.
        @{ Cat = 'Fix problems found on your PC'; Title = 'Turn Windows Update back on'; Rec = $true; Show = [bool]$repair.WindowsUpdate
           Q = 'Turn Windows Update back on?'
           Note = "Something turned off Windows Update. Without it you miss security fixes and some games/Store apps won't install.$(Format-RepairFound $repair.WUDetails)"
           Action = { Invoke-RepairWindowsUpdate } }

        @{ Cat = 'Fix problems found on your PC'; Title = 'Turn Microsoft Defender back on'; Rec = $true; Show = [bool]$repair.Defender; NoRoundTrip = $true
           Q = 'Remove the policy that turns off all or part of Microsoft Defender (antivirus)?'
           Note = "A policy turns off all or part of Microsoft Defender, and no other antivirus is running.`nDefender may need a restart to turn back on. If Tamper Protection blocks the change, turn it on in Windows Security.$(Format-RepairFound $repair.DefenderPolicies)"
           Action = { Invoke-RepairDefender } }

        @{ Cat = 'Fix problems found on your PC'; Title = 'Turn User Account Control back on'; Rec = $true; Reboot = $true; Show = [bool]$repair.UAC
           Q = 'Turn User Account Control (UAC) back on?'
           Note = "With UAC off, Microsoft Store apps and Game Pass games won't start, and the PC is less protected. Needs a restart.$(Format-RepairFound $repair.UACDetails)"
           Action = { Invoke-RepairUAC } }

        @{ Cat = 'Fix problems found on your PC'; Title = 'Turn essential services back on'; Caution = $true; Reboot = $true; Show = [bool]$repair.Services
           Q = 'Turn disabled Windows services back on?'
           Note = (Format-RepairServicesNote $repair)
           Action = { Invoke-RepairServices } }

        @{ Cat = 'Fix problems found on your PC'; Title = 'Stop pinning Windows to an old version'; Rec = $true; Show = [bool](Test-SupportPinFixNeeded)
           Q = 'Stop pinning Windows to an old version, so Windows Update can install a supported one?'
           Note = (Format-SupportPinNote)
           Action = { Invoke-RepairSupportPin } }

        # ---------------- PERFORMANCE ----------------
        @{ Cat = 'Performance'; Title = 'Visual effects'; Rec = $true; Explorer = $true
           Q = 'Optimize visual effects? (turns off animations, keeps thumbnails and smooth fonts)'
           Note = 'Makes menus and windows feel snappier.'
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting' 3
               Set-Reg 'HKCU:\Control Panel\Desktop' 'UserPreferencesMask' ([byte[]](0x90, 0x12, 0x03, 0x80, 0x10, 0x00, 0x00, 0x00)) 'Binary'
               Set-Reg 'HKCU:\Control Panel\Desktop' 'MenuShowDelay' '0' 'String'
               Set-Reg 'HKCU:\Control Panel\Desktop' 'DragFullWindows' '1' 'String'
               Set-Reg 'HKCU:\Control Panel\Desktop' 'FontSmoothing' '2' 'String'
               Set-Reg 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate' '0' 'String'
               Set-Reg $Script:AdvKey 'TaskbarAnimations' 0
               Set-Reg 'HKCU:\Software\Microsoft\Windows\DWM' 'EnableAeroPeek' 0
           } }

        @{ Cat = 'Performance'; Title = 'High Performance power plan'; Rec = (-not $s.IsLaptop)
           Q = 'Switch to the High Performance power plan?'
           Note = "Keeps the CPU ready at full speed and stops sleep while plugged in.$laptopWarn"
           Action = {
               # Fixed GUID for our own copy, used only when Windows hides the built-in plan
               if (-not (Set-PowerScheme '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c' 'High performance' 'd7fb36bc-a923-4503-a669-8182bbddf453')) {
                   throw (New-Object System.NotSupportedException "High Performance isn't available on this PC (common on laptops with Modern Standby).")
               }
               Set-PowerTimeoutAC 'STANDBYIDLE' 'Sleep after' 0
               Set-PowerTimeoutAC 'HIBERNATEIDLE' 'Hibernate after' 0
           } }

        @{ Cat = 'Performance'; Title = 'Ultimate Performance power plan'; Show = (-not $s.IsLaptop)
           Q = 'Use the Ultimate Performance plan instead? (desktops only)'
           Note = "A step above High Performance - removes tiny power-saving delays.`nUses a bit more power at idle."
           Action = {
               # Windows hides Ultimate Performance; our copy of it gets this fixed GUID
               if (-not (Set-PowerScheme 'e9a42b02-d5df-448d-aa00-03f14749eb61' 'Ultimate Performance' 'bf570316-d480-4f37-906e-fd5887f881c6')) {
                   throw (New-Object System.NotSupportedException "Ultimate Performance isn't available on this edition of Windows.")
               }
               Set-PowerTimeoutAC 'STANDBYIDLE' 'Sleep after' 0
           } }

        @{ Cat = 'Performance'; Title = 'Turn off hibernation'; Show = $hib.On; Rec = (-not $s.IsLaptop)
           Q = "Turn off hibernation? (frees about $($hib.GB) GB of disk space)"
           Note = "Deletes hiberfil.sys. Also turns off Fast Startup.$(if ($s.IsLaptop) { "`nYou're on a laptop: you won't be able to hibernate anymore." })"
           Action = { Set-Hibernation $false } }

        @{ Cat = 'Performance'; Title = 'Turn off Fast Startup'; Show = $hib.On
           Q = 'Turn off Fast Startup?'
           Note = "Makes 'Shut down' a real full shutdown. Fixes a lot of driver/update weirdness`nbut boot takes a few seconds longer."
           Action = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0 } }

        @{ Cat = 'Performance'; Title = 'Disable SysMain (Superfetch)'; Show = [bool](Get-Service 'SysMain' -ErrorAction SilentlyContinue); Caution = $s.IsHDD
           Q = 'Disable SysMain (Superfetch)?'
           Note = $diskNote
           Action = { Set-ServiceStartup 'SysMain' 'Disabled' -Stop } }

        @{ Cat = 'Performance'; Title = 'Disable search indexing'; Caution = $true; Show = [bool](Get-Service 'WSearch' -ErrorAction SilentlyContinue)
           Q = 'Disable Windows Search indexing?'
           Note = "Stops background disk activity, but searching files in Start/Explorer/Outlook gets slower."
           Action = { Set-ServiceStartup 'WSearch' 'Disabled' -Stop } }

        @{ Cat = 'Performance'; Title = 'Stop background Store apps'
           Q = 'Stop Store apps from running in the background?'
           Note = "Saves RAM/CPU. Some Store apps (Mail, Phone Link, etc.) won't notify you until opened."
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' 'GlobalUserDisabled' 1
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BackgroundAppGlobalToggle' 0
           } }

        @{ Cat = 'Performance'; Title = 'Stop sharing updates with other PCs'; Rec = $true
           Q = 'Stop Windows from uploading updates to other PCs on the internet? (Delivery Optimization)'
           Note = 'Saves upload bandwidth. Updates still download normally.'
           Action = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0 } }

        # StoragePolicy values (the same ones Settings > Storage Sense writes):
        #  '01' on/off, '2048' how often (1/7/30 days, 0 = when space is low), '04' temp files,
        #  '08' Recycle Bin, '256' Recycle Bin age in days. '32'/'512' (Downloads) are deliberately NOT set.
        @{ Cat = 'Performance'; Title = 'Automatic cleanup (Storage Sense)'; Rec = $true
           Show = ($s.Build -ge 17763 -and -not $policyBlocksSS -and -not $s.IsServer)
           Q = 'Let Windows clean temp files and old Recycle Bin items automatically every month?'
           Note = "Never touches your Downloads folder or personal files."
           Action = {
               $sp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
               Set-Reg $sp '01' 1
               Set-Reg $sp '2048' 30
               Set-Reg $sp '04' 1
               Set-Reg $sp '08' 1
               Set-Reg $sp '256' 30
           } }

        @{ Cat = 'Performance'; Title = 'Faster shutdown'; Rec = $true
           Q = 'Make shutdown faster? (waits less for frozen apps/services)'
           Action = {
               Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control' 'WaitToKillServiceTimeout' '2000' 'String'
               Set-Reg 'HKCU:\Control Panel\Desktop' 'WaitToKillAppTimeout' '5000' 'String'
               Set-Reg 'HKCU:\Control Panel\Desktop' 'HungAppTimeout' '3000' 'String'
           } }

        @{ Cat = 'Performance'; Title = "Don't auto-restart on blue screen"; Rec = $true
           Q = "Don't auto-restart on a blue screen (BSOD)?"
           Note = 'So you can actually read the error code instead of it rebooting instantly.'
           Action = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\CrashControl' 'AutoReboot' 0 } }

        # ---------------- GAMING ----------------
        @{ Cat = 'Gaming'; Title = 'Game Mode on'; Rec = $true
           Q = 'Turn on Game Mode?'
           Note = 'Windows gives games priority and pauses some background work while you play.'
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AllowAutoGameMode' 1
               Set-Reg 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
           } }

        @{ Cat = 'Gaming'; Title = 'Turn off Game Bar recording'; Rec = $true
           Q = 'Turn off Xbox Game Bar recording completely?'
           Note = "Turns off background recording (that is what costs FPS) - this also turns off manual clips (Win+Alt+R) and Game Bar screenshots.`nUse OBS / NVIDIA / AMD recording instead if you want clips."
           Action = {
               Set-Reg 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled' 0
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' 'AllowGameDVR' 0
           } }

        @{ Cat = 'Gaming'; Title = 'Prioritize games and audio'; Rec = $true
           Q = 'Prioritize games and audio over background tasks? (removes network throttling)'
           Action = {
               $mm = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
               Set-Reg $mm 'NetworkThrottlingIndex' 4294967295   # 0xFFFFFFFF = no throttling
               Set-Reg $mm 'SystemResponsiveness' 10
               Set-Reg "$mm\Tasks\Games" 'GPU Priority' 8
               Set-Reg "$mm\Tasks\Games" 'Priority' 6
               Set-Reg "$mm\Tasks\Games" 'Scheduling Category' 'High' 'String'
               Set-Reg "$mm\Tasks\Games" 'SFIO Priority' 'High' 'String'
           } }

        @{ Cat = 'Gaming'; Title = 'Stop Windows powering down Wi-Fi and USB while plugged in'; Rec = $true
           Show = [bool](Test-PowerSavingAvailable)
           Q = 'Stop Windows putting Wi-Fi and USB devices to sleep to save power while plugged in?'
           Note = "Can fix Wi-Fi lag spikes, controllers or headsets dropping out, and mice or keyboards falling asleep.`nOnly the plugged-in settings of your power plan change - battery settings stay the same."
           Action = { Invoke-PowerSavingTweak } }

        @{ Cat = 'Gaming'; Title = 'Hardware-accelerated GPU scheduling'; Reboot = $true
           Show = ($s.Build -ge 19041 -and $s.HasDedicated)
           Q = 'Turn on Hardware-accelerated GPU scheduling (HAGS)?'
           Note = "Can lower input lag; needed for DLSS Frame Generation. Needs a restart.`nOn a few older GPUs/drivers it can cause stutter - you can turn it off in Settings > Display > Graphics."
           Action = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2 } }

        @{ Cat = 'Gaming'; Title = 'Turn off Memory Integrity'; Caution = $true; Reboot = $true
           Show = ($mi.Running -and -not $mi.Managed)
           Q = 'Turn off Memory Integrity (Core isolation)? Can give a few % more FPS.'
           Note = "Makes the PC less protected against malicious drivers.`nSome anti-cheats and work/school PCs require it - turn it back on in Windows Security > Device security, or with Undo. Needs a restart."
           Action = { Set-Reg 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 0 } }

        @{ Cat = 'Gaming'; Title = 'Turn off mouse acceleration'
           Q = "Turn off mouse acceleration ('Enhance pointer precision')?"
           Note = "Makes aim consistent - mouse moves the same distance no matter how fast you flick.`nTakes effect after you sign out."
           Action = {
               Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseSpeed' '0' 'String'
               Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold1' '0' 'String'
               Set-Reg 'HKCU:\Control Panel\Mouse' 'MouseThreshold2' '0' 'String'
           } }

        @{ Cat = 'Gaming'; Title = 'Disable Sticky Keys popup'; Rec = $true
           Q = 'Stop the Sticky Keys / Filter Keys popup when you spam Shift?'
           Action = {
               Set-Reg 'HKCU:\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'
               Set-Reg 'HKCU:\Control Panel\Accessibility\ToggleKeys' 'Flags' '58' 'String'
               Set-Reg 'HKCU:\Control Panel\Accessibility\Keyboard Response' 'Flags' '122' 'String'
           } }

        @{ Cat = 'Gaming'; Title = 'Run games on the fast graphics card'; Rec = $true
           Show = ($hybrid -and $games.Count -gt 0)
           Q = "Make your $($games.Count) detected game(s) always use the $($dGpuName)?"
           Note = "$gameNames`nUses more battery while gaming."
           Action = {
               $k = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
               $list = @(Get-DetectedGames)
               if ($list.Count -eq 0) { Info 'No games found.'; return }
               foreach ($exe in $list) {
                   $cur = Get-RegValue $k $exe
                   # Only change games set to "Let Windows decide" (GpuPreference=0) or with no
                   # GPU choice at all. A user's own "Power saving" (1) / "High performance" (2)
                   # is left alone. Other pairs in the value (e.g. SwapEffectUpgradeEnable=1;) are kept.
                   $pref = Get-DxSetting ([string]$cur) 'GpuPreference'
                   if ($null -eq $pref -or $pref -eq '0') {
                       Set-Reg $k $exe (Set-DxGlobalSetting ([string]$cur) 'GpuPreference' '2') 'String'
                   }
               }
           } }

        @{ Cat = 'Gaming'; Title = 'Optimizations for windowed games'
           Show = ($s.Build -ge 22621)
           Q = 'Turn on "Optimizations for windowed games"? (lower input lag in borderless/windowed games)'
           Note = "Windows 11 24H2 may already have this on. Turn it off in Settings > Display > Graphics if a game misbehaves."
           Action = {
               $k = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
               $cur = [string](Get-RegValue $k 'DirectXUserGlobalSettings')
               $new = Set-DxGlobalSetting $cur 'SwapEffectUpgradeEnable' '1'
               Set-Reg $k 'DirectXUserGlobalSettings' $new 'String'
           } }

        # ---------------- PRIVACY ----------------
        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable telemetry'; Rec = $true
           Q = 'Disable Windows telemetry and data collection?'
           Note = "Turns off the DiagTrack service and the telemetry scheduled tasks."
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry' 0
               Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection' 'AllowTelemetry' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'DoNotShowFeedbackNotifications' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowDeviceNameInTelemetry' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\SQMClient\Windows' 'CEIPEnable' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppCompat' 'AITEnable' 0
               Set-ServiceStartup 'DiagTrack' 'Disabled' -Stop
               foreach ($t in $Script:TelemetryTasks) {
                   $parts = $t -split '\|'
                   Disable-TaskSafe $parts[0] $parts[1]
               }
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Turn off cross-device features'
           Q = 'Turn off cross-device features (Nearby Sharing, Continue on PC)?'
           Note = "Nearby Sharing, 'Continue on PC' and Share across devices stop working; Phone Link may too."
           Action = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' 'EnableCdp' 0 } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable activity history'; Rec = $true
           Q = 'Disable activity history (Timeline / app & file tracking)?'
           Action = {
               $p = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'
               Set-Reg $p 'EnableActivityFeed' 0
               Set-Reg $p 'PublishUserActivities' 0
               Set-Reg $p 'UploadUserActivities' 0
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable advertising ID'; Rec = $true
           Q = 'Disable your advertising ID and personalized "tailored experiences"?'
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo' 'DisabledByGroupPolicy' 1
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
               Set-Reg 'HKCU:\Control Panel\International\User Profile' 'HttpAcceptLanguageOptOut' 1
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Stop typing/inking data collection'; Rec = $true
           Q = 'Stop Windows collecting your typing and handwriting data?'
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitInkCollection' 1
               Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization' 'RestrictImplicitTextCollection' 1
               Set-Reg 'HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore' 'HarvestContacts' 0
               Set-Reg 'HKCU:\Software\Microsoft\Personalization\Settings' 'AcceptedPrivacyPolicy' 0
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable Cortana & Bing search'; Rec = $true
           Q = 'Disable Cortana and Bing web results in Start menu search?'
           Note = 'Start search will only search your PC - faster and no web junk.'
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'AllowCortana' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'DisableWebSearch' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' 'ConnectedSearchUseWeb' 0
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'CortanaConsent' 0
               Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable Windows AI / Recall / Copilot'; Rec = $true
           Q = 'Disable Windows AI features (Recall, Copilot)?'
           Note = "Turns off Recall snapshots and the Copilot taskbar button.`nTo remove the Copilot app itself, use 'Remove built-in apps' later."
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1
               Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsAI' 'DisableAIDataAnalysis' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' 'AllowRecallEnablement' 0
               Set-Reg 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
               Set-Reg $Script:AdvKey 'ShowCopilotButton' 0
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable location services'; Caution = $true
           Q = 'Disable ALL location services?'
           Note = 'Weather, Maps, Find My Device and automatic time zone will stop working.'
           Action = {
               $p = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'
               Set-Reg $p 'DisableLocation' 1
               Set-Reg $p 'DisableLocationScripting' 1
               Set-Reg $p 'DisableWindowsLocationProvider' 1
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\DeviceAccess\Global\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}' 'Value' 'Deny' 'String'
               Set-Reg 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Sensor\Permissions\{BFA794E4-F964-4FDB-90F6-51056BFE4B44}' 'SensorPermissionState' 0
               Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' 'Value' 'Deny' 'String'
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' 'Value' 'Deny' 'String'
               Set-ServiceStartup 'lfsvc' 'Disabled' -Stop
               Disable-TaskSafe '\Microsoft\Windows\Location\' 'WindowsActionDialog'
               Disable-TaskSafe '\Microsoft\Windows\Location\' 'Notifications'
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Disable Windows Error Reporting'
           Q = 'Stop sending crash reports to Microsoft (Windows Error Reporting)?'
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting' 'Disabled' 1
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Stop Edge running in the background'; Show = $s.HasEdge; Rec = $true
           Q = 'Stop Microsoft Edge pre-loading at boot and running after you close it?'
           Note = "Turns off Startup Boost, background mode and shopping popups.`nEdge will say 'managed by your organization' - that's just these settings."
           Action = {
               $e = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
               Set-Reg $e 'StartupBoostEnabled' 0
               Set-Reg $e 'BackgroundModeEnabled' 0
               Set-Reg $e 'EdgeShoppingAssistantEnabled' 0
               Set-Reg $e 'ShowRecommendationsEnabled' 0
               Set-Reg $e 'HideFirstRunExperience' 1
           } }

        @{ Cat = 'Privacy & Telemetry'; Title = 'Stop Chrome and Brave running in the background'
           Show = [bool]((Test-BrowserInstalled 'chrome') -or (Test-BrowserInstalled 'brave')); Rec = $false
           Q = 'Stop Google Chrome / Brave keeping apps running in the background after you close the browser?'
           Note = "Turns off their background mode, so closing the last window really closes them.`nChrome/Brave will then show 'Managed by your organization' in their menu - that's how browser settings like this work. Undo removes it.`nDiscord has its own 'Minimize to tray' setting (Discord Settings > Windows Settings)."
           Action = {
               if (Test-BrowserInstalled 'chrome') { Set-Reg 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'BackgroundModeEnabled' 0 }
               if (Test-BrowserInstalled 'brave')  { Set-Reg 'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave' 'BackgroundModeEnabled' 0 }
           } }

        # ---------------- ADS ----------------
        @{ Cat = 'Ads, Tips & Suggestions'; Title = 'Disable ads & suggestions'; Rec = $true; Explorer = $true
           Q = 'Disable Windows ads, tips, "suggested" apps and lock screen promotions?'
           Note = 'Also stops Windows silently installing promoted apps like Candy Crush.'
           Action = {
               $cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
               foreach ($v in @('SubscribedContent-338387Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled',
                                'SubscribedContent-338393Enabled', 'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled',
                                'SubscribedContent-310093Enabled', 'SoftLandingEnabled', 'SystemPaneSuggestionsEnabled',
                                'SilentInstalledAppsEnabled', 'PreInstalledAppsEnabled', 'OemPreInstalledAppsEnabled',
                                'RotatingLockScreenOverlayEnabled')) {
                   Set-Reg $cdm $v 0
               }
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
               Set-Reg $Script:AdvKey 'ShowSyncProviderNotifications' 0
               Set-Reg $Script:AdvKey 'Start_IrisRecommendations' 0
               Set-Reg $Script:AdvKey 'Start_AccountNotifications' 0
               Set-Reg 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested' 'Enabled' 0
           } }

        @{ Cat = 'Ads, Tips & Suggestions'; Title = 'Disable Widgets / News feed'; Rec = $true; Explorer = $true
           Q = 'Disable Widgets and the News & Interests feed on the taskbar?'
           Note = 'Stops the news/weather feed that runs in the background.'
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds' 'EnableFeeds' 0
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' 'AllowNewsAndInterests' 0
               Set-Reg $Script:AdvKey 'TaskbarDa' 0
           } }

        # ---------------- APPEARANCE ----------------
        @{ Cat = 'Appearance & Explorer'; Title = 'Dark mode'; Explorer = $true
           Q = 'Enable dark mode?'
           Action = {
               $p = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
               Set-Reg $p 'AppsUseLightTheme' 0
               Set-Reg $p 'SystemUsesLightTheme' 0
               Set-Reg $p 'ColorPrevalence' 0
           } }

        @{ Cat = 'Appearance & Explorer'; Title = 'File Explorer setup'; Rec = $true; Explorer = $true
           Q = 'Set up File Explorer? (show file extensions + hidden files, open to This PC)'
           Note = 'Showing extensions helps you spot fake files like "photo.jpg.exe".'
           Action = {
               Set-Reg $Script:AdvKey 'HideFileExt' 0
               Set-Reg $Script:AdvKey 'Hidden' 1
               Set-Reg $Script:AdvKey 'LaunchTo' 1
           } }

        @{ Cat = 'Appearance & Explorer'; Title = 'Hide recent files in Quick Access'; Explorer = $true
           Q = 'Hide recent files and frequent folders in Explorer / Start?'
           Note = 'More privacy if other people use your PC.'
           Action = {
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' 'ShowRecent' 0
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' 'ShowFrequent' 0
               Set-Reg $Script:AdvKey 'Start_TrackDocs' 0
           } }

        @{ Cat = 'Appearance & Explorer'; Title = 'Taskbar cleanup'; Explorer = $true
           Q = $(if ($s.IsWin11) { 'Clean up the taskbar? (align left, search icon only, hide Task View and Chat)' } else { 'Clean up the taskbar? (search icon only, hide Task View)' })
           Action = {
               if ($Script:Sys.IsWin11) {
                   Set-Reg $Script:AdvKey 'TaskbarAl' 0
                   Set-Reg $Script:AdvKey 'TaskbarMn' 0
               }
               Set-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'SearchboxTaskbarMode' 1
               Set-Reg $Script:AdvKey 'ShowTaskViewButton' 0
           } }

        @{ Cat = 'Appearance & Explorer'; Title = 'Classic right-click menu'; Show = $s.IsWin11; Explorer = $true
           Q = 'Bring back the classic (full) right-click menu?'
           Note = "No more clicking 'Show more options' every time."
           Action = { Set-Reg 'HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32' '' '' 'String' } }

        @{ Cat = 'Appearance & Explorer'; Title = "'End task' on taskbar"; Show = ($s.Build -ge 22631); Rec = $true
           Q = "Add 'End task' to the taskbar right-click menu?"
           Note = 'Kill frozen apps without opening Task Manager.'
           Action = { Set-Reg "$($Script:AdvKey)\TaskbarDeveloperSettings" 'TaskbarEndTask' 1 } }

        # ---------------- APPS ----------------
        @{ Cat = 'Apps & Bloatware'; Title = 'Remove built-in bloat apps'; Interactive = $true; Show = $Script:Has.Appx
           Q = 'Remove built-in bloat apps? (shows you only the ones installed on this PC)'
           Action = { Invoke-AppRemoval -List $Script:BloatApps -Title 'built-in' } }

        @{ Cat = 'Apps & Bloatware'; Title = 'Remove Xbox apps'; Interactive = $true; Show = $s.HasXbox; Caution = $true
           Q = 'Remove Xbox apps?'
           Note = "Don't do this if you use Game Pass, Minecraft launcher or Game Bar.`nXbox sign-in components are kept so games still log in."
           Action = { Invoke-AppRemoval -List $Script:XboxApps -Title 'Xbox' } }

        @{ Cat = 'Apps & Bloatware'; Title = 'Disable background updaters & telemetry'; Show = ($bloatTargets.Count -gt 0); Rec = $true
           Q = 'Disable background updaters/telemetry found on your PC?'
           Note = "Found: $($bloatLabels -join ', ')`nApps still update when you open them."
           Action = {
               foreach ($t in @(Get-BloatServiceTargets)) {
                   if ($t.Kind -eq 'Service') { Set-ServiceStartup $t.Name $t.StartType -Stop:($t.StartType -eq 'Disabled') }
                   else { Disable-TaskSafe $t.Path $t.Name }
               }
           } }

        @{ Cat = 'Apps & Bloatware'; Title = 'Remove OneDrive'; Show = $s.HasOneDrive; Caution = $true; Explorer = $true; NoRoundTrip = $true
           Q = 'Uninstall OneDrive and stop it coming back?'
           Note = "Make sure everything is synced first. Files that are 'online-only' won't be on this PC after.`nYour OneDrive folder and local files are not deleted."
           Action = {
               Invoke-Step 'Close and uninstall OneDrive (reinstall it from microsoft.com/onedrive if you want it back)' {
                   Stop-Process -Name 'OneDrive' -Force -ErrorAction SilentlyContinue
                   $setup = "$env:SYSTEMROOT\SysWOW64\OneDriveSetup.exe"
                   if (-not (Test-Path $setup)) { $setup = "$env:SYSTEMROOT\System32\OneDriveSetup.exe" }
                   if (Test-Path $setup) {
                       Start-Process $setup '/uninstall' -NoNewWindow -Wait
                   } else {
                       $un = Get-ItemProperty -Path $Script:UninstallKeys -ErrorAction SilentlyContinue |
                             Where-Object { $_.DisplayName -like 'Microsoft OneDrive*' -and $_.UninstallString } | Select-Object -First 1
                       if ($un) { Start-Process 'cmd.exe' -ArgumentList "/c $($un.UninstallString)" -WindowStyle Hidden -Wait }
                   }
               }
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSyncNGSC' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' 'DisableFileSync' 1
               Remove-Reg 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'OneDrive'
               foreach ($odt in @(Get-AllTasks | Where-Object { $_.TaskName -like 'OneDrive*' })) {
                   Disable-TaskSafe $odt.TaskPath $odt.TaskName
               }
           } }

        # ---------------- WINDOWS UPDATE ----------------
        @{ Cat = 'Windows Update'; Title = 'No forced restarts'; Rec = $true
           Q = "Stop Windows Update from restarting your PC while you're signed in?"
           Note = "Windows won't restart for updates between 8 AM and 2 AM, or while you're signed in.`nSettings may say 'some settings are managed by your organization'."
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' 'NoAutoRebootWithLoggedOnUsers' 1
               # Active hours policy: 8 AM to 2 AM (18 h, the maximum span)
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'SetActiveHours' 1
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ActiveHoursStart' 8
               Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ActiveHoursEnd' 2
           } }

        @{ Cat = 'Windows Update'; Title = 'Exclude drivers from Windows Update'
           Q = 'Stop Windows Update from installing drivers?'
           Note = "Useful if Windows keeps replacing your GPU driver with an older one.`nYou'll need to update drivers yourself (NVIDIA/AMD/Intel apps)."
           Action = { Set-Reg 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ExcludeWUDriversInQualityUpdate' 1 } }

        # ---------------- ADVANCED ----------------
        # 'Terminals always as admin' was removed: a RUNASADMIN layer on cmd.exe / powershell.exe
        # makes non-elevated CreateProcess calls fail (error 740), breaking scripts, dev tools and
        # installers. Get-TerminalExes and the Undo menu repair stay so older installs can clean up.
        @{ Cat = 'Advanced (power users)'; Title = 'Block touch keyboard (TextInputHost)'; Caution = $true
           Q = 'Block the touch keyboard process (TextInputHost)?'
           Note = "WARNING: this also breaks the emoji panel (Win + .) and clipboard history (Win + V).`nDon't use on touchscreens. Can be undone from the Undo menu."
           Action = {
               Set-Reg 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\TextInputHost.exe' 'Debugger' 'invalid' 'String'
           } }
    )
}

function Get-TerminalExes {
    return @(
        "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        "$env:SystemRoot\System32\cmd.exe"
        "$env:LOCALAPPDATA\Microsoft\WindowsApps\wt.exe"
    )
}

function Invoke-Tweak {
    param($T)
    $Script:TweakCancelled = $false

    if ($Script:Preview) {
        Pink "     Preview: $($T.Title)"
        $Script:PreviewLog.Add("")
        $Script:PreviewLog.Add("== $($T.Title) ==")
        try {
            & $T.Action | Out-Null
            $Script:Previewed.Add($T.Title)
        } catch {
            if ($_.Exception -is [System.NotSupportedException]) {
                Info "$($T.Title): $($_.Exception.Message)"
                Write-Log "SKIP (not available): $($T.Title): $($_.Exception.Message)"
                $Script:Skipped.Add($T.Title)
            } else {
                Warn "$($T.Title): $($_.Exception.Message)"
                $Script:Failed.Add($T.Title)
            }
        }
        return
    }

    Pink "     Applying: $($T.Title)..."
    $errorsBefore = $Script:ChangeErrors
    Start-TweakRecord $T.Title ([bool]$T.Explorer)
    try {
        & $T.Action | Out-Null
        if ($Script:TweakCancelled) {
            Skip $T.Title
            $Script:Skipped.Add($T.Title)
            return
        }
        if ($Script:ChangeErrors -gt $errorsBefore) {
            Warn "$($T.Title): $($Script:ChangeErrors - $errorsBefore) setting(s) couldn't be changed (Windows blocked them). The rest were applied."
        }
        Done $T.Title
        $Script:Applied.Add($T.Title)
        if ($T.Explorer) { $Script:NeedsExplorerRestart = $true }
        if ($T.Reboot)   { $Script:NeedsReboot = $true }
    } catch {
        # "Not available on this PC" is not an error: skip it quietly
        if ($_.Exception -is [System.NotSupportedException]) {
            Info "$($T.Title): $($_.Exception.Message)"
            Write-Log "SKIP (not available): $($T.Title): $($_.Exception.Message)"
            $Script:Skipped.Add($T.Title)
        } else {
            Warn "$($T.Title) failed: $($_.Exception.Message)"
            $Script:Failed.Add($T.Title)
        }
    } finally {
        $Script:CurrentRecord = $null
    }
}

# Shows every change every tweak would make, without changing anything
function Invoke-PreviewAll {
    param($Tweaks)
    $wasPreview = $Script:Preview
    $Script:Preview = $true
    try {
        foreach ($cat in $Script:Categories) {
            $items = @($Tweaks | Where-Object { $_.Cat -eq $cat })
            if ($items.Count -eq 0) { continue }
            Section "$cat (preview)"
            foreach ($t in $items) { Invoke-Tweak $t }
        }
        Save-PreviewReport
    } finally {
        $Script:Preview = $wasPreview
    }
}

function Save-PreviewReport {
    if ($Script:PreviewLog.Count -eq 0) { return }
    $file = Join-Path $Script:DataDir ("preview_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $header = @(
        "Lerxna Optimizer v$($Script:Version) - preview report ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
        "Nothing was changed. This is what each option WOULD do on this PC."
        ""
    )
    try {
        Set-Content -LiteralPath $file -Value (@($header) + @($Script:PreviewLog)) -Encoding UTF8 -ErrorAction Stop
        Write-Host ""
        Done "Preview saved to: $file"
        $Script:PreviewLog.Clear()
    } catch {}
}

function Invoke-TweakWizard {
    Initialize-Tweaks
    $visible = @($Script:Tweaks | Where-Object { $null -eq $_.Show -or $_.Show })

    Section "System Tweaks ($($visible.Count) options for your PC)"
    Write-Host "   How do you want to go through them?"
    Write-Host ""
    Write-Host "   [1] Ask me about every tweak (Y/N for each)"
    Write-Host "   [2] Recommended - auto-apply the safe ones, ask me about the rest"
    Write-Host "   [3] Express - apply only the recommended ones, don't ask anything else"
    Write-Host "   [4] Preview - show me exactly what every tweak would change (changes nothing)"
    Write-Host "   [0] Back"
    if ($Script:Preview) { Write-Host "   (Preview mode is ON - whatever you pick, nothing will be changed)" -ForegroundColor Cyan }
    $mode = Read-Choice "Choose [0-4]:" @('0', '1', '2', '3', '4')
    if ($mode -eq '0') { return }
    if ($mode -eq '4') { Invoke-PreviewAll $visible; return }

    if ($mode -ne '1') {
        $autoList = @($visible | Where-Object { $_.Rec -and -not $_.Interactive })
        Write-Host ""
        $verb = if ($Script:Preview) { 'previewed' } else { 'applied automatically' }
        Write-Host "   These $($autoList.Count) recommended tweaks will be $($verb):" -ForegroundColor White
        foreach ($t in $autoList) { Write-Host "     + $($t.Title)" -ForegroundColor Green }
        if (-not (Ask "Go ahead?")) { return }
    }

    foreach ($cat in $Script:Categories) {
        $items = @($visible | Where-Object { $_.Cat -eq $cat })
        if ($items.Count -eq 0) { continue }

        $auto = @(); $ask = @()
        foreach ($t in $items) {
            if ($mode -ne '1' -and $t.Rec -and -not $t.Interactive) { $auto += $t } else { $ask += $t }
        }

        Section "$cat"
        foreach ($t in $auto) { Invoke-Tweak $t }

        if ($ask.Count -eq 0) { continue }
        if ($mode -eq '3') {
            foreach ($t in $ask) { $Script:Skipped.Add($t.Title) }
            Info "$($ask.Count) optional tweak(s) here were left alone (Express mode)."
            continue
        }

        if ($ask.Count -gt 1) {
            $label = if ($auto.Count) { "Look at the other $($ask.Count) $cat options?" } else { "Look at the $($ask.Count) $cat options?" }
            if (-not (Ask $label)) {
                foreach ($t in $ask) { Skip $t.Title; $Script:Skipped.Add($t.Title) }
                continue
            }
        }

        foreach ($t in $ask) {
            $tag = if ($t.Rec) { 'REC' } elseif ($t.Caution) { 'CAUTION' } else { 'CHOICE' }
            if (Ask $t.Q $tag $t.Note) { Invoke-Tweak $t }
            else { Skip $t.Title; $Script:Skipped.Add($t.Title) }
        }
    }

    if ($Script:NeedsExplorerRestart) { Restart-Explorer }
    Write-Host ""
    if ($Script:Preview) { Save-PreviewReport; Done "Preview finished - nothing was changed." }
    else { Done "System tweaks finished. Any of them can be undone from the Undo menu." }
}

# ============================================================
# STARTUP & BACKGROUND APPS SCANNER
# ============================================================

# What we know about common startup apps. First match wins, so the
# "Keep" entries come first, then "Choice", then "Disable".
$Script:KnownApps = @(
    # ---- KEEP ----
    @{ P = 'SecurityHealth|Windows Defender|MsMpEng|WindowsSecurity'; R = 'Keep'; N = 'Windows Security - keeps you protected' }
    @{ P = 'Avast|\bAVG\b|Avira|Bitdefender|Norton|McAfee|Kaspersky|\bESET\b|Malwarebytes|Sophos|Webroot|Trend ?Micro|F-Secure|Comodo|360 ?Total'; R = 'Keep'; N = 'Antivirus / security software' }
    @{ P = 'vgtray|vgc\.exe|Vanguard'; R = 'Keep'; N = 'Riot Vanguard anti-cheat - required for Valorant / League' }
    @{ P = 'Realtek|RtkAud|RAVCpl|RAVBg|Nahimic|Dolby|MaxxAudio|Waves|Sonic Studio|Sound ?Blaster|Creative Labs|\bDTS\b'; R = 'Keep'; N = 'Audio driver / sound enhancements' }
    @{ P = 'Synaptics|SynTP|\bELAN\b|ETDCtrl|Alps|Precision ?Touchpad'; R = 'Keep'; N = 'Touchpad driver' }
    @{ P = 'igfx|IntelGraphics|Intel.*Graphics|hkcmd|persistence'; R = 'Keep'; N = 'Intel graphics driver helper' }
    @{ P = 'Wacom|XP-Pen|Huion|OpenTabletDriver'; R = 'Keep'; N = 'Drawing tablet driver' }
    @{ P = 'Bluetooth|BTTray'; R = 'Keep'; N = 'Bluetooth helper' }
    @{ P = 'ctfmon|\bIME\b|TextInput'; R = 'Keep'; N = 'Keyboard / language input' }
    # ---- YOUR CHOICE ----
    @{ P = 'FACEIT'; R = 'Choice'; N = 'FACEIT anti-cheat - only needed when you play on FACEIT' }
    @{ P = 'AMDNoiseSuppression'; R = 'Disable'; N = 'AMD mic noise suppression - only needed if you use it' }
    @{ P = 'AMD.*(User Experience|UEP)|AUEP'; R = 'Disable'; N = 'AMD telemetry' }
    @{ P = 'RadeonSoftware|AMD Software|cncmd'; R = 'Choice'; N = 'AMD Radeon Software - needed for its overlay/hotkeys/Instant Replay' }
    @{ P = 'NVIDIA Broadcast'; R = 'Choice'; N = 'Needed if you use NVIDIA mic/camera effects' }
    @{ P = 'NvBackend|GeForce Experience|NVIDIA App|NvTmRep|ShadowPlay|nvcontainer'; R = 'Choice'; N = 'NVIDIA app - only needed for the overlay, recording or driver popups' }
    @{ P = 'Logi ?Options|LogiOptions|Logitech Options'; R = 'Choice'; N = 'Needed for custom mouse/keyboard buttons' }
    @{ P = 'LGHUB|G HUB|iCUE|Corsair|Razer|Synapse|SteelSeries|Armoury ?Crate|\bASUS\b|MSI Center|Dragon Center|Mystic Light|OpenRGB|SignalRGB|Alienware|NGENUITY|Wooting|Roccat|Turtle Beach|Glorious'; R = 'Choice'; N = 'Peripheral / RGB software - keep if you need your RGB, macros or DPI settings' }
    @{ P = 'Afterburner|RivaTuner|RTSS|Precision X|ThrottleStop|FanControl|Fan Control'; R = 'Choice'; N = 'Overclock / fan tool - keep if it applies your fan curve or overclock' }
    @{ P = 'Wallpaper ?Engine|wallpaper_engine|wallpaper32|wallpaper64|Lively'; R = 'Choice'; N = 'Animated wallpaper - keep if you want it on at boot' }
    @{ P = 'KeePass|Bitwarden|1Password|LastPass|Dashlane|NordPass|Proton Pass'; R = 'Choice'; N = 'Password manager' }
    @{ P = 'NordVPN|ExpressVPN|ProtonVPN|Surfshark|Mullvad|OpenVPN|WireGuard|CyberGhost|Windscribe|\bPIA\b|Private Internet Access|Tailscale|ZeroTier|Hamachi|AnyConnect|GlobalProtect|FortiClient'; R = 'Choice'; N = 'VPN - keep if you want it to connect automatically' }
    @{ P = 'Dropbox|Google ?Drive|GoogleDriveFS|iCloud|MEGAsync|pCloud|Box Sync|Sync\.com'; R = 'Choice'; N = 'Cloud sync - your files will not sync until you open it' }
    @{ P = 'OneDrive'; R = 'Choice'; N = 'OneDrive - your files will not sync until you open it' }
    @{ P = 'Greenshot|ShareX|Lightshot|Flameshot|Snagit|PowerToys|AutoHotkey|\bf\.?lux\b|DisplayFusion|TranslucentTB|RoundedTB|Rainmeter|EarTrumpet|voidtools|Everything\.exe|Flow ?Launcher|Rectangle'; R = 'Choice'; N = 'Utility you probably installed on purpose' }
    @{ P = 'Parsec|AnyDesk|TeamViewer|RustDesk|Chrome Remote|Sunshine'; R = 'Choice'; N = 'Remote access - keep only if you connect to this PC remotely' }
    @{ P = 'Docker|WSL|VirtualBox|VMware'; R = 'Choice'; N = 'Developer tool - keep if you need it running all the time' }
    @{ P = '\\HP\\|HP Inc|Hewlett|HPSA|HP Support|\bDell\b|SupportAssist|Lenovo|Vantage|\bAcer\b|Care Center|MyASUS|Samsung'; R = 'Choice'; N = 'PC maker utility - usually safe to turn off, but some control battery/fan modes' }
    @{ P = 'GamingServices'; R = 'Choice'; N = 'Needed for Game Pass / Xbox app games' }
    # ---- SAFE TO DISABLE ----
    @{ P = 'Discord'; R = 'Disable'; N = 'Opens Discord at boot - you can still open it yourself' }
    @{ P = 'Steam'; R = 'Disable'; N = 'Steam launcher - open it when you want to play' }
    @{ P = 'EpicGames|Epic Games'; R = 'Disable'; N = 'Epic Games launcher - open it when you want to play' }
    @{ P = 'Battle\.net|Blizzard'; R = 'Disable'; N = 'Battle.net launcher' }
    @{ P = 'EADesktop|EA app|\\Origin\\|Origin\.exe'; R = 'Disable'; N = 'EA app launcher' }
    @{ P = 'Ubisoft|Uplay|upc\.exe'; R = 'Disable'; N = 'Ubisoft Connect launcher' }
    @{ P = 'RiotClient|Riot Client'; R = 'Disable'; N = 'Riot Client launcher (not the anti-cheat)' }
    @{ P = 'GOG ?Galaxy'; R = 'Disable'; N = 'GOG Galaxy launcher' }
    @{ P = 'Rockstar'; R = 'Disable'; N = 'Rockstar launcher' }
    @{ P = 'Overwolf|CurseForge|Medal\.exe|Medal\.tv|\\Medal\\|Outplayed|Porofessor|Blitz|Mobalytics|U\.GG'; R = 'Disable'; N = 'Game overlay / companion app' }
    @{ P = 'Spotify'; R = 'Disable'; N = 'Opens Spotify at boot' }
    @{ P = 'Teams|ms-teams|MSTeams'; R = 'Disable'; N = 'Teams - keep only if you need it open for work/school' }
    @{ P = 'Skype'; R = 'Disable'; N = 'Skype' }
    @{ P = 'Zoom\.exe|\\Zoom\\|Zoom Video'; R = 'Disable'; N = 'Zoom - opens when you join a meeting anyway' }
    @{ P = 'Slack'; R = 'Disable'; N = 'Slack - keep if you need work notifications' }
    @{ P = 'WhatsApp|Telegram|\bSignal\b|Messenger|Viber'; R = 'Disable'; N = 'Chat app - opens at boot' }
    @{ P = 'MicrosoftEdgeAutoLaunch|msedge\.exe'; R = 'Disable'; N = 'Edge pre-loading itself in the background' }
    @{ P = 'GoogleChromeAutoLaunch|chrome\.exe|\bBrave\b|brave\.exe|\bOpera\b|opera\.exe|Vivaldi|Firefox'; R = 'Disable'; N = 'Browser auto-launch' }
    @{ P = 'Copilot'; R = 'Disable'; N = 'Copilot app' }
    @{ P = 'YourPhone|PhoneExperienceHost|Phone Link'; R = 'Disable'; N = 'Phone Link - opens when you need it' }
    @{ P = 'Cortana'; R = 'Disable'; N = 'Cortana' }
    @{ P = 'Xbox|GameBar'; R = 'Disable'; N = 'Xbox background helper' }
    @{ P = 'Adobe|Acrobat|CCXProcess|CoreSync|Creative Cloud|AdobeGC'; R = 'Disable'; N = 'Adobe background helper' }
    @{ P = 'iTunesHelper|iTunes|APSDaemon'; R = 'Disable'; N = 'iTunes helper' }
    @{ P = 'jusched|Java Update|Java Auto Updater'; R = 'Disable'; N = 'Java updater' }
    @{ P = 'CCleaner|Driver ?Booster|IObit|Advanced SystemCare|Restoro|Reimage|PC ?Cleaner|Wise Care|Glary'; R = 'Disable'; N = 'Cleaner/booster software - not needed' }
    @{ P = 'uTorrent|BitTorrent|qBittorrent|Deluge'; R = 'Disable'; N = 'Torrent client' }
    @{ P = 'Grammarly'; R = 'Disable'; N = 'Grammarly desktop' }
    @{ P = 'Cisco Webex|Webex'; R = 'Disable'; N = 'Webex - opens when you join a meeting' }
    @{ P = 'Update|Updater'; R = 'Disable'; N = 'Background updater - the app still updates when you open it' }
)

function Get-RecLabel {
    param([string]$Rec)
    switch ($Rec) { 'Disable' { 'SAFE TO DISABLE' } 'Keep' { 'KEEP' } default { 'YOUR CHOICE' } }
}
function Get-RecColor {
    param([string]$Rec)
    switch ($Rec) { 'Disable' { 'Green' } 'Keep' { 'Red' } default { 'Yellow' } }
}

function Set-Recommendation {
    param($Item)
    if ($Item.Missing) {
        $Item.Rec = 'Disable'
        $Item.Note = 'Points to a file that no longer exists (left over from an uninstalled app)'
        return
    }
    $text = '{0} {1} {2} {3}' -f $Item.Name, $Item.Command, $Item.Publisher, $Item.Description
    foreach ($k in $Script:KnownApps) {
        if ($text -match $k.P) { $Item.Rec = $k.R; $Item.Note = $k.N; return }
    }
    if ($Item.Publisher -match 'Microsoft') {
        $Item.Rec = 'Choice'; $Item.Note = 'Microsoft component - only turn off if you know what it does'
        return
    }
    $Item.Rec = 'Choice'
    $Item.Note = "Not in our list - turn it off if you don't need it running all the time"
}

function Get-ProcessMap {
    $map = @{}
    foreach ($p in Get-Process -ErrorAction SilentlyContinue) {
        $path = $null
        try { $path = $p.Path } catch {}
        if ($path) {
            $key = $path.ToLower()
            if (-not $map.ContainsKey($key)) { $map[$key] = [System.Collections.Generic.List[object]]::new() }
            $map[$key].Add($p)
        }
    }
    return $map
}

function Get-ApprovedEnabled {
    param([string]$ApprovedKey, [string]$ValueName)
    # Task Manager's format: first byte even = enabled, odd = disabled
    $st = Get-RegState $ApprovedKey $ValueName
    if ($st.Exists -and $st.Kind -eq 'Binary') {
        $bytes = @($st.Value)
        if ($bytes.Count -gt 0) { return (([int]$bytes[0] -band 1) -eq 0) }
    }
    return $true
}

# Same mechanism Task Manager's Startup tab uses - nothing is deleted
function Set-ApprovedState {
    param([string]$ApprovedKey, [string]$ValueName, [bool]$Enabled)
    if ($Enabled) {
        $bytes = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    } else {
        $bytes = [byte[]](@(3, 0, 0, 0) + [BitConverter]::GetBytes([long](Get-Date).ToFileTime()))
    }
    if (-not (Test-Path -LiteralPath $ApprovedKey)) { New-Item -Path $ApprovedKey -Force -ErrorAction Stop | Out-Null }
    New-ItemProperty -LiteralPath $ApprovedKey -Name $ValueName -Value $bytes -PropertyType Binary -Force -ErrorAction Stop | Out-Null
}

function New-StartupItem {
    param(
        [string]$Type, [string]$Name, [string]$Command, [string]$Exe = '',
        [bool]$Enabled = $true, [hashtable]$ProcMap = @{}, [hashtable]$Extra = @{},
        [object[]]$Processes = $null, [string]$Publisher = ''
    )
    if (-not $Exe) { $Exe = Get-ExeFromCommand $Command }
    $info = Get-FileInfo $Exe
    if ($null -eq $Processes) {
        $Processes = @()
        if ($Exe -and $ProcMap.ContainsKey($Exe.ToLower())) { $Processes = @($ProcMap[$Exe.ToLower()]) }
    }
    $mem = 0
    if ($Processes.Count -gt 0) { $mem = [math]::Round((($Processes | Measure-Object -Property WorkingSet64 -Sum).Sum) / 1MB) }
    $missing = $false
    if ($Type -ne 'Store' -and $Exe -match '^[A-Za-z]:\\') { $missing = -not (Test-FileExists $Exe) }
    $typeLabel = switch ($Type) { 'Run' { 'Startup' } 'Folder' { 'Startup' } 'Store' { 'Store app' } 'Task' { 'Task' } 'Service' { 'Service' } }
    $pub = if ($Publisher) { $Publisher } else { $info.Company }

    $obj = [pscustomobject]@{
        Key = ''; Type = $Type; TypeLabel = $typeLabel; Name = $Name; Command = $Command; Exe = $Exe
        Publisher = $pub; Description = $info.Description; Enabled = $Enabled
        Processes = $Processes; Running = ($Processes.Count -gt 0); MemMB = $mem; Missing = $missing
        Rec = ''; Note = ''; Scope = ''
        ApprovedKey = $null; ValueName = $null; Location = $null
        TaskPath = $null; TaskName = $null; ServiceName = $null; PrevStart = $null
    }
    foreach ($k in $Extra.Keys) { $obj.$k = $Extra[$k] }
    $obj.Key = '{0}|{1}|{2}|{3}|{4}|{5}' -f $obj.Type, $obj.ApprovedKey, $obj.ValueName, $obj.Location, $obj.TaskName, $obj.ServiceName
    Set-Recommendation $obj
    return $obj
}

function Get-StartupItems {
    $procMap = Get-ProcessMap
    $items = [System.Collections.Generic.List[object]]::new()

    # 1) Registry "Run" keys
    try {
    $runSources = @(
        @{ Key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run';             Approved = "$($Script:ApprovedHKCU)\Run";   Scope = 'This user' }
        @{ Key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run';             Approved = "$($Script:ApprovedHKLM)\Run";   Scope = 'All users' }
        @{ Key = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = "$($Script:ApprovedHKLM)\Run32"; Scope = 'All users' }
    )
    foreach ($src in $runSources) {
        $key = Get-Item -LiteralPath $src.Key -ErrorAction SilentlyContinue
        if (-not $key) { continue }
        foreach ($valueName in $key.GetValueNames()) {
            if ([string]::IsNullOrEmpty($valueName)) { continue }
            $cmd = [string]$key.GetValue($valueName)
            $enabled = Get-ApprovedEnabled $src.Approved $valueName
            $items.Add((New-StartupItem -Type 'Run' -Name $valueName -Command $cmd -Enabled $enabled -ProcMap $procMap `
                -Extra @{ ApprovedKey = $src.Approved; ValueName = $valueName; Location = $src.Key; Scope = $src.Scope }))
        }
    }

    } catch { Write-Log "SCAN FAILED (Run keys): $($_.Exception.Message)" }

    # 2) Startup folders
    try {
    $folders = @(
        @{ Path = [Environment]::GetFolderPath('Startup');       Approved = "$($Script:ApprovedHKCU)\StartupFolder"; Scope = 'This user' }
        @{ Path = [Environment]::GetFolderPath('CommonStartup'); Approved = "$($Script:ApprovedHKLM)\StartupFolder"; Scope = 'All users' }
    )
    $shell = $null
    try { $shell = New-Object -ComObject WScript.Shell } catch {}
    foreach ($f in $folders) {
        if (-not $f.Path -or -not (Test-Path -LiteralPath $f.Path)) { continue }
        foreach ($file in @(Get-ChildItem -LiteralPath $f.Path -File -Force -ErrorAction SilentlyContinue)) {
            if ($file.Name -ieq 'desktop.ini') { continue }
            $exe = $file.FullName; $cmd = $file.FullName
            if ($file.Extension -ieq '.lnk' -and $shell) {
                try {
                    $lnk = $shell.CreateShortcut($file.FullName)
                    if ($lnk.TargetPath) { $exe = $lnk.TargetPath; $cmd = ('"{0}" {1}' -f $lnk.TargetPath, $lnk.Arguments).Trim() }
                } catch {}
            }
            $enabled = Get-ApprovedEnabled $f.Approved $file.Name
            $items.Add((New-StartupItem -Type 'Folder' -Name $file.BaseName -Command $cmd -Exe $exe -Enabled $enabled -ProcMap $procMap `
                -Extra @{ ApprovedKey = $f.Approved; ValueName = $file.Name; Location = $file.FullName; Scope = $f.Scope }))
        }
    }

    } catch { Write-Log "SCAN FAILED (Startup folders): $($_.Exception.Message)" }

    # 3) Microsoft Store app startup tasks
    try {
    $appRoot = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData'
    if (Test-Path -LiteralPath $appRoot) {
        $appxByFamily = @{}
        foreach ($p in $Script:Sys.Appx) {
            if ($p.PackageFamilyName -and -not $appxByFamily.ContainsKey($p.PackageFamilyName)) { $appxByFamily[$p.PackageFamilyName] = $p }
        }
        foreach ($pkgKey in @(Get-ChildItem -LiteralPath $appRoot -ErrorAction SilentlyContinue)) {
            foreach ($taskKey in @(Get-ChildItem -LiteralPath $pkgKey.PSPath -ErrorAction SilentlyContinue)) {
                $state = $taskKey.GetValue('State', $null)
                if ($null -eq $state) { continue }
                $state = [int]$state
                if (@(1, 2) -notcontains $state) { continue }    # 1 = turned off by user, 2 = on
                $family = $pkgKey.PSChildName
                $friendly = (($family -split '_')[0] -split '\.')[-1]
                $pkg = $appxByFamily[$family]
                $procs = @(); $pub = ''; $exe = ''
                if ($pkg) {
                    if ($pkg.InstallLocation) {
                        $exe = [string]$pkg.InstallLocation
                        $loc = $exe.ToLower().TrimEnd('\') + '\'
                        foreach ($k in $procMap.Keys) { if ($k.StartsWith($loc)) { $procs += $procMap[$k] } }
                    }
                    if ($pkg.Publisher -match 'CN=([^,]+)') { $pub = $Matches[1].Trim('"') }
                }
                $items.Add((New-StartupItem -Type 'Store' -Name $friendly -Command $family -Exe $exe -Enabled ($state -eq 2) `
                    -ProcMap $procMap -Processes $procs -Publisher $pub `
                    -Extra @{ Location = $taskKey.PSPath; ValueName = $taskKey.PSChildName; Scope = 'Store app' }))
            }
        }
    }

    } catch { Write-Log "SCAN FAILED (Store apps): $($_.Exception.Message)" }

    # 4) Third-party scheduled tasks that run at logon/boot, or are updaters
    try {
    foreach ($t in @(Get-AllTasks)) {
        if ($t.TaskPath -like '\Microsoft\*') { continue }
        $trig = @($t.Triggers | Where-Object { $_ } | ForEach-Object { $_.CimClass.CimClassName })
        $atLogon = [bool]($trig -match 'Logon|Boot')
        $updater = $t.TaskName -match 'update'
        if (-not ($atLogon -or $updater)) { continue }
        $act = @($t.Actions | Where-Object { $_.Execute }) | Select-Object -First 1
        if ($act) { $cmd = ('"{0}" {1}' -f ([string]$act.Execute).Trim('"'), $act.Arguments).Trim() } else { $cmd = '' }
        $display = $t.TaskName -replace '-S-1-5-[\d-]+$', '' -replace '\{[0-9A-Fa-f-]{36}\}$', ''
        $scope = if ($atLogon) { 'Runs at logon/boot' } else { 'Updater task' }
        $items.Add((New-StartupItem -Type 'Task' -Name $display -Command $cmd -Enabled ($t.State -ne 'Disabled') -ProcMap $procMap `
            -Extra @{ TaskPath = $t.TaskPath; TaskName = $t.TaskName; Location = "$($t.TaskPath)$($t.TaskName)"; Scope = $scope }))
    }

    } catch { Write-Log "SCAN FAILED (Scheduled tasks): $($_.Exception.Message)" }

    # 5) Third-party services that start automatically
    try {
    foreach ($svc in @(Get-CimSafe 'Win32_Service' "StartMode='Auto'")) {
        $exe = Get-ExeFromCommand $svc.PathName
        if (-not $exe -or $exe -like "$env:windir\*" -or $exe -like '*\Windows Defender*') { continue }
        $info = Get-FileInfo $exe
        if ($info.Company -match 'Microsoft' -and $svc.Name -ne 'edgeupdate') { continue }
        $prev = if ($svc.DelayedAutoStart) { 'DelayedAuto' } else { 'Auto' }
        $items.Add((New-StartupItem -Type 'Service' -Name $svc.DisplayName -Command $svc.PathName -Exe $exe -Enabled $true -ProcMap $procMap `
            -Extra @{ ServiceName = $svc.Name; PrevStart = $prev; Location = $svc.Name; Scope = 'Windows service (will be set to Manual)' }))
    }
    } catch { Write-Log "SCAN FAILED (Services): $($_.Exception.Message)" }

    return $items
}

# ---------------- backup file (for Undo) ----------------
function Get-Backup {
    if (-not (Test-Path -LiteralPath $Script:BackupFile)) { return @() }
    try {
        $data = Get-Content -LiteralPath $Script:BackupFile -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        return @($data)
    } catch { return @() }
}

function Save-Backup {
    param($Entries)
    $arr = @($Entries)
    if ($arr.Count -eq 0) { Remove-Item -LiteralPath $Script:BackupFile -Force -ErrorAction SilentlyContinue; return }
    ConvertTo-Json -InputObject $arr -Depth 4 | Set-Content -LiteralPath $Script:BackupFile -Encoding UTF8
}

function Add-Backup {
    param($Item)
    $list = @(Get-Backup | Where-Object { $_.Key -ne $Item.Key })
    $list += [pscustomobject]@{
        Key = $Item.Key; Type = $Item.Type; Name = $Item.Name; ApprovedKey = $Item.ApprovedKey; ValueName = $Item.ValueName
        Location = $Item.Location; TaskPath = $Item.TaskPath; TaskName = $Item.TaskName; ServiceName = $Item.ServiceName
        PrevStart = $Item.PrevStart; Date = (Get-Date).ToString('yyyy-MM-dd HH:mm')
    }
    Save-Backup $list
}

function Remove-Backup {
    param([string]$Key)
    Save-Backup @(Get-Backup | Where-Object { $_.Key -ne $Key })
}

# ---------------- turn items off / on ----------------
function Get-StartupMethod {
    param($Item, [bool]$On)
    switch ($Item.Type) {
        'Service' { if ($On) { return 'startup type back to Automatic' } else { return 'startup type Automatic -> Manual' } }
        'Task'    { if ($On) { return 'scheduled task enabled' } else { return 'scheduled task disabled' } }
        'Store'   { return 'Store app startup setting' }
        default   { if ($On) { return 'marked Enabled, like Task Manager' } else { return 'marked Disabled, like Task Manager - nothing deleted' } }
    }
}

function Disable-StartupItem {
    param($Item)
    if ($Script:Preview) {
        Add-PreviewLine 'would turn off' ("{0} ({1}: {2})" -f $Item.Name, $Item.TypeLabel, (Get-StartupMethod $Item $false))
        return $false
    }
    try {
        switch ($Item.Type) {
            'Run'     { Set-ApprovedState $Item.ApprovedKey $Item.ValueName $false }
            'Folder'  { Set-ApprovedState $Item.ApprovedKey $Item.ValueName $false }
            'Store'   { Set-ItemProperty -LiteralPath $Item.Location -Name 'State' -Value 1 -Type DWord -ErrorAction Stop }
            'Task'    { Disable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
            'Service' { Set-Service -Name $Item.ServiceName -StartupType Manual -ErrorAction Stop }
        }
        Add-Backup $Item
        Write-Log "STARTUP OFF [$($Item.Type)] $($Item.Name) | $($Item.Command)"
        $Script:StartupChanges++
        return $true
    } catch {
        Warn "Could not turn off $($Item.Name): $($_.Exception.Message)"
        return $false
    }
}

function Enable-StartupItem {
    param($Item)
    if ($Script:Preview) {
        Add-PreviewLine 'would turn on' ("{0} ({1}: {2})" -f $Item.Name, $Item.Type, (Get-StartupMethod $Item $true))
        return $false
    }
    try {
        switch ($Item.Type) {
            'Run'     { Set-ApprovedState $Item.ApprovedKey $Item.ValueName $true }
            'Folder'  { Set-ApprovedState $Item.ApprovedKey $Item.ValueName $true }
            'Store'   { Set-ItemProperty -LiteralPath $Item.Location -Name 'State' -Value 2 -Type DWord -ErrorAction Stop }
            'Task'    { Enable-ScheduledTask -TaskPath $Item.TaskPath -TaskName $Item.TaskName -ErrorAction Stop | Out-Null }
            'Service' {
                if ($Item.PrevStart -eq 'DelayedAuto') { sc.exe config $Item.ServiceName start= delayed-auto | Out-Null }
                else { Set-Service -Name $Item.ServiceName -StartupType Automatic -ErrorAction Stop }
            }
        }
        Remove-Backup $Item.Key
        Write-Log "STARTUP ON [$($Item.Type)] $($Item.Name)"
        $Script:StartupChanges++
        return $true
    } catch {
        Warn "Could not turn on $($Item.Name): $($_.Exception.Message)"
        return $false
    }
}

function Stop-ItemProcesses {
    param($Item)
    if ($Script:Preview) { Add-PreviewLine 'would close' $Item.Name; return }
    if ($Item.Type -eq 'Service') {
        Stop-Service -Name $Item.ServiceName -Force -ErrorAction SilentlyContinue
        return
    }
    foreach ($p in @($Item.Processes)) {
        if (-not $p -or $Script:ProtectedProcs -contains $p.ProcessName) { continue }
        try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch {}
    }
}

# ---------------- display ----------------
function Get-ConsoleWidth {
    try { $w = $Host.UI.RawUI.WindowSize.Width; if ($w -gt 20) { return $w } } catch {}
    return 120
}

function Show-StartupList {
    param($Items)
    # Fit the table to the window: drop columns on narrow windows
    $w = Get-ConsoleWidth
    $showType = $w -ge 85
    $showPub  = $w -ge 110
    $fixed = 2 + 3 + 2 + 9 + 17
    if ($showType) { $fixed += 11 }
    if ($showPub)  { $fixed += 20 }
    $nameW = [Math]::Max(14, [Math]::Min(32, $w - $fixed - 2))
    $pubW  = [Math]::Max(10, $w - $fixed - $nameW - 2 + 20)

    Write-Host ""
    $header = ("  {0,3}  {1,-8} {2,-16} " -f '#', 'NOW', 'ADVICE') + ("{0,-$nameW} " -f 'NAME')
    if ($showType) { $header += "{0,-10} " -f 'TYPE' }
    if ($showPub)  { $header += 'PUBLISHER' }
    Write-Host $header -ForegroundColor DarkGray
    $i = 0
    foreach ($it in $Items) {
        $i++
        $now = if ($it.Running) { "{0}MB" -f $it.MemMB } else { '-' }
        Write-Host ("  {0,3}  " -f $i) -NoNewline
        Write-Host ("{0,-8} " -f $now) -ForegroundColor Cyan -NoNewline
        Write-Host ("{0,-16} " -f (Get-RecLabel $it.Rec)) -ForegroundColor (Get-RecColor $it.Rec) -NoNewline
        $line = "{0,-$nameW} " -f (Get-Short $it.Name $nameW)
        if ($showType) { $line += "{0,-10} " -f $it.TypeLabel }
        if ($showPub) {
            Write-Host $line -NoNewline
            Write-Host (Get-Short $it.Publisher $pubW) -ForegroundColor DarkGray
        } else {
            Write-Host $line
        }
    }
    Write-Host ""
    Write-Host "  NOW = RAM it's using right now if it's running." -ForegroundColor DarkGray
}

function Show-StartupItemDetail {
    param($It, [int]$N, [int]$Total)
    Write-Host ""
    Write-Host ("  [{0}/{1}] " -f $N, $Total) -ForegroundColor DarkGray -NoNewline
    Write-Host $It.Name -ForegroundColor White -NoNewline
    Write-Host ("   ({0} - {1})" -f $It.TypeLabel, $It.Scope) -ForegroundColor DarkGray
    if ($It.Running)   { Write-Host ("         Running now, using {0} MB of RAM" -f $It.MemMB) -ForegroundColor Cyan }
    if ($It.Publisher) { Write-Host "         Publisher : $($It.Publisher)" -ForegroundColor Gray }
    if ($It.Command)   { Write-Host "         Command   : $(Get-Short $It.Command 95)" -ForegroundColor DarkGray }
    Write-Host "         Advice    : " -ForegroundColor Gray -NoNewline
    Write-Host (Get-RecLabel $It.Rec) -ForegroundColor (Get-RecColor $It.Rec) -NoNewline
    Write-Host " - $($It.Note)" -ForegroundColor Gray
}

function Invoke-BatchDisable {
    param($Items)
    if (-not $Items -or @($Items).Count -eq 0) { Warn "Nothing selected."; return }
    Write-Host ""
    foreach ($it in $Items) {
        Write-Host "     - $($it.Name)" -NoNewline
        Write-Host "  ($(Get-RecLabel $it.Rec))" -ForegroundColor (Get-RecColor $it.Rec)
    }
    $keep = @($Items | Where-Object { $_.Rec -eq 'Keep' })
    $note = if ($keep.Count) { "$($keep.Count) of these are marked KEEP - turning them off may break drivers/security." } else { '' }
    if (-not (Ask "Turn off auto-start for these $(@($Items).Count) item(s)?" '' $note)) { return }

    $ok = @()
    foreach ($it in $Items) {
        if (Disable-StartupItem $it) { Done "$($it.Name) won't start automatically anymore."; $ok += $it }
    }
    $running = @($ok | Where-Object { $_.Running })
    if ($running.Count -gt 0) {
        $mb = ($running | Measure-Object -Property MemMB -Sum).Sum
        if (Ask "$($running.Count) of them are running right now (~$mb MB of RAM). Close them now too?" '' 'Save your work in those apps first.') {
            foreach ($it in $running) { Stop-ItemProcesses $it }
            Done "Closed. That RAM is free now."
        }
    }
}

function Invoke-StartupOneByOne {
    param($Items)
    $n = 0
    $total = @($Items).Count
    foreach ($it in $Items) {
        $n++
        Show-StartupItemDetail $it $n $total
        $ans = Read-Choice "Turn off auto-start for this? [Y = yes, N = no, Q = stop asking]:" @('Y', 'N', 'Q')
        if ($ans -eq 'Q') { break }
        if ($ans -eq 'N') { Skip $it.Name; continue }
        if (Disable-StartupItem $it) {
            Done "$($it.Name) won't start automatically anymore."
            if ($it.Running -and (Ask "It's running right now ($($it.MemMB) MB). Close it now too?")) {
                Stop-ItemProcesses $it
                Done "Closed $($it.Name)."
            }
        }
    }
}

function Show-HeavyApps {
    Section "What's using your RAM right now"
    $s = $Script:Sys
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    if ($os -and $os.TotalVisibleMemorySize) {
        $usedGB = [math]::Round(([double]$os.TotalVisibleMemorySize - [double]$os.FreePhysicalMemory) / 1MB, 1)
        Write-Host "   RAM in use: $usedGB GB of $($s.RamGB) GB" -ForegroundColor White
    }

    $groups = @(Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $Script:ProtectedProcs -notcontains $_.ProcessName -and $_.Id -ne $PID } |
        Group-Object -Property ProcessName | ForEach-Object {
            $g = $_
            $path = $null
            foreach ($p in $g.Group) { try { if ($p.Path) { $path = $p.Path; break } } catch {} }
            $hasWindow = [bool]($g.Group | Where-Object { $_.MainWindowHandle -ne 0 })
            [pscustomobject]@{
                Name = $g.Name; Count = $g.Count; Path = $path; HasWindow = $hasWindow
                MemMB = [math]::Round((($g.Group | Measure-Object -Property WorkingSet64 -Sum).Sum) / 1MB)
            }
        } | Where-Object { $_.Path -and $_.Path -notlike "$env:windir\*" -and $_.MemMB -ge 50 } |
        Sort-Object -Property MemMB -Descending | Select-Object -First 15)

    if ($groups.Count -eq 0) { Info "Nothing heavy running besides Windows itself."; return }
    Write-Host ""
    $showPub = (Get-ConsoleWidth) -ge 100
    Write-Host ("  {0,3}  {1,-8} {2,-12} {3,-30} {4}" -f '#', 'RAM', 'KIND', 'APP', $(if ($showPub) { 'PUBLISHER' } else { '' })) -ForegroundColor DarkGray
    $i = 0
    foreach ($g in $groups) {
        $i++
        $kind = if ($g.HasWindow) { 'open window' } else { 'background' }
        $pub = if ($showPub) { (Get-FileInfo $g.Path).Company } else { '' }
        $name = if ($g.Count -gt 1) { "$($g.Name) (x$($g.Count))" } else { $g.Name }
        Write-Host ("  {0,3}  " -f $i) -NoNewline
        Write-Host ("{0,-8} " -f ("{0}MB" -f $g.MemMB)) -ForegroundColor Cyan -NoNewline
        Write-Host ("{0,-12} " -f $kind) -ForegroundColor $(if ($g.HasWindow) { 'Gray' } else { 'Yellow' }) -NoNewline
        if ($showPub) {
            Write-Host ("{0,-30} " -f (Get-Short $name 30)) -NoNewline
            Write-Host (Get-Short $pub 28) -ForegroundColor DarkGray
        } else {
            Write-Host (Get-Short $name 30)
        }
    }
    Write-Host ""
    # No one to answer in NonInteractive mode: just show the list
    if ($Script:NonInteractive) { return }
    $txt = Read-Host "  Type numbers to close now (e.g. 1,3), or just press Enter to skip"
    $sel = @(Parse-Selection $txt $groups.Count)
    if ($sel.Count -eq 0) { return }
    $chosen = @($sel | ForEach-Object { $groups[$_ - 1] })
    if (-not (Ask "Close $(($chosen | ForEach-Object { $_.Name }) -join ', ')?" 'CAUTION' 'Unsaved work in those apps will be lost.')) { return }
    foreach ($g in $chosen) {
        if ($Script:Preview) { Add-PreviewLine 'would close' "$($g.Name) (~$($g.MemMB) MB)"; continue }
        Stop-Process -Name $g.Name -Force -ErrorAction SilentlyContinue
        Done "Closed $($g.Name) (freed ~$($g.MemMB) MB)"
    }
}

function Invoke-StartupScanner {
    while ($true) {
        Section "Startup & Background Apps Scanner"
        Write-Host "  Scanning startup apps, Store apps, scheduled tasks and services..." -ForegroundColor Gray
        $Script:LastScan = @(Get-StartupItems)
        $order = @{ 'Disable' = 0; 'Choice' = 1; 'Keep' = 2 }
        $enabled  = @($Script:LastScan | Where-Object { $_.Enabled } |
                      Sort-Object -Property @{ Expression = { $order[$_.Rec] } }, @{ Expression = { -not $_.Running } }, Name)
        $disabled = @($Script:LastScan | Where-Object { -not $_.Enabled } | Sort-Object Name)
        $safe     = @($enabled | Where-Object { $_.Rec -eq 'Disable' })
        $runMB    = ($enabled | Where-Object { $_.Running } | Measure-Object -Property MemMB -Sum).Sum
        if (-not $runMB) { $runMB = 0 }

        if ($enabled.Count -eq 0) {
            Done "Nothing extra starts with Windows. Nice and clean!"
        } else {
            Show-StartupList $enabled
            Write-Host ("  {0} item(s) start automatically, using ~{1} MB right now. {2} are safe to turn off." -f $enabled.Count, $runMB, $safe.Count) -ForegroundColor White
        }
        if ($disabled.Count) { Write-Host "  $($disabled.Count) item(s) are already turned off." -ForegroundColor DarkGray }

        Write-Host ""
        Write-Host "   [1] Go through them one by one (Y/N for each)"
        Write-Host "   [2] Type the numbers to turn off (e.g. 1,3,5-7)"
        Write-Host "   [3] Turn off everything marked SAFE TO DISABLE ($($safe.Count))"
        Write-Host "   [4] See what's using RAM right now / close apps"
        Write-Host "   [5] Turn something back on ($($disabled.Count) turned off)"
        Write-Host "   [0] Back"
        $c = Read-Choice "Choose [0-5]:" @('0', '1', '2', '3', '4', '5')

        if ($c -eq '0') { return }
        if ($c -eq '1') {
            if ($enabled.Count) { Invoke-StartupOneByOne $enabled } else { Info "Nothing to go through." }
        }
        if ($c -eq '2') {
            $txt = Read-Host "  Numbers to turn off (e.g. 1,3,5-7)"
            $sel = @(Parse-Selection $txt $enabled.Count)
            Invoke-BatchDisable @($sel | ForEach-Object { $enabled[$_ - 1] })
        }
        if ($c -eq '3') { Invoke-BatchDisable $safe }
        if ($c -eq '4') { Show-HeavyApps }
        if ($c -eq '5') {
            if ($disabled.Count -eq 0) { Info "Nothing is turned off." }
            else {
                Write-Host ""
                $i = 0
                foreach ($d in $disabled) { $i++; Write-Host ("  {0,3}. {1}  ({2})" -f $i, $d.Name, $d.TypeLabel) }
                $txt = Read-Host "  Numbers to turn back on (e.g. 2,4), or Enter to cancel"
                foreach ($n in @(Parse-Selection $txt $disabled.Count)) {
                    $d = $disabled[$n - 1]
                    if (Enable-StartupItem $d) { Done "$($d.Name) will start with Windows again." }
                }
            }
        }
        Read-Host "`n  Press Enter to refresh the list" | Out-Null
    }
}

# ============================================================
# JUNK CLEANUP
# ============================================================
function Invoke-Cleanup {
    Section "Junk File Cleanup"
    Show-SpaceReport -NoHeader -Seconds 12
    Write-Host "  Measuring junk files..." -ForegroundColor Gray
    $targets = @(
        [pscustomobject]@{ Name = 'Your temp files'; Paths = @($env:TEMP) }
        [pscustomobject]@{ Name = 'Windows temp files'; Paths = @("$env:windir\Temp") }
        [pscustomobject]@{ Name = 'Windows Update download cache'; Paths = @("$env:windir\SoftwareDistribution\Download"); Services = @('wuauserv', 'bits') }
        [pscustomobject]@{ Name = 'Crash dumps & error reports'; Paths = @("$env:LOCALAPPDATA\CrashDumps", "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:ProgramData\Microsoft\Windows\WER\ReportQueue") }
        [pscustomobject]@{ Name = 'GPU shader caches'; Note = 'Games may stutter a little the first time while the cache rebuilds.'
                           Paths = @("$env:LOCALAPPDATA\D3DSCache", "$env:LOCALAPPDATA\NVIDIA\DXCache", "$env:LOCALAPPDATA\NVIDIA\GLCache",
                                     "$env:LOCALAPPDATA\AMD\DxCache", "$env:LOCALAPPDATA\AMD\DxcCache", "$env:LOCALAPPDATA\AMD\GLCache") }
    )
    if ($Script:Preview) {
        $Script:PreviewLog.Add("")
        $Script:PreviewLog.Add("== Junk file cleanup ==")
        foreach ($t in $targets) {
            $size = Get-FolderSize $t.Paths
            if ($size -ge 1MB) { Add-PreviewLine 'would offer to delete' "$($t.Name) - $(Format-Size $size) ($($t.Paths -join '; '))" }
        }
        Add-PreviewLine 'would offer' 'empty the Recycle Bin, clear the Delivery Optimization cache, flush DNS'
        Add-PreviewLine 'would offer' 'DISM component cleanup and SFC system file repair'
        Save-PreviewReport
        return
    }
    $freed = 0
    foreach ($t in $targets) {
        $size = Get-FolderSize $t.Paths
        if ($size -lt 1MB) { continue }
        if (Ask "Delete $($t.Name)? ($(Format-Size $size))" 'REC' $t.Note) {
            foreach ($svc in @($t.Services)) { if ($svc) { Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue } }
            Clear-Folder $t.Paths
            foreach ($svc in @($t.Services)) { if ($svc) { Start-Service -Name $svc -ErrorAction SilentlyContinue } }
            $after = Get-FolderSize $t.Paths
            $gain = [math]::Max(0, $size - $after)
            $freed += $gain
            Done "$($t.Name): freed $(Format-Size $gain) (files in use were skipped)"
        } else { Skip $t.Name }
    }

    # Recycle Bin
    $binSize = 0
    try {
        $bin = (New-Object -ComObject Shell.Application).NameSpace(10)
        foreach ($item in $bin.Items()) { $binSize += [double]$item.Size }
    } catch {}
    if ($binSize -ge 1MB -and (Ask "Empty the Recycle Bin? ($(Format-Size $binSize))")) {
        if ($Script:Has.RecycleBin) { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }
        else { foreach ($item in @($bin.Items())) { try { Remove-Item -LiteralPath $item.Path -Recurse -Force -ErrorAction SilentlyContinue } catch {} } }
        $freed += $binSize
        Done "Recycle Bin emptied."
    }

    if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
        if (Ask "Clear the Delivery Optimization cache? (old update files shared with other PCs)" 'REC') {
            Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue | Out-Null
            Done "Delivery Optimization cache cleared."
        }
    }

    if (Ask "Flush the DNS cache? (can fix websites not loading)" 'REC') {
        ipconfig /flushdns | Out-Null
        Done "DNS cache flushed."
    }

    if (Ask "Clean up old Windows Update files? (DISM component cleanup, 5-15 minutes)" 'CHOICE' "Frees space used by superseded updates. You can't uninstall those old updates after.") {
        Pink "     Running DISM, please wait..."
        Start-Process -FilePath 'dism.exe' -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup' -NoNewWindow -Wait
        Done "Component cleanup finished."
    }

    if (Ask "Scan and repair Windows system files? (SFC + DISM, 15-30 minutes)" 'CHOICE' "Only needed if Windows is crashing or acting weird.") {
        Pink "     Running DISM RestoreHealth, please wait..."
        Start-Process -FilePath 'dism.exe' -ArgumentList '/Online', '/Cleanup-Image', '/RestoreHealth' -NoNewWindow -Wait
        Pink "     Running SFC, please wait..."
        Start-Process -FilePath 'sfc.exe' -ArgumentList '/scannow' -NoNewWindow -Wait
        Done "System file check finished."
    }

    Write-Host ""
    Done "Cleanup finished - freed about $(Format-Size $freed)."
    $Script:Applied.Add("Junk cleanup ($(Format-Size $freed) freed)")
}

# ============================================================
# UNDO MENU
# ============================================================
function Invoke-UndoTweaks {
    param($Records)
    $list = @($Records)
    [array]::Reverse($list)    # newest first
    $fails = 0
    foreach ($r in $list) {
        if ($Script:Preview) { Write-Host "     $($r.Title)" -ForegroundColor White }
        else { Pink "     Undoing: $($r.Title)..." }
        $f = Undo-TweakRecord $r
        $fails += $f
        if (-not $Script:Preview -and $f -eq 0) { Done "$($r.Title) undone." }
    }
    if ($Script:NeedsExplorerRestart) { Restart-Explorer }
    if (-not $Script:Preview) {
        if ($fails) { Warn "$fails change(s) couldn't be undone - see the log. System Restore can still roll everything back." }
        else { Info "Restart your PC so every setting goes back fully." }
    }
}

function Invoke-UndoMenu {
    while ($true) {
        Section "Undo / Restore"
        $journal = @(Get-TweakJournal)
        $backup  = @(Get-Backup)
        $ifeo = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\TextInputHost.exe'
        $layersCU = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
        $layersLM = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
        # Older versions changed these without saving the old value - offer a manual fix
        $touchBlocked = [bool](Get-RegValue $ifeo 'Debugger') -and -not ($journal | Where-Object { $_.Title -like 'Block touch keyboard*' })
        $termAdmin = $false
        foreach ($exe in (Get-TerminalExes)) {
            if ((Get-RegValue $layersCU $exe) -or (Get-RegValue $layersLM $exe)) { $termAdmin = $true }
        }
        if ($journal | Where-Object { $_.Title -eq 'Terminals always as admin' }) { $termAdmin = $false }
        # v2.0 location tweak also set DisableSensors=1 (turns off auto-rotate, auto-brightness...) with no journal.
        # v2.1+ records hold it, so only offer the manual fix when no record covers it.
        $sensorKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'
        $sensorRecs = @($journal | Where-Object { @($_.Changes | Where-Object { $_ -and $_.Kind -eq 'Reg' -and [string]$_.Name -eq 'DisableSensors' }).Count })
        $sensorsOff = ((Get-RegValue $sensorKey 'DisableSensors') -eq 1) -and ($sensorRecs.Count -eq 0)

        if ($journal.Count) {
            Write-Host "   Tweaks applied by Lerxna Optimizer:" -ForegroundColor White
            $i = 0
            foreach ($r in $journal) {
                $i++
                $changes = @($r.Changes | Where-Object { $_ })
                $partial = if (@($changes | Where-Object { $_.Kind -eq 'Note' }).Count) { '  (part of it is permanent)' } else { '' }
                Write-Host ("   {0,3}. {1}  - {2} change(s), {3}" -f $i, $r.Title, $changes.Count, $r.Date) -NoNewline
                Write-Host $partial -ForegroundColor DarkYellow
            }
        } else {
            Info "No tweaks to undo (tweaks applied with v2.0 or older can only be rolled back with System Restore)."
        }
        Write-Host ""
        if ($backup.Count) {
            Write-Host "   Startup items turned off by Lerxna Optimizer:" -ForegroundColor White
            $i = 0
            foreach ($b in $backup) { $i++; Write-Host ("   {0,3}. {1}  ({2}, {3})" -f $i, $b.Name, $b.Type, $b.Date) }
        } else {
            Info "No startup items have been turned off by Lerxna Optimizer."
        }

        $valid = @('0', 'R')
        Write-Host ""
        if ($journal.Count) {
            Write-Host "   [T] Undo ALL tweaks"
            Write-Host "   [P] Pick which tweaks to undo"
            Write-Host "   [V] Show exactly what undoing would change (changes nothing)"
            $valid += 'T', 'P', 'V'
        }
        if ($backup.Count) {
            Write-Host "   [S] Turn ALL startup items back on"
            Write-Host "   [O] Pick which startup items to turn back on"
            $valid += 'S', 'O'
        }
        if ($touchBlocked) {
            Write-Host "   [K] Fix touch keyboard / emoji panel / clipboard history (remove TextInputHost block)"
            $valid += 'K'
        }
        if ($termAdmin) {
            Write-Host "   [A] Stop PowerShell / CMD / Terminal always running as admin"
            $valid += 'A'
        }
        if ($sensorsOff) {
            Write-Host "   [L] Turn sensors back on (auto-rotate, auto-brightness) - an older Lerxna version or another tool may have turned them off"
            $valid += 'L'
        }
        Write-Host "   [R] Open System Restore (roll everything back to a restore point)"
        Write-Host "   [0] Back"
        $c = Read-Choice "Choose:" $valid

        switch ($c) {
            '0' { return }
            'T' {
                if (Ask "Undo all $($journal.Count) tweak(s)?") { Invoke-UndoTweaks $journal }
            }
            'P' {
                $txt = Read-Host "  Tweak numbers to undo (e.g. 1,3)"
                $sel = @(Parse-Selection $txt $journal.Count)
                if ($sel.Count) { Invoke-UndoTweaks @($sel | Sort-Object | ForEach-Object { $journal[$_ - 1] }) }
            }
            'V' {
                $wasPreview = $Script:Preview
                $Script:Preview = $true
                try {
                    Write-Host ""
                    Write-Host "   Undoing everything would:" -ForegroundColor White
                    Invoke-UndoTweaks $journal
                    $Script:PreviewLog.Clear()
                } finally { $Script:Preview = $wasPreview }
            }
            'S' { foreach ($b in $backup) { if (Enable-StartupItem $b) { Done "$($b.Name) turned back on." } } }
            'O' {
                $txt = Read-Host "  Startup item numbers to turn back on (e.g. 1,3)"
                foreach ($n in @(Parse-Selection $txt $backup.Count)) {
                    $b = $backup[$n - 1]
                    if (Enable-StartupItem $b) { Done "$($b.Name) turned back on." }
                }
            }
            'K' {
                Remove-Reg $ifeo 'Debugger'
                if (-not $Script:Preview) { Done "Touch keyboard, emoji panel and clipboard history will work again (sign out or restart)." }
            }
            'A' {
                foreach ($exe in (Get-TerminalExes)) {
                    Remove-Reg $layersCU $exe
                    Remove-Reg $layersLM $exe
                }
                if (-not $Script:Preview) { Done "Terminals will open normally again." }
            }
            'L' {
                Remove-Reg $sensorKey 'DisableSensors'
                if (-not $Script:Preview) { Done "Sensors (auto-rotate, auto-brightness) turned back on - restart to apply." }
            }
            'R' {
                if ($Script:Preview) { Add-PreviewLine 'would open' 'System Restore' }
                else { Start-Process 'rstrui.exe' -ErrorAction SilentlyContinue; Info "System Restore opened in a new window." }
            }
        }
    }
}

# ============================================================
# SUMMARY / EXIT
# ============================================================
function Complete-Run {
    if ($Script:NeedsExplorerRestart) { Restart-Explorer }
    Section "Summary"
    if ($Script:Preview) {
        Write-Host ("   PREVIEW MODE - nothing was changed. Previewed {0} option(s)." -f $Script:Previewed.Count) -ForegroundColor Cyan
        Save-PreviewReport
        Info "Turn preview off in the main menu (option 8) when you're ready to apply changes."
        $Script:SummaryShownAt = $Script:Applied.Count + $Script:StartupChanges
        return
    }
    Write-Host ("   Applied              : {0}" -f $Script:Applied.Count) -ForegroundColor Green
    foreach ($a in $Script:Applied) { Write-Host "     + $a" -ForegroundColor Green }
    Write-Host ("   Skipped              : {0}" -f $Script:Skipped.Count) -ForegroundColor DarkGray
    if ($Script:Failed.Count) {
        Write-Host ("   Failed               : {0}" -f $Script:Failed.Count) -ForegroundColor Yellow
        foreach ($f in $Script:Failed) { Write-Host "     ! $f" -ForegroundColor Yellow }
    }
    Write-Host ("   Startup changes      : {0}" -f $Script:StartupChanges) -ForegroundColor Cyan
    Write-Host ""
    Info "Log file    : $Script:LogFile"
    Info "Changed your mind? Run Lerxna Optimizer again > Undo / restore - every tweak can be undone on its own."
    $Script:SummaryShownAt = $Script:Applied.Count + $Script:StartupChanges

    # Before / after: save this run's numbers and show what improved since the first scan
    try { $perfSnap = Get-PerfSnapshot -Rescan; Save-PerfSnapshot $perfSnap; Show-PerfComparison $perfSnap }
    catch { Write-Log "PERF comparison failed: $($_.Exception.Message)" }

    if ($Script:Applied.Count -gt 0 -or $Script:NeedsReboot) {
        Write-Host ""
        Pink "  Restart your PC for all changes to take effect."
        if (Ask "Restart now?" '' 'Save your work in other apps first.') {
            Restart-Computer -Force
        }
    }
}

# ============================================================
# MEMORY INTEGRITY (Core isolation / HVCI) - detection for the gaming tweak
# ============================================================
# Running: Windows reports HVCI (security service 2) as running right now.
# Managed: a Group Policy / MDM setting or a UEFI lock controls it, so
#          changing the registry toggle would be ignored.
function Get-MemoryIntegrityState {
    $running = $false
    $managed = $false
    try {
        $dg = Get-CimSafe 'Win32_DeviceGuard' -Namespace 'root/Microsoft/Windows/DeviceGuard' | Select-Object -First 1
        if ($dg) { $running = [bool](@($dg.SecurityServicesRunning) -contains 2) }
    } catch { $running = $false }
    try {
        $policy = Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceGuard' 'HypervisorEnforcedCodeIntegrity'
        $locked = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Locked'
        $managed = [bool](($null -ne $policy) -or ($locked -eq 1))
    } catch { $managed = $false }
    return @{ Running = [bool]$running; Managed = [bool]$managed }
}

function Test-MemoryIntegrityTweak {
    param([switch]$RoundTrip)
    $fails = 0

    $state = $null
    $threw = $false
    try { $state = Get-MemoryIntegrityState } catch { $threw = $true }
    $ok = (-not $threw)
    Write-TestResult $ok 'Memory Integrity: detection does not throw'
    if (-not $ok) { $fails++ }

    $ok = ($state -is [hashtable]) -and ($state.Running -is [bool]) -and ($state.Managed -is [bool])
    Write-TestResult $ok 'Memory Integrity: detection returns bool Running and Managed'
    if (-not $ok) { $fails++ }
    if ($ok) { Write-Host ("         Memory Integrity running: {0}, managed by policy/lock: {1}" -f $state.Running, $state.Managed) }

    $tweak = $null
    $threw = $false
    try {
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        Initialize-Tweaks | Out-Null
        $tweak = @($Script:Tweaks | Where-Object { $_.Title -eq 'Turn off Memory Integrity' }) | Select-Object -First 1
    } catch { $threw = $true }
    $ok = (-not $threw) -and ($null -ne $tweak)
    Write-TestResult $ok 'Memory Integrity: tweak is in the tweak list'
    if (-not $ok) { $fails++ }

    $ok = ($null -ne $tweak) -and ($tweak.Cat -eq 'Gaming') -and ($tweak.Caution -eq $true) -and ($tweak.Reboot -eq $true) -and (-not $tweak.Rec) -and ($tweak.Action -is [scriptblock])
    Write-TestResult $ok 'Memory Integrity: tweak is Gaming, Caution, needs restart, not recommended'
    if (-not $ok) { $fails++ }

    if ($null -ne $tweak -and $ok -and $state -is [hashtable]) {
        $expected = [bool]($state.Running -and -not $state.Managed)
        $ok = ([bool]$tweak.Show -eq $expected)
        Write-TestResult $ok 'Memory Integrity: tweak only shown when it is running and not managed'
        if (-not $ok) { $fails++ }
    }

    # -RoundTrip: nothing extra. The CI VM usually has no HVCI, so the tweak is
    # hidden; when it is shown, Invoke-SelfTest's round trip already covers it.
    return [int]$fails
}

# ============================================================
# SMALL FIXES - tests for the restore-point frequency reset,
# the protected data folder in cleanup and the per-session
# Explorer restart (the fixes themselves are edited in place)
# ============================================================
function Test-SmallFixes {
    $fail = 0
    $check = {
        param([bool]$Ok, [string]$Text)
        Write-TestResult $Ok $Text
        if ($Ok) { return 0 } else { return 1 }
    }

    # --- cleanup never deletes our data folder or a folder that contains it ---
    try {
        $d = [string]$Script:DataDir
        $fail += & $check ([bool]$d) "Small fixes: data folder is set ($d)"
        $fail += & $check (-not [string]::Equals($d.TrimEnd('\'), ([string]$env:TEMP).TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) `
            'Small fixes: data folder is not the TEMP folder itself'
        $fail += & $check ((Test-IsProtectedPath $d) -eq $true) 'Small fixes: data folder is protected from cleanup'
        $fail += & $check ((Test-IsProtectedPath ($d.ToUpperInvariant() + '\')) -eq $true) 'Small fixes: protection ignores case and trailing backslash'
        $parent = Split-Path -Parent $d
        if ($parent) {
            $fail += & $check ((Test-IsProtectedPath $parent) -eq $true) "Small fixes: parent folder $parent is protected"
        }
        $other = Join-Path $env:TEMP ('LerxnaUnrelated_' + [guid]::NewGuid().ToString('N'))
        $fail += & $check ((Test-IsProtectedPath $other) -eq $false) 'Small fixes: unrelated folder is not protected'
        $fail += & $check ((Test-IsProtectedPath ($d.TrimEnd('\') + 'X')) -eq $false) 'Small fixes: folder with a similar name is not protected'
        $fail += & $check ((Test-IsProtectedPath (Join-Path $d 'sub')) -eq $false) 'Small fixes: subfolder of the data folder is not treated as a parent'
        $fail += & $check ((Test-IsProtectedPath '') -eq $false) 'Small fixes: empty path is not protected'
    } catch {
        $fail += & $check $false "Small fixes: protected-path checks crashed: $($_.Exception.Message)"
    }

    # --- our own data files are protected even if the data folder is TEMP itself ---
    try {
        $fail += & $check ((Test-IsProtectedPath ([string]$Script:JournalFile)) -eq $true) 'Small fixes: undo journal file is protected from cleanup'
        $fail += & $check ((Test-IsProtectedPath ([string]$Script:BackupFile)) -eq $true) 'Small fixes: startup backup file is protected from cleanup'
        $fail += & $check ((Test-IsProtectedPath "$($Script:JournalFile).before-selftest") -eq $true) 'Small fixes: self-test copy of the journal is protected from cleanup'
        # Clear-Folder passes the list it read once; that must protect the same files
        $pre = @(Get-ProtectedDataFiles)
        $fail += & $check (((Test-IsProtectedPath ([string]$Script:JournalFile) -Files $pre) -eq $true) -and ((Test-IsProtectedPath (Join-Path $env:TEMP 'x.tmp') -Files $pre) -eq $false)) 'Small fixes: the list Clear-Folder reads once protects the journal and nothing else'
        $fail += & $check ((Test-IsProtectedPath (Join-Path $env:TEMP 'x.tmp')) -eq $false) 'Small fixes: an ordinary temp file is not protected'
        $st = (Get-Command Invoke-SelfTest -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check (($st -match 'finally') -and ($st -match 'before-selftest')) 'Small fixes: self-test puts the real journal back in finally'
    } catch {
        $fail += & $check $false "Small fixes: data-file protection checks crashed: $($_.Exception.Message)"
    }

    # --- the fixed functions no longer contain the old behaviour ---
    try {
        $rp = (Get-Command New-RestorePoint -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check (-not ($rp -match 'Set-Reg\s')) 'Small fixes: restore point no longer uses a permanent Set-Reg'
        $fail += & $check ($rp -match 'finally') 'Small fixes: restore point puts the frequency value back in finally'
        $ex = (Get-Command Restart-Explorer -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check (-not ($ex -match "Stop-Process\s+-Name")) 'Small fixes: Explorer restart does not kill Explorer by name in every session'
        $fail += & $check ($ex -match 'SessionId') 'Small fixes: Explorer restart filters by session'
    } catch {
        $fail += & $check $false "Small fixes: source checks crashed: $($_.Exception.Message)"
    }

    # --- in Preview mode both functions change nothing ---
    $oldPreview = $Script:Preview
    $oldNeeds   = $Script:NeedsExplorerRestart
    $logCount   = $Script:PreviewLog.Count
    try {
        $rpKey  = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
        $rpName = 'SystemRestorePointCreationFrequency'
        $before = Format-RegState (Get-RegState $rpKey $rpName)
        $explorerBefore = @(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue).Count
        $Script:Preview = $true
        New-RestorePoint | Out-Null
        Restart-Explorer | Out-Null
        $Script:Preview = $oldPreview
        $after = Format-RegState (Get-RegState $rpKey $rpName)
        $explorerAfter = @(Get-Process -Name 'explorer' -ErrorAction SilentlyContinue).Count
        $fail += & $check ($before -eq $after) "Small fixes: Preview restore point leaves $rpName unchanged ($after)"
        $fail += & $check ($Script:PreviewLog.Count -gt $logCount) 'Small fixes: Preview restore point only prints a preview line'
        $fail += & $check ($explorerBefore -eq $explorerAfter) 'Small fixes: Preview Explorer restart kills nothing'
    } catch {
        $fail += & $check $false "Small fixes: Preview checks crashed: $($_.Exception.Message)"
    } finally {
        $Script:Preview = $oldPreview
        $Script:NeedsExplorerRestart = $oldNeeds
        $extra = $Script:PreviewLog.Count - $logCount
        if ($extra -gt 0) { $Script:PreviewLog.RemoveRange($logCount, $extra) }
    }

    return [int]$fail
}

# ============================================================
# TWEAK FIXES TESTS (misleading / risky tweaks fixed in Initialize-Tweaks
# and Get-BloatServiceTargets). Read-only checks of the tweak list.
# ============================================================
function Test-TweakFixes {
    $fail = 0
    $check = {
        param([bool]$Ok, [string]$Text)
        Write-TestResult $Ok $Text
        if ($Ok) { return 0 } else { return 1 }
    }
    $actText = {
        param($Tweak)
        if ($Tweak -and $Tweak.Action) { return [string]$Tweak.Action.ToString() }
        return ''
    }

    try {
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        Initialize-Tweaks | Out-Null
    } catch {
        Write-TestResult $false "Tweak fixes: could not build tweak list: $($_.Exception.Message)"
        return [int]1
    }
    $all = @($Script:Tweaks)

    # 1) 'Terminals always as admin' is gone, but the Undo repair helper stays
    $term = @($all | Where-Object { $_.Title -eq 'Terminals always as admin' })
    $fail += & $check ($term.Count -eq 0) "Tweak fixes: no 'Terminals always as admin' tweak"
    $runAs = @($all | Where-Object { (& $actText $_) -match 'RUNASADMIN' })
    $fail += & $check ($runAs.Count -eq 0) "Tweak fixes: no tweak sets a RUNASADMIN layer"
    $fail += & $check ([bool](Get-Command Get-TerminalExes -ErrorAction SilentlyContinue)) "Tweak fixes: Get-TerminalExes kept for Undo repair"

    # 2) Location tweak no longer turns off the whole sensor platform
    $loc = @($all | Where-Object { $_.Title -eq 'Disable location services' }) | Select-Object -First 1
    $locText = & $actText $loc
    $fail += & $check ([bool]$loc) "Tweak fixes: location tweak exists"
    $fail += & $check ($locText -notmatch 'DisableSensors') "Tweak fixes: location tweak does not set DisableSensors"
    $fail += & $check ($locText -match "'DisableLocation'") "Tweak fixes: location tweak still sets DisableLocation"

    # 3) Telemetry no longer sets EnableCdp; separate opt-in cross-device tweak right after it
    $telIdx = -1; $cdpIdx = -1
    for ($i = 0; $i -lt $all.Count; $i++) {
        if ($all[$i].Title -eq 'Disable telemetry') { $telIdx = $i }
        if ($all[$i].Title -eq 'Turn off cross-device features') { $cdpIdx = $i }
    }
    $fail += & $check ($telIdx -ge 0) "Tweak fixes: telemetry tweak exists"
    if ($telIdx -ge 0) {
        $tel = $all[$telIdx]
        $fail += & $check ((& $actText $tel) -notmatch 'EnableCdp') "Tweak fixes: telemetry tweak does not set EnableCdp"
        $fail += & $check ([string]$tel.Note -notmatch 'cross-device') "Tweak fixes: telemetry note no longer mentions cross-device"
        $fail += & $check ([bool]$tel.Rec) "Tweak fixes: telemetry tweak still recommended"
    }
    $fail += & $check ($cdpIdx -ge 0) "Tweak fixes: 'Turn off cross-device features' exists"
    if ($cdpIdx -ge 0) {
        $cdp = $all[$cdpIdx]
        $fail += & $check ($cdpIdx -eq ($telIdx + 1)) "Tweak fixes: cross-device tweak comes right after telemetry"
        $fail += & $check ($cdp.Cat -eq 'Privacy & Telemetry') "Tweak fixes: cross-device tweak is in Privacy & Telemetry"
        $fail += & $check (-not $cdp.Rec) "Tweak fixes: cross-device tweak is not recommended"
        $fail += & $check ((& $actText $cdp) -match "'EnableCdp' 0") "Tweak fixes: cross-device tweak sets EnableCdp 0"
        $fail += & $check ([string]$cdp.Note -match 'Nearby Sharing') "Tweak fixes: cross-device tweak note warns about Nearby Sharing"
    }

    # 4) Game DVR tweak text says it turns off manual clips too
    $dvr = @($all | Where-Object { (& $actText $_) -match 'AllowGameDVR' }) | Select-Object -First 1
    $fail += & $check ([bool]$dvr) "Tweak fixes: Game Bar recording tweak exists"
    if ($dvr) {
        $fail += & $check ([string]$dvr.Q -match 'completely') "Tweak fixes: Game Bar question says 'completely'"
        $fail += & $check ([string]$dvr.Note -match 'Win\+Alt\+R') "Tweak fixes: Game Bar note mentions manual clips (Win+Alt+R)"
        $fail += & $check ((& $actText $dvr) -match 'GameDVR_Enabled') "Tweak fixes: Game Bar tweak action unchanged"
        $fail += & $check ([string]$dvr.Note -match 'background recording') "Tweak fixes: Game Bar note says background recording is what costs FPS"
        $fail += & $check ([string]$dvr.Note -notmatch 'screenshots, which cost FPS') "Tweak fixes: Game Bar note no longer says clips/screenshots cost FPS"
    }

    # 4b) Undo menu offers to turn the sensor platform back on (old v2.0 DisableSensors)
    $um = Get-Command Invoke-UndoMenu -ErrorAction SilentlyContinue
    $umText = if ($um) { [string]$um.ScriptBlock.ToString() } else { '' }
    $fail += & $check ($umText -match 'DisableSensors') "Tweak fixes: Undo menu checks the old DisableSensors setting"
    $fail += & $check ($umText -match 'Remove-Reg \$sensorKey ''DisableSensors''') "Tweak fixes: Undo menu removes DisableSensors through Remove-Reg"

    # 5) No forced restarts also sets active hours, never AUOptions
    $nfr = @($all | Where-Object { $_.Title -eq 'No forced restarts' }) | Select-Object -First 1
    $nfrText = & $actText $nfr
    $fail += & $check ([bool]$nfr) "Tweak fixes: 'No forced restarts' exists"
    $fail += & $check ($nfrText -match 'NoAutoRebootWithLoggedOnUsers') "Tweak fixes: no-restart tweak keeps NoAutoRebootWithLoggedOnUsers"
    $fail += & $check ($nfrText -match "'SetActiveHours' 1") "Tweak fixes: no-restart tweak sets SetActiveHours 1"
    $fail += & $check ($nfrText -match "'ActiveHoursStart' 8") "Tweak fixes: no-restart tweak sets ActiveHoursStart 8"
    $fail += & $check ($nfrText -match "'ActiveHoursEnd' 2") "Tweak fixes: no-restart tweak sets ActiveHoursEnd 2"
    $fail += & $check ($nfrText -notmatch 'AUOptions') "Tweak fixes: no-restart tweak does not set AUOptions"
    if ($nfr) { $fail += & $check ([string]$nfr.Note -match '8 AM and 2 AM') "Tweak fixes: no-restart note explains active hours" }

    # 6) Get-BloatServiceTargets keeps Game Pass pieces when the Xbox app is installed
    $savedSys = $Script:Sys
    try {
        $Script:Sys = @{ Appx = @([pscustomobject]@{ Name = 'Microsoft.GamingApp' }) }
        $gp = @(Get-BloatServiceTargets)
        $gpBad = @($gp | Where-Object {
            ($_.Kind -eq 'Service' -and ($_.Name -eq 'GamingServices' -or $_.Name -eq 'GameInputSvc')) -or
            ($_.Kind -eq 'Task' -and ($_.Label -eq 'Xbox background tasks' -or $_.Label -eq 'Xbox game save sync task'))
        })
        $fail += & $check ($gpBad.Count -eq 0) "Tweak fixes: with Game Pass installed, Gaming Services and Xbox tasks are kept"

        $Script:Sys = $null
        $ok = $true
        try { $null = @(Get-BloatServiceTargets) } catch { $ok = $false }
        $fail += & $check $ok "Tweak fixes: Get-BloatServiceTargets works with no PC scan"
    } catch {
        $fail += & $check $false "Tweak fixes: Get-BloatServiceTargets check failed: $($_.Exception.Message)"
    } finally {
        $Script:Sys = $savedSys
    }
    $fn = Get-Command Get-BloatServiceTargets -ErrorAction SilentlyContinue
    $fnText = if ($fn) { [string]$fn.ScriptBlock.ToString() } else { '' }
    $fail += & $check ($fnText -match "Microsoft\.GamingApp" -and $fnText -notmatch 'HasXbox') "Tweak fixes: Game Pass check uses Microsoft.GamingApp, not HasXbox"

    return [int]$fail
}

# ============================================================
# GAMING: GPU PREFERENCE + WINDOWED GAME OPTIMIZATIONS
# Per-app GPU choice and "Optimizations for windowed games" live in
# HKCU\Software\Microsoft\DirectX\UserGpuPreferences - the same
# values Settings > Display > Graphics writes.
# ============================================================
$Script:GpuExeExclude = 'unins|crash|redist|setup|launcher|EasyAntiCheat|BattlEye|UnityCrashHandler|dxsetup|vc_redist|vcredist|dotnet|helper|report'

# Full paths of installed games: Windows' own game detection + Steam libraries
function Get-DetectedGames {
    $cands = New-Object System.Collections.Generic.List[string]

    # 1) Games Windows has recognised (Game Bar / Game Mode)
    try {
        $root = Open-RegKey 'HKCU:\System\GameConfigStore\Children'
        if ($root) {
            try {
                foreach ($n in @($root.GetSubKeyNames())) {
                    try {
                        $sk = $root.OpenSubKey($n)
                        if ($sk) {
                            try {
                                $v = $sk.GetValue('MatchedExeFullPath', $null)
                                if ($v -is [string] -and $v) { $cands.Add($v) }
                            } finally { $sk.Close() }
                        }
                    } catch {}
                }
            } finally { $root.Close() }
        }
    } catch {}

    # 2) Steam games: big .exe files in each game folder, one folder down, and in the
    #    Unreal Engine spot <game>\Binaries\Win64 or <game>\<Project>\Binaries\Win64
    try {
        foreach ($common in @(Get-SteamGameFolders)) {
            try {
                foreach ($game in @(Get-ChildItem -LiteralPath $common -Directory -Force -ErrorAction SilentlyContinue)) {
                    $subs = @(Get-ChildItem -LiteralPath $game.FullName -Directory -Force -ErrorAction SilentlyContinue)
                    $dirs = New-Object System.Collections.Generic.List[string]
                    $dirs.Add($game.FullName)
                    foreach ($d in $subs) { $dirs.Add($d.FullName) }
                    foreach ($ue in @(@($game) + $subs)) {
                        $bin = Join-Path $ue.FullName 'Binaries\Win64'
                        try { if ([System.IO.Directory]::Exists($bin)) { $dirs.Add($bin) } } catch {}
                    }
                    foreach ($d in $dirs) {
                        foreach ($f in @(Get-ChildItem -LiteralPath $d -Filter '*.exe' -File -Force -ErrorAction SilentlyContinue)) {
                            if ($f.Extension -eq '.exe' -and $f.Length -gt 20MB -and $f.Name -notmatch $Script:GpuExeExclude) {
                                $cands.Add($f.FullName)
                            }
                        }
                    }
                }
            } catch {}
        }
    } catch {}

    # Unique paths (case-insensitive) of files that really exist
    $seen = @{}
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($c in $cands) {
        $key = $c.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        if (Test-FileExists $c) { $out.Add($c) }
    }
    return $out.ToArray()
}

# Sets one Name=Value pair inside a "a=1;b=2;" string, keeping every other pair and their order
function Set-DxGlobalSetting {
    param([string]$Current, [string]$Name, [string]$Value)
    $pairs = New-Object System.Collections.Generic.List[string]
    $found = $false
    foreach ($part in @(([string]$Current) -split ';')) {
        $t = $part.Trim()
        if (-not $t) { continue }
        $key = ($t -split '=', 2)[0].Trim()
        if ($key -eq $Name) {
            if (-not $found) { $pairs.Add("$Name=$Value"); $found = $true }
            continue
        }
        $pairs.Add($t)
    }
    if (-not $found) { $pairs.Add("$Name=$Value") }
    return ((@($pairs) -join ';') + ';')
}

function Test-GpuPreference {
    param([switch]$RoundTrip)
    $fails = 0

    # Set-DxGlobalSetting
    $cases = @(
        @('', 'SwapEffectUpgradeEnable=1;'),
        @('VRROptimizeEnable=0;', 'VRROptimizeEnable=0;SwapEffectUpgradeEnable=1;'),
        @('SwapEffectUpgradeEnable=0;VRROptimizeEnable=1;', 'SwapEffectUpgradeEnable=1;VRROptimizeEnable=1;'),
        @('SwapEffectUpgradeEnable=1;', 'SwapEffectUpgradeEnable=1;')
    )
    foreach ($c in $cases) {
        $got = Set-DxGlobalSetting $c[0] 'SwapEffectUpgradeEnable' '1'
        $ok = ($got -ceq $c[1])
        if (-not $ok) { $fails++ }
        Write-TestResult $ok ("Set-DxGlobalSetting '{0}' -> '{1}' (got '{2}')" -f $c[0], $c[1], $got)
    }

    # Reading one pair back (used to leave a user's own GPU choice alone)
    $getCases = @(
        @('SwapEffectUpgradeEnable=1;GpuPreference=1;', '1'),
        @('GpuPreference=0;', '0'),
        @('SwapEffectUpgradeEnable=1;', $null),
        @('', $null)
    )
    foreach ($c in $getCases) {
        $got = Get-DxSetting $c[0] 'GpuPreference'
        $ok = if ($null -eq $c[1]) { $null -eq $got } else { $got -ceq $c[1] }
        if (-not $ok) { $fails++ }
        Write-TestResult $ok ("Get-DxSetting '{0}' GpuPreference -> '{1}' (got '{2}')" -f $c[0], $c[1], $got)
    }
    $got = Set-DxGlobalSetting 'SwapEffectUpgradeEnable=1;GpuPreference=0;' 'GpuPreference' '2'
    $ok = ($got -ceq 'SwapEffectUpgradeEnable=1;GpuPreference=2;')
    if (-not $ok) { $fails++ }
    Write-TestResult $ok "Set-DxGlobalSetting changes GpuPreference and keeps the other pair (got '$got')"

    # Dedicated vs integrated graphics names
    $gpuNames = @(
        @('NVIDIA GeForce RTX 4060 Laptop GPU', $true, $false),
        @('AMD Radeon RX 7600S', $true, $false),
        @('Intel(R) Arc(TM) A770 Graphics', $true, $false),
        @('Intel(R) Arc(TM) A370M Graphics', $true, $false),
        @('Intel(R) Arc(TM) B580 Graphics', $true, $false),
        @('Intel(R) Arc(TM) Graphics', $false, $true),
        @('Intel(R) Arc(TM) 140V GPU (16GB)', $false, $true),
        @('AMD Radeon 610M', $false, $true),
        @('AMD Radeon(TM) 760M', $false, $true),
        @('AMD Radeon 8060S', $false, $true),
        @('Intel(R) UHD Graphics', $false, $true),
        @('AMD Radeon(TM) Graphics', $false, $true),
        @('AMD Radeon(TM) RX Vega 10 Graphics', $false, $true),
        @('Microsoft Remote Display Adapter', $false, $false),
        @('Microsoft Hyper-V Video', $false, $false)
    )
    foreach ($g in $gpuNames) {
        $isD = Test-GpuDedicated $g[0]
        $isI = Test-GpuIntegrated $g[0]
        $ok = ($isD -eq $g[1]) -and ($isI -eq $g[2])
        if (-not $ok) { $fails++ }
        Write-TestResult $ok ("GPU '{0}': dedicated={1} integrated={2} (expected {3}/{4})" -f $g[0], $isD, $isI, $g[1], $g[2])
    }

    # Steam folder from the registry values
    $rootCases = @(
        @('C:/Program Files (x86)/Steam', 'X:\Other', 'C:\Program Files (x86)\Steam'),
        @('', 'D:\Steam\', 'D:\Steam'),
        @('', '', '')
    )
    foreach ($c in $rootCases) {
        $got = Select-SteamRoot $c[0] $c[1]
        $ok = ($got -ceq $c[2])
        if (-not $ok) { $fails++ }
        Write-TestResult $ok ("Select-SteamRoot '{0}' / '{1}' -> '{2}' (got '{3}')" -f $c[0], $c[1], $c[2], $got)
    }
    try {
        $sr = Get-SteamRoot
        $ok = ($sr -is [string])
        if (-not $ok) { $fails++ }
        Write-TestResult $ok "Get-SteamRoot ran ('$sr')"
    } catch {
        $fails++
        Write-TestResult $false "Get-SteamRoot threw: $($_.Exception.Message)"
    }

    # Steam libraryfolders.vdf parsing (current format)
    $vdf = "`"libraryfolders`"`n{`n`t`"0`"`n`t{`n`t`t`"path`"`t`t`"C:\\Program Files (x86)\\Steam`"`n`t`t`"apps`" { `"228980`" `"123`" }`n`t}`n`t`"1`"`n`t{`n`t`t`"path`"`t`t`"D:\\SteamLibrary`"`n`t}`n}"
    $libs = @(Get-SteamLibraryPaths $vdf)
    $ok = ($libs.Count -eq 2 -and $libs[0] -eq 'C:\Program Files (x86)\Steam' -and $libs[1] -eq 'D:\SteamLibrary')
    if (-not $ok) { $fails++ }
    Write-TestResult $ok "Steam library list parsed ($($libs.Count) found: $($libs -join ' | '))"
    $ok = (@(Get-SteamLibraryPaths '').Count -eq 0)
    if (-not $ok) { $fails++ }
    Write-TestResult $ok 'Steam library list: empty text gives no folders'

    # Steam libraryfolders.vdf parsing (pre-2021 format)
    $oldVdf = "`"LibraryFolders`"`n{`n`t`"TimeNextStatsReport`"`t`t`"1600000000`"`n`t`"ContentStatsID`"`t`t`"-1234567890123456789`"`n`t`"1`"`t`t`"D:\\SteamLibrary`"`n`t`"2`"`t`t`"E:\\Games\\Steam`"`n}"
    $libs = @(Get-SteamLibraryPaths $oldVdf)
    $ok = ($libs.Count -eq 2 -and $libs[0] -eq 'D:\SteamLibrary' -and $libs[1] -eq 'E:\Games\Steam')
    if (-not $ok) { $fails++ }
    Write-TestResult $ok "Steam library list parsed from the old format ($($libs.Count) found: $($libs -join ' | '))"

    # Game detection must never throw
    $found = @()
    try {
        $found = @(Get-DetectedGames)
        Write-TestResult $true "Get-DetectedGames ran ($($found.Count) game(s) found)"
    } catch {
        $fails++
        Write-TestResult $false "Get-DetectedGames threw: $($_.Exception.Message)"
    }

    if (-not $RoundTrip) { return [int]$fails }
    if ($Script:Preview) {
        Write-Host "         (GPU preference round trip skipped in preview mode)" -ForegroundColor DarkGray
        return [int]$fails
    }

    # Round trip: fake a detected game (notepad), apply the tweak, undo it
    $title    = 'GPU self-test'
    $children = 'HKCU:\System\GameConfigStore\Children'
    $testKey  = "$children\LerxnaSelfTest"
    $prefKey  = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    $exe      = "$env:windir\System32\notepad.exe"
    $before   = Get-RegState $prefKey $exe
    $prefCreated = Get-MissingKeyRoot $prefKey
    $created  = Get-MissingKeyRoot $testKey
    try {
        Write-RegData $testKey 'MatchedExeFullPath' $exe 'String'

        $ok = (@(Get-DetectedGames) -contains $exe)
        if (-not $ok) { $fails++ }
        Write-TestResult $ok 'Get-DetectedGames finds a game from GameConfigStore'

        $tw = @($Script:Tweaks | Where-Object { $_.Title -eq 'Run games on the fast graphics card' }) | Select-Object -First 1
        if (-not $tw) {
            $fails++
            Write-TestResult $false "Tweak 'Run games on the fast graphics card' not found in the tweak list"
        } else {
            # 1) A user's own "Power saving" choice must be left alone (other pairs too)
            $userChoice = 'SwapEffectUpgradeEnable=1;GpuPreference=1;'
            Write-RegData $prefKey $exe $userChoice 'String'
            Start-TweakRecord $title $false
            try { & $tw.Action | Out-Null } finally { $Script:CurrentRecord = $null }
            $now = [string](Get-RegValue $prefKey $exe)
            $ok = ($now -ceq $userChoice)
            if (-not $ok) { $fails++ }
            Write-TestResult $ok "GPU preference: a 'Power saving' choice is left alone (now: '$now')"
            # Undo anything it changed for real games on this PC, so step 2 starts clean
            $rec = @(Get-TweakJournal | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
            if ($rec) { Undo-TweakRecord $rec | Out-Null }

            # 2) No GPU choice yet: GpuPreference=2 is added and the other pair is kept
            $start = 'SwapEffectUpgradeEnable=1;'
            Write-RegData $prefKey $exe $start 'String'
            Start-TweakRecord $title $false
            try { & $tw.Action | Out-Null } finally { $Script:CurrentRecord = $null }
            $now = [string](Get-RegValue $prefKey $exe)
            $ok = ($now -ceq 'SwapEffectUpgradeEnable=1;GpuPreference=2;')
            if (-not $ok) { $fails++ }
            Write-TestResult $ok "GPU preference set for the test game, other settings kept (now: '$now')"

            $rec = @(Get-TweakJournal | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
            if ($rec) {
                $undoFails = Undo-TweakRecord $rec
                $ok = ($undoFails -eq 0)
                if (-not $ok) { $fails++ }
                Write-TestResult $ok 'GPU preference undo ran without errors'
            } else {
                $fails++
                Write-TestResult $false 'GPU preference change was not recorded in the undo journal'
            }

            $after = [string](Get-RegValue $prefKey $exe)
            $ok = ($after -ceq $start)
            if (-not $ok) { $fails++ }
            Write-TestResult $ok "GPU preference back to '$start' after undo (now: '$after')"
        }
    } catch {
        $fails++
        Write-TestResult $false "GPU preference round trip: $($_.Exception.Message)"
    } finally {
        $Script:CurrentRecord = $null
        try { Remove-RegData $testKey 'MatchedExeFullPath' } catch {}
        try {
            $parent = Open-RegKey $children -Write
            if ($parent) { try { $parent.DeleteSubKeyTree('LerxnaSelfTest', $false) } finally { $parent.Close() } }
        } catch {}
        if ($created -and $created -ne $testKey) { try { Remove-RegTreeIfEmpty $created } catch {} }
        # Put the real GPU setting for notepad back the way it was before the test
        try {
            if ($before.Exists) { Write-RegData $prefKey $exe $before.Value $before.Kind }
            else {
                Remove-RegData $prefKey $exe
                if ($prefCreated) { Remove-RegTreeIfEmpty $prefCreated }
            }
        } catch {}
        try {
            $left = @(Get-TweakJournal | Where-Object { $_.Title -eq $title })
            if ($left.Count) { Save-TweakJournal @(Get-TweakJournal | Where-Object { $_.Title -ne $title }) }
        } catch {}
    }
    $ok = (-not (Test-RegKey $testKey)) -and (@(Get-TweakJournal | Where-Object { $_.Title -eq $title }).Count -eq 0) -and
          ((Format-RegState (Get-RegState $prefKey $exe)) -ceq (Format-RegState $before))
    if (-not $ok) { $fails++ }
    Write-TestResult $ok 'GPU self-test cleaned up (test key, journal record and test GPU setting back to original)'
    return [int]$fails
}

# ============================================================
# SECURITY / GAME-READINESS HEALTH CHECK HELPERS
#   (the checks themselves live in Get-HealthChecks)
# ============================================================

# Decodes SecurityCenter2 AntiVirusProduct.productState.
# Medium confidence: this layout is widely used but not documented by Microsoft.
#   hex XXYYZZ: YY = 10 or 11 -> real-time protection on; ZZ = 00 -> signatures up to date, 10 -> out of date
#   397568 (0x061100) = on + current, 393472 (0x060100) = off, 397584 (0x061110) = on but outdated
function ConvertFrom-AvProductState {
    param([int]$State)
    $h = '{0:X6}' -f $State
    if ($h.Length -gt 6) { $h = $h.Substring($h.Length - 6) }   # negative numbers print as 8 hex digits
    $rt  = $h.Substring(2, 2)
    $sig = $h.Substring(4, 2)
    return @{ RealTimeOn = ($rt -eq '10' -or $rt -eq '11'); UpToDate = ($sig -eq '00') }
}

function Test-HealthChecks {
    $fails = 0

    $cases = @(
        @{ State = 397568; On = $true;  Current = $true;  Label = '397568 / 0x061100 (on, up to date)' },
        @{ State = 393472; On = $false; Current = $true;  Label = '393472 / 0x060100 (off)' },
        @{ State = 397584; On = $true;  Current = $false; Label = '397584 / 0x061110 (on, definitions out of date)' }
    )
    foreach ($c in $cases) {
        $ok = $false
        try {
            $r = ConvertFrom-AvProductState $c.State
            $ok = ($r.RealTimeOn -eq $c.On) -and ($r.UpToDate -eq $c.Current)
        } catch {}
        Write-TestResult $ok "AV productState $($c.Label) decodes correctly"
        if (-not $ok) { $fails++ }
    }

    if ($Script:Sys -is [hashtable]) {
        $ok = $Script:Sys.HvciRunning -is [bool]
        Write-TestResult $ok "PC scan reports Memory Integrity as true/false (HvciRunning = $($Script:Sys.HvciRunning))"
        if (-not $ok) { $fails++ }
    }

    $results = @()
    $err = ''
    try { $results = @(Get-HealthChecks) } catch { $err = $_.Exception.Message }
    if ($err) {
        Write-TestResult $false "Health checks threw an error: $err"
        $fails++
    } else {
        Write-TestResult $true "Health checks ran without errors ($($results.Count) result(s))"
        $valid = @('OK', 'WARN', 'INFO')
        $bad = @($results | Where-Object { -not $_ -or ($valid -notcontains [string]$_.Status) -or -not ([string]$_.Text).Trim() })
        Write-TestResult ($bad.Count -eq 0) "Every health result has an OK/WARN/INFO status and a message"
        if ($bad.Count) { $fails++ }

        # The repair checks and the normal checks must not both report the same problem
        # Only WARNs, and UAC as a whole word: an OK line or "USB Audio (UAC2)" is not a UAC warning
        $uacHits = @($results | Where-Object { $_ -and [string]$_.Status -eq 'WARN' -and ([string]$_.Text) -match '\bUAC\b|User Account Control' })
        Write-TestResult ($uacHits.Count -le 1) "UAC is reported at most once ($($uacHits.Count) result(s))"
        if ($uacHits.Count -gt 1) { $fails++ }
        # Only WARNs count: an OK "Antivirus: ... is on" line is not a duplicate warning
        $avHits = @($results | Where-Object { $_ -and [string]$_.Status -eq 'WARN' -and ([string]$_.Text) -match 'antivirus|Defender is turned off' })
        Write-TestResult ($avHits.Count -le 1) "Missing antivirus is warned about at most once ($($avHits.Count) warning(s))"
        if ($avHits.Count -gt 1) { $fails++ }
        # An OK "Antivirus: Microsoft Defender is on" line and a "Defender is turned off" WARN contradict each other
        $defOn  = @($results | Where-Object { $_ -and [string]$_.Status -eq 'OK' -and ([string]$_.Text) -match 'Microsoft Defender.* (is|are) on' })
        $defOff = @($results | Where-Object { $_ -and ([string]$_.Text) -match 'Defender is turned off' })
        $ok = -not ($defOn.Count -gt 0 -and $defOff.Count -gt 0)
        Write-TestResult $ok 'Defender is never reported as both on and turned off'
        if (-not $ok) { $fails++ }
    }

    # The repair check (Get-RepairOtherAV) and the health check share one productState decoder
    $ok = $false
    try {
        $ok = ([bool](ConvertFrom-AvProductState 397568).RealTimeOn -eq $true) -and
              ([bool](ConvertFrom-AvProductState 393472).RealTimeOn -eq $false)
    } catch {}
    Write-TestResult $ok 'AV productState decoder: 397568 = on, 393472 = off (used by both health and repair checks)'
    if (-not $ok) { $fails++ }

    return [int]$fails
}

# ============================================================
# BEFORE / AFTER REPORT
# Saves a "before" snapshot of a few speed-related numbers the first
# time the tool runs, then shows what changed since then.
# Snapshots live in $Script:DataDir\snapshots.json: the FIRST one
# (the baseline) plus the last 10. Writing that file is not a system
# change, so it is allowed in Preview mode too.
# ============================================================
function Get-PerfSnapshotFile {
    param([string]$Path = '')
    if ($Path) { return $Path }
    return (Join-Path $Script:DataDir 'snapshots.json')
}

# Latest boot timing from the Diagnostics-Performance log (event 100).
# Returns $null values when the log is off/empty (Server, LTSC, Fast Startup...)
function Get-PerfBootTimes {
    $r = @{ BootSec = $null; DesktopSec = $null }
    try {
        $e = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 1 -ErrorAction Stop |
             Select-Object -First 1
        if ($e) {
            $xml = [xml]$e.ToXml()
            foreach ($d in @($xml.Event.EventData.Data)) {
                if ($d -isnot [System.Xml.XmlElement]) { continue }
                $name = [string]$d.GetAttribute('Name')
                $ms = [long]0
                if (-not [long]::TryParse(([string]$d.InnerText).Trim(), [ref]$ms)) { continue }
                if ($ms -le 0) { continue }
                if ($name -eq 'BootTime')         { $r.BootSec    = [math]::Round($ms / 1000.0, 1) }
                if ($name -eq 'MainPathBootTime') { $r.DesktopSec = [math]::Round($ms / 1000.0, 1) }
            }
        }
    } catch {}
    return $r
}

function Get-PerfSnapshot {
    param([switch]$Rescan)
    if ($Rescan) { try { $Script:LastScan = @(Get-StartupItems) } catch {} }

    $boot = Get-PerfBootTimes

    $build = 0
    if ($Script:Sys -and $Script:Sys.Build) { $build = [int]$Script:Sys.Build }
    if (-not $build) { $build = [int][Environment]::OSVersion.Version.Build }

    $ram = $null
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    if ($os -and $os.TotalVisibleMemorySize) {
        $ram = [math]::Round(([double]$os.TotalVisibleMemorySize - [double]$os.FreePhysicalMemory) / 1MB, 1)
    } elseif ($Script:Sys -and $Script:Sys.RamGB) {
        $ram = [math]::Round([double]$Script:Sys.RamGB - [double]$Script:Sys.FreeRamGB, 1)
    }
    if ($null -eq $ram) { $ram = [double]0 }

    $disk = $null
    $ld = Get-CimSafe 'Win32_LogicalDisk' "DeviceID='$($env:SystemDrive)'" | Select-Object -First 1
    if ($ld -and $null -ne $ld.FreeSpace) { $disk = [math]::Round([double]$ld.FreeSpace / 1GB, 1) }
    if ($null -eq $disk) {
        try { $disk = [math]::Round([double]([System.IO.DriveInfo]::new($env:SystemDrive)).AvailableFreeSpace / 1GB, 1) } catch {}
    }
    if ($null -eq $disk -and $Script:Sys -and $null -ne $Script:Sys.DiskFreeGB) { $disk = [double]$Script:Sys.DiskFreeGB }
    if ($null -eq $disk) { $disk = [double]0 }

    $procs = 0
    try { $procs = @(Get-Process -ErrorAction SilentlyContinue).Count } catch {}
    $svcs = 0
    try { $svcs = @(Get-Service -ErrorAction SilentlyContinue | Where-Object { [string]$_.Status -eq 'Running' }).Count } catch {}
    $tweaks = 0
    try { $tweaks = @(Get-TweakJournal).Count } catch {}

    return [pscustomobject]@{
        Date            = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        Build           = $build
        BootSec         = $boot.BootSec
        DesktopSec      = $boot.DesktopSec
        StartupOn       = @($Script:LastScan | Where-Object { $_.Enabled }).Count
        RamUsedGB       = $ram
        Processes       = $procs
        ServicesRunning = $svcs
        DiskFreeGB      = $disk
        TweaksApplied   = $tweaks
    }
}

# All saved snapshots, oldest first (the first one is the baseline).
# Callers should wrap the result in @().
function Get-PerfSnapshots {
    param([string]$Path = '')
    $file = Get-PerfSnapshotFile $Path
    if (-not (Test-Path -LiteralPath $file)) { return @() }
    try {
        $data = Get-Content -LiteralPath $file -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        $list = @($data | Where-Object { $_ })
        return $list
    } catch { return @() }
}

# Adds a snapshot, keeping the first one (baseline) plus the last 10
function Save-PerfSnapshot {
    param($Snapshot, [string]$Path = '')
    if (-not $Snapshot) { return }
    $file = Get-PerfSnapshotFile $Path
    $all = @(@(Get-PerfSnapshots -Path $Path) + @($Snapshot))
    if ($all.Count -gt 11) {
        $all = @(@($all[0]) + @($all[($all.Count - 10)..($all.Count - 1)]))
    }
    try {
        ConvertTo-Json -InputObject @($all) -Depth 4 | Set-Content -LiteralPath $file -Encoding UTF8 -ErrorAction Stop
        Write-Log "Saved performance snapshot ($($all.Count) kept) to $file"
    } catch {
        Write-Log "Could not save performance snapshot: $($_.Exception.Message)"
    }
}

function Format-PerfDate {
    param($Value)
    if ($Value -is [datetime]) { return $Value.ToString('yyyy-MM-dd HH:mm') }
    return [string]$Value
}

# Pure function: compares two snapshots and returns one object per value that
# changed meaningfully: @{ Text = '...'; Better = $true/$false }. Equal values are left out.
function Get-PerfComparison {
    param($Before, $After)
    $out = [System.Collections.Generic.List[object]]::new()
    if (-not $Before -or -not $After) { return @() }
    $metrics = @(
        @{ Prop = 'DesktopSec';      Label = 'Time to desktop';         Fmt = '{0:0.#} s';  Min = 2;   Lower = $true }
        @{ Prop = 'BootSec';         Label = 'Total boot time';         Fmt = '{0:0.#} s';  Min = 2;   Lower = $true }
        @{ Prop = 'StartupOn';       Label = 'Startup items';           Fmt = '{0:0}';      Min = 1;   Lower = $true }
        @{ Prop = 'ServicesRunning'; Label = 'Running services';        Fmt = '{0:0}';      Min = 1;   Lower = $true }
        @{ Prop = 'Processes';       Label = 'Background processes';    Fmt = '{0:0}';      Min = 5;   Lower = $true }
        @{ Prop = 'RamUsedGB';       Label = "RAM in use right now (depends on what's open)"; Fmt = '{0:0.0} GB'; Min = 0.3; Lower = $true }
        @{ Prop = 'DiskFreeGB';      Label = "Free space on $($env:SystemDrive) drive"; Fmt = '{0:0} GB'; Min = 1; Lower = $false }
    )
    foreach ($m in $metrics) {
        $b = $Before.($m.Prop)
        $a = $After.($m.Prop)
        if ($null -eq $b -or $null -eq $a) { continue }
        $bv = 0.0; $av = 0.0
        try { $bv = [double]$b; $av = [double]$a } catch { continue }
        if ([math]::Abs($av - $bv) -lt $m.Min) { continue }
        $better = if ($m.Lower) { $av -lt $bv } else { $av -gt $bv }
        $text = "{0}: {1} -> {2}" -f $m.Label, ($m.Fmt -f $bv), ($m.Fmt -f $av)
        $out.Add([pscustomobject]@{ Text = $text; Better = [bool]$better })
    }
    return $out.ToArray()
}

# Shows what changed since the first ("before") snapshot.
# -After: a snapshot just taken (otherwise a fresh one is taken here)
function Show-PerfComparison {
    param($After = $null)
    Section "Before / after report"
    $snaps = @(Get-PerfSnapshots)
    if ($snaps.Count -eq 0) {
        Info "No 'before' snapshot yet. One is saved automatically the next time Lerxna Optimizer starts."
        return
    }
    $before = $snaps[0]
    if (-not $After) { $After = Get-PerfSnapshot }
    Write-Host ""
    Write-Host ("  Since your first scan on {0}:" -f (Format-PerfDate $before.Date)) -ForegroundColor White
    $lines = @(Get-PerfComparison $before $After)
    if ($lines.Count -eq 0) { Info "No big differences yet." }
    foreach ($l in $lines) {
        if ($l.Better) { Write-Host "   $($l.Text)" -ForegroundColor Green }
        else           { Write-Host "   $($l.Text)" -ForegroundColor Yellow }
    }
    if ([string]$After.Build -ne [string]$before.Build) {
        Info "Windows was updated since then, so some numbers aren't directly comparable."
    }
    $bootSame = ($null -ne $After.BootSec) -and ([string]$After.BootSec -eq [string]$before.BootSec) -and
                ([string]$After.DesktopSec -eq [string]$before.DesktopSec)
    if ($bootSame -and ($Script:Applied.Count -gt 0 -or $Script:StartupChanges -gt 0)) {
        Info "Use Restart (not Shut down), then run Lerxna Optimizer again to see the new boot time."
    }
}

# Saves the baseline the first time the tool runs
function Invoke-PerfBaselineIfMissing {
    if (@(Get-PerfSnapshots).Count -gt 0) { return }
    Save-PerfSnapshot (Get-PerfSnapshot)
    if (@(Get-PerfSnapshots).Count -gt 0) {
        Info "Saved a 'before' snapshot so you can see the difference later."
    }
}

# Forgets the saved snapshots so the next run becomes the new "before"
function Reset-PerfBaseline {
    $file = Get-PerfSnapshotFile
    if (-not (Test-Path -LiteralPath $file)) { Info "There's no saved 'before' snapshot yet."; return }
    if (Ask "Forget the saved 'before' snapshot and start a new one?" 'CHOICE' "The next time Lerxna Optimizer starts, it saves a new 'before' snapshot.") {
        try {
            Remove-Item -LiteralPath $file -Force -ErrorAction Stop
            Done "Old 'before' snapshot removed. A new one is saved next time Lerxna Optimizer starts."
        } catch {
            Warn "Could not remove $($file): $($_.Exception.Message)"
        }
    }
}

function Test-PerfSnapshot {
    $fail = 0

    # 1) A live snapshot has every field, with numbers where expected
    $snap = $null
    try { $snap = Get-PerfSnapshot } catch {
        Write-TestResult $false "Get-PerfSnapshot threw: $($_.Exception.Message)"; $fail++
    }
    if ($snap) {
        $names = @($snap.PSObject.Properties | ForEach-Object { $_.Name })
        foreach ($f in @('Date', 'Build', 'BootSec', 'DesktopSec', 'StartupOn', 'RamUsedGB', 'Processes', 'ServicesRunning', 'DiskFreeGB', 'TweaksApplied')) {
            $ok = $names -contains $f
            Write-TestResult $ok "Snapshot has field $f"
            if (-not $ok) { $fail++ }
        }
        foreach ($f in @('Build', 'StartupOn', 'RamUsedGB', 'Processes', 'ServicesRunning', 'DiskFreeGB', 'TweaksApplied')) {
            $v = $snap.$f
            $ok = ($null -ne $v) -and ($v -is [int] -or $v -is [long] -or $v -is [double] -or $v -is [decimal])
            Write-TestResult $ok "Snapshot $f is a number ($v)"
            if (-not $ok) { $fail++ }
        }
        foreach ($f in @('BootSec', 'DesktopSec')) {
            $v = $snap.$f
            $ok = ($null -eq $v) -or ($v -is [double])
            Write-TestResult $ok "Snapshot $f is a number or empty ($v)"
            if (-not $ok) { $fail++ }
        }
        $ok = [string]$snap.Date -match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$'
        Write-TestResult $ok "Snapshot date looks like yyyy-MM-dd HH:mm ($($snap.Date))"
        if (-not $ok) { $fail++ }
    }

    # 2) Comparison of two hand-made snapshots
    $newSnap = {
        param([int]$Startup, [double]$Disk)
        [pscustomobject]@{
            Date = '2026-01-01 10:00'; Build = 19045; BootSec = $null; DesktopSec = $null; StartupOn = $Startup
            RamUsedGB = 4.0; Processes = 150; ServicesRunning = 120; DiskFreeGB = $Disk; TweaksApplied = 0
        }
    }
    $before = & $newSnap 20 40
    $after  = & $newSnap 8 60
    try {
        $lines = @(Get-PerfComparison $before $after)
        $ok = $lines.Count -eq 2
        Write-TestResult $ok "Comparison returns exactly 2 lines (got $($lines.Count))"
        if (-not $ok) { $fail++ }
        $ok = [bool]($lines | Where-Object { $_.Text -like '*20 -> 8*' -and $_.Better })
        Write-TestResult $ok "Comparison shows startup items 20 -> 8 as better"
        if (-not $ok) { $fail++ }
        $ok = [bool]($lines | Where-Object { $_.Text -like '*40 GB -> 60 GB*' -and $_.Better })
        Write-TestResult $ok "Comparison shows free space 40 GB -> 60 GB as better"
        if (-not $ok) { $fail++ }
        $ok = @(Get-PerfComparison $before $before).Count -eq 0
        Write-TestResult $ok "Comparison of identical snapshots is empty"
        if (-not $ok) { $fail++ }
    } catch {
        Write-TestResult $false "Get-PerfComparison threw: $($_.Exception.Message)"; $fail++
    }

    # 3) Save / load round trip in a temp file, keep first + last 10
    $tmp = Join-Path $env:TEMP ("lerxna_snaptest_{0}.json" -f [guid]::NewGuid().ToString('N'))
    try {
        Save-PerfSnapshot $before -Path $tmp
        $one = @(Get-PerfSnapshots -Path $tmp)
        $ok = ($one.Count -eq 1) -and ([int]$one[0].StartupOn -eq 20) -and ($null -eq $one[0].BootSec)
        Write-TestResult $ok "Snapshot file round trip with one entry (got $($one.Count))"
        if (-not $ok) { $fail++ }

        for ($i = 1; $i -le 12; $i++) {
            Save-PerfSnapshot (& $newSnap (100 + $i) 40) -Path $tmp
        }
        $all = @(Get-PerfSnapshots -Path $tmp)
        $ok = $all.Count -eq 11
        Write-TestResult $ok "13 saved snapshots keep 11 (got $($all.Count))"
        if (-not $ok) { $fail++ }
        $ok = ($all.Count -gt 0) -and ([int]$all[0].StartupOn -eq 20)
        Write-TestResult $ok "The first (baseline) snapshot is kept"
        if (-not $ok) { $fail++ }
        $ok = ($all.Count -eq 11) -and ([int]$all[1].StartupOn -eq 103) -and ([int]$all[10].StartupOn -eq 112)
        Write-TestResult $ok "The last 10 snapshots are kept in order"
        if (-not $ok) { $fail++ }
    } catch {
        Write-TestResult $false "Snapshot save/load threw: $($_.Exception.Message)"; $fail++
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }

    return [int]$fail
}

# ============================================================
# CRASH AND FREEZE REPORT (read-only)
# Plain-English summary of blue screens, sudden shutdowns, GPU
# driver resets, hardware errors and app crashes in the last 30
# days. Reads the event logs only - changes nothing.
# Event text is localized, so everything is read from the event
# Properties / XML (only the hex stop code is matched in text).
# ============================================================
$Script:CrashDays = 30
$Script:LastCrashReportFile = $null

# Get-WinEvent throws when nothing matches ("No events were found"), so never let it escape
function Get-CrashEvents {
    param([hashtable]$Filter)
    try {
        return @(Get-WinEvent -FilterHashtable $Filter -MaxEvents 200 -ErrorAction Stop)
    } catch {
        if ([string]$_.FullyQualifiedErrorId -notmatch 'NoMatchingEventsFound') {
            Write-Log "CRASH query failed ($($Filter.ProviderName) / $($Filter.Id)): $($_.Exception.Message)"
        }
        return @()
    }
}

# Pulls the stop code (e.g. 0x00000124) out of a bugcheck text. Returns '' if there is none.
function Get-BugcheckCodeFromText {
    param([string]$Text)
    if (-not $Text) { return '' }
    if ($Text -match '0x[0-9a-fA-F]{8}') { return [string]$Matches[0] }
    if ($Text -match '0x[0-9a-fA-F]{1,8}\b') { return [string]$Matches[0] }
    return ''
}

# '0x00000124' / '124' / '0x124' -> 292 (or -1 if it isn't a hex number)
function ConvertFrom-BugcheckCode {
    param([string]$Code)
    $hex = ([string]$Code).Trim()
    if ($hex -match '^0[xX]') { $hex = $hex.Substring(2) }
    if ($hex -eq '') { return [int64]-1 }
    $hex = $hex.TrimStart([char]'0')
    if ($hex -eq '') { return [int64]0 }
    if ($hex -notmatch '^[0-9a-fA-F]{1,8}$') { return [int64]-1 }
    try { $n = [int64]([Convert]::ToUInt32($hex, 16)) } catch { return [int64]-1 }
    # 0x1000007E, 0x1000008E... are the same stop codes with extra parameters
    if (($n -shr 16) -eq 0x1000) { $n = $n -band 0xFFFF }
    return $n
}

function Format-BugcheckCode {
    param([string]$Code)
    $n = ConvertFrom-BugcheckCode $Code
    if ($n -lt 0) { return ([string]$Code).Trim() }
    return ('0x{0:X8}' -f $n)
}

# What a stop code usually means, in plain English
function Get-BugcheckAdvice {
    param([string]$Code)
    $n = ConvertFrom-BugcheckCode $Code
    switch ($n) {
        0x116 { return 'GPU driver or GPU overclock - update or clean-reinstall the graphics driver' }
        0x117 { return 'GPU driver or GPU overclock - update or clean-reinstall the graphics driver' }
        0x124 { return 'Hardware: temperatures, overclock or XMP/EXPO - try turning XMP off' }
        0x1A  { return 'RAM - run Windows Memory Diagnostic, try XMP/EXPO off' }
        0x50  { return 'RAM - run Windows Memory Diagnostic, try XMP/EXPO off' }
        0x133 { return 'A driver or SSD firmware' }
        0xEF  { return 'Windows system files - run the SFC repair in the menu' }
        0x9F  { return 'A driver and sleep/power' }
        0xA   { return 'A driver - update chipset and GPU drivers' }
        0xD1  { return 'A driver - update chipset and GPU drivers' }
        0x7E  { return 'A driver - update chipset and GPU drivers' }
        0x3B  { return 'A driver - update chipset and GPU drivers' }
    }
    $shown = ([string]$Code).Trim()
    if (-not $shown) { $shown = '(unknown)' }
    elseif ($n -ge 0) { $shown = Format-BugcheckCode $Code }
    return "Look up stop code $shown online"
}

# Collects everything. -SkipStability leaves out the (slower) reliability score.
function Get-CrashReport {
    param([switch]$SkipStability)
    $since = (Get-Date).AddDays(-$Script:CrashDays)

    # ---- Blue screens ----
    $bsod = [System.Collections.Generic.List[object]]::new()
    foreach ($e in @(Get-CrashEvents @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $since })) {
        $code = ''
        try {
            if ($e.Properties -and $e.Properties.Count -gt 0) { $code = Get-BugcheckCodeFromText ([string]$e.Properties[0].Value) }
        } catch {}
        if (-not $code) { try { $code = Get-BugcheckCodeFromText ([string]$e.Message) } catch {} }
        $shown = ''
        if ($code) { $shown = Format-BugcheckCode $code }
        $bsod.Add([pscustomobject]@{ Date = $e.TimeCreated; Code = $shown; Advice = (Get-BugcheckAdvice $shown) })
    }

    # ---- Crash dump files ----
    $dumps = @(Get-ChildItem -Path "$env:SystemRoot\Minidump\*.dmp" -ErrorAction SilentlyContinue)
    $recentDumps = @($dumps | Where-Object { $_ -and $_.LastWriteTime -ge $since })
    $newestDump = $null
    if ($dumps.Count) { $newestDump = ($dumps | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime }

    # ---- Sudden shutdowns (Kernel-Power 41) ----
    $shutdowns = 0; $powerLoss = 0
    foreach ($e in @(Get-CrashEvents @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since })) {
        $shutdowns++
        $bc = $null
        try {
            $x = [xml]$e.ToXml()
            foreach ($d in @($x.Event.EventData.Data)) {
                if ($d -is [System.Xml.XmlElement] -and $d.GetAttribute('Name') -eq 'BugcheckCode') { $bc = [string]$d.InnerText }
            }
        } catch {}
        if ($null -eq $bc) { try { $bc = [string]$e.Properties[0].Value } catch {} }
        $num = [int64]0
        if ($null -ne $bc -and [int64]::TryParse(([string]$bc).Trim(), [ref]$num) -and $num -eq 0) { $powerLoss++ }
    }

    # ---- GPU driver resets ----
    $gpuResets = @(Get-CrashEvents @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $since }).Count

    # ---- Hardware errors (WHEA) ----
    $wheaFatal = 0; $wheaCorrected = 0
    foreach ($e in @(Get-CrashEvents @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $since })) {
        # Classify by severity (works in every Windows language): 1 Critical / 2 Error = fatal,
        # 3 Warning = corrected, 4 Information (and above) = not an error, skipped.
        # If the level is missing, ids 1 and 18 are the fatal ones and the rest corrected.
        $lvl = 0
        try { if ($null -ne $e.Level) { $lvl = [int]$e.Level } } catch { $lvl = 0 }
        if ($lvl -ge 1 -and $lvl -le 2) { $wheaFatal++ }
        elseif ($lvl -eq 3) { $wheaCorrected++ }
        elseif ($lvl -eq 0) {
            if ($e.Id -eq 1 -or $e.Id -eq 18) { $wheaFatal++ } else { $wheaCorrected++ }
        }
    }

    # ---- App crashes and freezes ----
    $apps = @{}
    $kinds = @(
        @{ Provider = 'Application Error'; Id = 1000; Field = 'Crashes' }
        @{ Provider = 'Application Hang';  Id = 1002; Field = 'Hangs' }
    )
    foreach ($k in $kinds) {
        foreach ($e in @(Get-CrashEvents @{ LogName = 'Application'; ProviderName = $k.Provider; Id = $k.Id; StartTime = $since })) {
            $name = ''
            try { $name = ([string]$e.Properties[0].Value).Trim() } catch {}
            if (-not $name) { $name = '(unknown app)' }
            $key = $name.ToLower()
            if (-not $apps.ContainsKey($key)) { $apps[$key] = [pscustomobject]@{ Name = $name; Crashes = 0; Hangs = 0 } }
            $apps[$key].($k.Field) = $apps[$key].($k.Field) + 1
        }
    }
    $topApps = @($apps.Values | Sort-Object -Property @{ Expression = { $_.Crashes + $_.Hangs }; Descending = $true }, Name | Select-Object -First 5)

    # ---- Reliability score (1-10, from Reliability Monitor) ----
    $stability = $null
    if (-not $SkipStability) {
        try {
            # Only read the last few days (the full history is one row per hour); fall back to everything.
            $m = @()
            $since2 = $null
            try { $since2 = [Management.ManagementDateTimeConverter]::ToDmtfDateTime((Get-Date).AddDays(-3)) } catch { $since2 = $null }
            if ($since2) {
                $m = @(Get-CimSafe 'Win32_ReliabilityStabilityMetrics' "TimeGenerated >= '$since2'" | Where-Object { $_ -and $null -ne $_.SystemStabilityIndex } | Sort-Object TimeGenerated | Select-Object -Last 1)
            }
            if ($m.Count -eq 0) {
                $m = @(Get-CimSafe 'Win32_ReliabilityStabilityMetrics' | Where-Object { $_ -and $null -ne $_.SystemStabilityIndex } | Sort-Object TimeGenerated | Select-Object -Last 1)
            }
            if ($m.Count) { $stability = [math]::Round([double]$m[0].SystemStabilityIndex, 1) }
        } catch { Write-Log "CRASH stability index failed: $($_.Exception.Message)" }
    }

    return [pscustomobject]@{
        Days                = [int]$Script:CrashDays
        BlueScreenCount     = [int]$bsod.Count
        BlueScreens         = $bsod.ToArray()
        MinidumpCount       = [int]$recentDumps.Count
        MinidumpTotal       = [int]$dumps.Count
        MinidumpNewest      = $newestDump
        UnexpectedShutdowns = [int]$shutdowns
        PowerLossOrFreeze   = [int]$powerLoss
        GpuDriverResets     = [int]$gpuResets
        WheaFatal           = [int]$wheaFatal
        WheaCorrected       = [int]$wheaCorrected
        TopCrashingApps     = $topApps
        StabilityIndex      = $stability
    }
}

# Short lines for the PC report's health checks (nothing when all is clear)
function Get-CrashHealthChecks {
    $results = [System.Collections.Generic.List[object]]::new()
    try {
        $r = Get-CrashReport -SkipStability
        $where = 'see PC check-up > Crash and freeze report'
        if ($r.BlueScreenCount -gt 0) {
            $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "$($r.BlueScreenCount) blue screen(s) in the last $($r.Days) days - $where" })
        }
        if ($r.PowerLossOrFreeze -ge 2) {
            $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "The PC lost power or froze hard $($r.PowerLossOrFreeze) times in the last $($r.Days) days - $where" })
        }
        if ($r.WheaFatal -gt 0) {
            $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "$($r.WheaFatal) fatal hardware error(s) in the last $($r.Days) days - $where" })
        }
        if ($r.GpuDriverResets -gt 0) {
            $results.Add([pscustomobject]@{ Status = 'INFO'; Text = "The graphics driver reset $($r.GpuDriverResets) time(s) in the last $($r.Days) days - $where" })
        }
    } catch { Write-Log "HEALTH crash check failed: $($_.Exception.Message)" }
    return $results.ToArray()
}

function Show-CrashReport {
    Section "Crash and freeze report (last $($Script:CrashDays) days)"
    Write-Host "   Reading the Windows event logs (nothing is changed)..." -ForegroundColor Gray
    $r = Get-CrashReport

    $lines = [System.Collections.Generic.List[object]]::new()
    $add = { param($Status, $Text) $lines.Add([pscustomobject]@{ Status = $Status; Text = $Text }) }
    $days = $r.Days

    # ---- Blue screens ----
    & $add 'HEAD' 'Blue screens'
    if ($r.BlueScreenCount -eq 0) {
        & $add 'OK' "No blue screens in the last $days days"
    } else {
        & $add 'WARN' "$($r.BlueScreenCount) blue screen(s) in the last $days days:"
        foreach ($b in @($r.BlueScreens | Select-Object -First 10)) {
            $when = ''
            if ($b.Date -is [datetime]) { $when = $b.Date.ToString('yyyy-MM-dd HH:mm') }
            $code = $b.Code
            if (-not $code) { $code = '(stop code not recorded)' }
            & $add 'INFO' "  $when  stop code $code - likely cause: $($b.Advice)"
        }
        if ($r.BlueScreenCount -gt 10) { & $add 'INFO' "  ...and $($r.BlueScreenCount - 10) more" }
    }
    if ($r.MinidumpTotal -gt 0) {
        $newest = ''
        if ($r.MinidumpNewest -is [datetime]) { $newest = ", newest: $($r.MinidumpNewest.ToString('yyyy-MM-dd HH:mm'))" }
        & $add 'INFO' "$($r.MinidumpCount) crash dump file(s) from the last $days days ($($r.MinidumpTotal) in total$newest) in $env:SystemRoot\Minidump - useful if you ask for help online"
    }

    # ---- Sudden shutdowns ----
    & $add 'HEAD' 'Sudden shutdowns and hard freezes'
    if ($r.UnexpectedShutdowns -eq 0) {
        & $add 'OK' "No unexpected shutdowns in the last $days days"
    } else {
        $st = 'INFO'
        if ($r.PowerLossOrFreeze -ge 2) { $st = 'WARN' }
        & $add $st "$($r.UnexpectedShutdowns) time(s) Windows didn't shut down cleanly"
        if ($r.PowerLossOrFreeze -gt 0) {
            & $add $st "  $($r.PowerLossOrFreeze) of them without a blue screen: the PC lost power or froze hard (or was held off with the power button)"
            & $add 'INFO' "  If you didn't cut the power yourself: check temperatures, the power supply and cables, and undo any overclock / XMP"
        }
    }

    # ---- GPU driver resets ----
    & $add 'HEAD' 'Graphics driver'
    if ($r.GpuDriverResets -eq 0) {
        & $add 'OK' "No graphics driver resets in the last $days days"
    } else {
        & $add 'WARN' "The graphics driver stopped responding and recovered $($r.GpuDriverResets) time(s) (screen went black for a moment)"
        & $add 'INFO' "  Update or clean-reinstall the graphics driver and remove any GPU overclock"
    }

    # ---- Hardware errors ----
    & $add 'HEAD' 'Hardware errors (CPU / RAM / PCIe)'
    if ($r.WheaFatal -eq 0 -and $r.WheaCorrected -eq 0) {
        & $add 'OK' "No hardware errors reported in the last $days days"
    }
    if ($r.WheaFatal -gt 0) {
        & $add 'WARN' "$($r.WheaFatal) fatal hardware error(s) - check temperatures, turn off overclocks and XMP/EXPO, reseat the RAM and graphics card"
    }
    if ($r.WheaCorrected -gt 0) {
        & $add 'INFO' "$($r.WheaCorrected) corrected hardware error(s) - Windows fixed them, but many of them can mean an unstable overclock / XMP or a PCIe device problem"
    }

    # ---- Apps ----
    & $add 'HEAD' 'Apps that crashed or froze'
    $apps = @($r.TopCrashingApps)
    if ($apps.Count -eq 0) {
        & $add 'OK' "No app crashes or freezes logged in the last $days days"
    } else {
        foreach ($a in $apps) {
            & $add 'INFO' ("  {0} - {1} crash(es), {2} freeze(s)" -f $a.Name, $a.Crashes, $a.Hangs)
        }
        & $add 'INFO' "  Updating or reinstalling an app that crashes a lot usually fixes it"
    }

    # ---- Reliability score ----
    & $add 'HEAD' 'Reliability score'
    if ($null -eq $r.StabilityIndex) {
        & $add 'INFO' "Not available on this PC (Windows isn't recording it)"
    } else {
        $st = 'WARN'
        if ($r.StabilityIndex -ge 8) { $st = 'OK' } elseif ($r.StabilityIndex -ge 5) { $st = 'INFO' }
        & $add $st "$($r.StabilityIndex) out of 10 (Windows' own rating) - for details type 'perfmon /rel' in the Start menu"
    }

    # ---- Print ----
    $outLines = New-Object System.Collections.Generic.List[string]
    foreach ($l in $lines) {
        switch ($l.Status) {
            'HEAD' { Write-Host ""; Write-Host "   $($l.Text)" -ForegroundColor White; $outLines.Add(''); $outLines.Add($l.Text) }
            'OK'   { Write-Host "   [OK] $($l.Text)" -ForegroundColor Green;  $outLines.Add("[OK] $($l.Text)") }
            'WARN' { Write-Host "   [!!] $($l.Text)" -ForegroundColor Yellow; $outLines.Add("[!!] $($l.Text)") }
            default { Write-Host "        $($l.Text)" -ForegroundColor Gray; $outLines.Add("     $($l.Text)") }
        }
    }
    Write-Log "Crash report: $($r.BlueScreenCount) blue screen(s), $($r.UnexpectedShutdowns) unexpected shutdown(s), $($r.GpuDriverResets) GPU reset(s), $($r.WheaFatal) fatal / $($r.WheaCorrected) corrected hardware error(s)"

    # ---- Save ----
    $file = Join-Path $Script:DataDir ("crash_report_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
    $header = @(
        "Lerxna Optimizer v$($Script:Version) - crash and freeze report ($(Get-Date -Format 'yyyy-MM-dd HH:mm'))"
        "Covers the last $days days. Read from the Windows event logs; nothing was changed."
    )
    try {
        Set-Content -LiteralPath $file -Value (@($header) + @($outLines)) -Encoding UTF8 -ErrorAction Stop
        $Script:LastCrashReportFile = $file
        Write-Host ""
        Done "Report saved to: $file"
    } catch { Write-Log "CRASH report could not be saved: $($_.Exception.Message)" }

    # ---- Follow-up suggestions ----
    $codes = @($r.BlueScreens | ForEach-Object { ConvertFrom-BugcheckCode $_.Code })
    $memorySeen = @($codes | Where-Object { $_ -eq 0x1A -or $_ -eq 0x50 -or $_ -eq 0x124 }).Count -gt 0
    $sfcSeen    = @($codes | Where-Object { $_ -eq 0xEF }).Count -gt 0
    if ($sfcSeen) {
        Info "Stop code 0xEF usually means damaged Windows system files: run the SFC repair in main menu option 4 (Clean junk files / repair Windows)."
    }
    if ($memorySeen) {
        if ($Script:Preview) {
            Info "(Preview) Would offer to open Windows Memory Diagnostic to test your RAM."
        } elseif (-not $Script:NonInteractive) {
            if (Ask 'Open Windows Memory Diagnostic now? (it restarts the PC to test RAM - you choose when)' 'CHOICE' 'This only opens the tool. It asks whether to restart now or check on the next restart.') {
                try { Start-Process -FilePath 'mdsched.exe' -ErrorAction Stop; Done 'Opened Windows Memory Diagnostic' }
                catch { Warn "Couldn't open Windows Memory Diagnostic: $($_.Exception.Message)" }
            }
        }
    }
}

# Automated checks for the self-test (read-only). Returns the number of failures.
function Test-CrashReport {
    $fails = 0
    $check = {
        param([string]$Name, [scriptblock]$Block)
        $ok = $false
        try { $ok = [bool](& $Block) } catch { $Name = "$Name ($($_.Exception.Message))" }
        Write-TestResult $ok "Crash report: $Name"
        if ($ok) { return 0 } else { return 1 }
    }

    $fails += & $check 'Get-CrashReport returns numeric counts' {
        $r = Get-CrashReport
        if ($null -eq $r) { throw 'returned nothing' }
        foreach ($p in 'BlueScreenCount','MinidumpCount','MinidumpTotal','UnexpectedShutdowns','PowerLossOrFreeze','GpuDriverResets','WheaFatal','WheaCorrected') {
            if ($r.$p -isnot [int]) { throw "$p is not a number" }
        }
        if (-not ($r.MinidumpTotal -is [int] -and $r.MinidumpCount -le $r.MinidumpTotal)) { throw 'recent crash dumps are more than the total' }
        if (@($r.BlueScreens).Count -ne $r.BlueScreenCount) { throw 'blue screen list does not match its count' }
        if (@($r.TopCrashingApps).Count -gt 5) { throw 'more than 5 top apps' }
        Write-Host ("         {0} blue screen(s), {1} unexpected shutdown(s), {2} GPU reset(s), {3}/{4} fatal/corrected hardware error(s), stability {5}" -f $r.BlueScreenCount, $r.UnexpectedShutdowns, $r.GpuDriverResets, $r.WheaFatal, $r.WheaCorrected, $r.StabilityIndex)
        $true
    }
    $fails += & $check 'hardware errors are classified by severity (.Level)' {
        $src = (Get-Command Get-CrashReport -ErrorAction Stop).ScriptBlock.ToString()
        if ($src -notmatch '\$e\.Level') { throw 'Get-CrashReport does not read the event level' }
        $true
    }
    $fails += & $check "advice for 0x00000116 mentions GPU"      { (Get-BugcheckAdvice '0x00000116') -match 'GPU' }
    $fails += & $check "advice for 0x00000124 mentions Hardware" { (Get-BugcheckAdvice '0x00000124') -match 'Hardware' }
    $fails += & $check "advice for 0x1a mentions RAM"            { (Get-BugcheckAdvice '0x1a') -match 'RAM' }
    $fails += & $check "advice for 0x1000007E mentions driver"   { (Get-BugcheckAdvice '0x1000007E') -match 'driver' }
    $fails += & $check "advice for an unknown code says look up" { (Get-BugcheckAdvice '0x000000C5') -match 'Look up stop code 0x000000C5' }
    $fails += & $check "stop code read from bugcheck text" {
        (Get-BugcheckCodeFromText 'The computer has rebooted from a bugcheck.  The bugcheck was: 0x00000124 (0x0000000000000000, 0x0000000000000000, 0x0000000000000000, 0x0000000000000000).') -eq '0x00000124'
    }
    $fails += & $check "no stop code in plain text gives ''"     { (Get-BugcheckCodeFromText 'no code here') -eq '' }
    $fails += & $check 'Get-CrashHealthChecks runs' {
        $h = @(Get-CrashHealthChecks)
        foreach ($c in $h) { if (@('OK','WARN','INFO') -notcontains $c.Status -or -not $c.Text) { throw "bad item: $($c.Status) $($c.Text)" } }
        $true
    }
    $fails += & $check 'Show-CrashReport runs and saves a report' {
        $Script:LastCrashReportFile = $null
        Show-CrashReport | Out-Null
        $f = $Script:LastCrashReportFile
        if (-not $f -or -not (Test-Path -LiteralPath $f)) { throw 'no report file was saved' }
        Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue
        $true
    }
    return [int]$fails
}

# ============================================================
# TWEAK DRIFT CHECK ("Did Windows undo my tweaks?")
# Big Windows updates quietly put some settings back (ads, telemetry,
# Widgets, Edge...). Every undo journal entry also stores what the tweak
# SET (the New* fields), so we can see which settings Windows changed
# back and re-apply just those tweaks. Undo still goes back to the true
# originals: re-applying a tweak never overwrites the Old* fields
# (Start-TweakRecord reuses the existing record, Save-JournalChange keeps
# the first entry for each setting and only refreshes its New* fields).
# ============================================================

# Is this change still the way the tweak set it?
# $true = yes, $false = something changed it back, $null = can't tell
# (journal from an older version without New* fields, notes, created plans,
# or the service/task/plan isn't there anymore)
function Test-ChangeStillApplied {
    param($Change)
    if ($null -eq $Change) { return $null }
    switch ([string]$Change.Kind) {
        'Reg' {
            if ($null -eq $Change.NewExists) { return $null }
            $now = Get-RegState $Change.Path $Change.Name
            if ([bool]$Change.NewExists) {
                if (-not $Change.NewKind) { return $null }
                return [bool]($now.Exists -and $now.Kind -eq $Change.NewKind -and
                              (Test-RegDataEqual $now.Value (ConvertTo-RegData $Change.NewValue $Change.NewKind) $Change.NewKind))
            }
            return (-not $now.Exists)
        }
        'Service' {
            if ($null -eq $Change.NewStart) { return $null }
            $now = Get-ServiceState $Change.Name
            if ($null -eq $now) { return $null }
            return ([int]$now.Start -eq [int]$Change.NewStart)
        }
        'Task' {
            # Tweaks only ever disable tasks
            if (-not (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue)) { return $null }
            $t = $null
            try { $t = Get-ScheduledTask -TaskPath $Change.TaskPath -TaskName $Change.TaskName -ErrorAction Stop | Select-Object -First 1 } catch {}
            if ($null -eq $t) { return $null }
            return ([string]$t.State -eq 'Disabled')
        }
        'Power' {
            if (-not $Change.NewScheme) { return $null }
            $cur = Get-ActivePowerScheme
            if ($null -eq $cur) { return $null }
            return ([string]$cur.Guid -eq [string]$Change.NewScheme)
        }
        'PowerValue' {
            if ($null -eq $Change.NewAC) { return $null }
            if (-not (Test-PowerSchemeListed $Change.Scheme)) { return $null }
            $v = Get-PowerValueAC $Change.Scheme (Get-PowerValueSub $Change) $Change.Setting
            if ($null -eq $v) { return $null }
            return ([int64]$v -eq [int64]$Change.NewAC)
        }
        'Hibernate' {
            if ($null -eq $Change.NewOn) { return $null }
            return ((Get-HibernateOn) -eq [bool]$Change.NewOn)
        }
        default { return $null }
    }
    return $null
}

# One line saying what a changed-back setting is now, e.g. "HKCU\...\X is 1 (0x1) again".
# -Restored: the Test-ChangeRestored result if the caller already has it.
# "is now X" lines (a third value, not the original) get a note that it may have been the user.
function Get-DriftText {
    param($Change, $Restored = $null)
    $back = $false
    if ($null -ne $Restored) { $back = [bool]$Restored }
    else { try { $back = [bool](Test-ChangeRestored $Change) } catch {} }
    # "again" = back to the value it had before the tweak; "now" = something else
    $is = if ($back) { 'is {0} again' } else { 'is now {0}' }
    $text = $null
    switch ([string]$Change.Kind) {
        'Reg' {
            $label = Get-RegLabel $Change.Path $Change.Name
            $text = "$label " + ($is -f (Format-RegState (Get-RegState $Change.Path $Change.Name)))
        }
        'Service' {
            $st = Get-ServiceState $Change.Name
            $now = if ($st) { Format-StartType $st } else { 'missing' }
            $text = "service $($Change.Name) " + ($is -f $now)
        }
        'Task'  { $text = "scheduled task $($Change.TaskPath)$($Change.TaskName) " + ($is -f 'enabled') }
        'Power' {
            $cur = Get-ActivePowerScheme
            $now = if ($cur) { $cur.Name } else { 'unknown' }
            $text = 'the power plan ' + ($is -f $now)
        }
        'PowerValue' {
            $what = Get-PowerValueLabel $Change.Setting
            $now = Format-PowerValue $Change.Setting (Get-PowerValueAC $Change.Scheme (Get-PowerValueSub $Change) $Change.Setting)
            $text = "$what (plugged in) " + ($is -f $now)
        }
        'Hibernate' {
            $now = if (Get-HibernateOn) { 'on' } else { 'off' }
            $text = 'hibernation ' + ($is -f $now)
        }
        'WakeDevice' { return [string](Get-WakeDeviceDriftText $Change $back) }
        default { return [string](Get-ChangeDescription $Change) }
    }
    if (-not $back) { $text += $Script:DriftMineSuffix }
    return [string]$text
}

# Which applied tweaks did something change back? One object per tweak:
# @{ Title; Count; Details = string[]; Mine; Build; Date }, in journal order (last applied last).
# Mine = how many of those settings now have a third value (not the original one),
# i.e. someone picked a different setting - maybe the user.
# Records that aren't tweaks ($Script:DriftIgnoreTitles, or only notes) are skipped.
# -Fast only reads the registry and services (no powercfg / Task Scheduler), for the PC report.
function Get-TweakDrift {
    param([switch]$Fast)
    $journal = @(Get-TweakJournal)
    if ($journal.Count -eq 0) { return }
    $slow = @('Task', 'Power', 'PowerValue')

    # When two tweaks touched the same setting, only the one applied LAST counts
    $winner = @{}
    for ($i = 0; $i -lt $journal.Count; $i++) {
        $changes = @($journal[$i].Changes | Where-Object { $_ })
        for ($j = 0; $j -lt $changes.Count; $j++) {
            $id = [string]$changes[$j].Id
            if (-not $id) { $id = [string](Get-ChangeId $changes[$j]) }
            $winner[$id] = @{ Record = $i; Change = $j }
        }
    }

    $ignore = @($Script:DriftIgnoreTitles)
    $result = [System.Collections.Generic.List[object]]::new()
    for ($i = 0; $i -lt $journal.Count; $i++) {
        $r = $journal[$i]
        if ($ignore -contains [string]$r.Title) { continue }
        $changes = @($r.Changes | Where-Object { $_ })
        if (@($changes | Where-Object { [string]$_.Kind -ne 'Note' }).Count -eq 0) { continue }
        $details = New-Object System.Collections.Generic.List[string]
        $mine = 0
        for ($j = 0; $j -lt $changes.Count; $j++) {
            $c = $changes[$j]
            $id = [string]$c.Id
            if (-not $id) { $id = [string](Get-ChangeId $c) }
            $w = $winner[$id]
            if ($w.Record -ne $i -or $w.Change -ne $j) { continue }
            if ($Fast -and ($slow -contains [string]$c.Kind)) { continue }
            $applied = $null
            try { $applied = Test-ChangeStillApplied $c } catch { $applied = $null }
            if ($null -eq $applied -or $applied) { continue }
            # Back to the original value (Windows / an app reset it) or a third value (maybe the user)?
            $back = $false
            try { $back = [bool](Test-ChangeRestored $c) } catch { $back = $false }
            if (-not $back) { $mine++ }
            $text = ''
            try { $text = [string](Get-DriftText $c $back) } catch { $text = [string]$c.Id }
            $details.Add($text)
        }
        if ($details.Count -gt 0) {
            $result.Add([pscustomobject]@{
                Title = [string]$r.Title; Count = $details.Count; Details = $details.ToArray(); Mine = $mine; Build = $r.Build; Date = $r.Date
            })
        }
    }
    Write-Log ("DRIFT {0} of {1} tweak(s) changed back{2}" -f $result.Count, $journal.Count, $(if ($Fast) { ' (quick check)' } else { '' }))
    return $result.ToArray()
}

# PC check-up: "Did Windows undo my tweaks?"
function Invoke-DriftCheck {
    Section "Did Windows undo my tweaks?"
    $journal = @(Get-TweakJournal)
    if ($journal.Count -eq 0) { Info "No tweaks applied yet."; return }
    Info "Checking the $($journal.Count) tweak(s) you applied..."
    $drift = @(Get-TweakDrift)
    if ($drift.Count -eq 0) { Done "All your tweaks are still in place."; return }

    $total = 0
    foreach ($d in $drift) { $total += [int]$d.Count }
    $names = @($drift | ForEach-Object { "$($_.Title) ($($_.Count))" }) -join ', '
    Warn ("{0} setting(s) in {1} tweak(s) were changed back (by a Windows update, another app or you): {2}" -f $total, $drift.Count, $names)

    $curBuild = 0
    if ($Script:Sys -and $Script:Sys.Build) { $curBuild = [int]$Script:Sys.Build } elseif ($OSBuild) { $curBuild = [int]$OSBuild }
    $oldBuilds = @($drift | Where-Object { $_.Build -and $curBuild -and ([int]$_.Build -ne $curBuild) } |
                   ForEach-Object { [int]$_.Build } | Sort-Object -Unique)
    if ($oldBuilds.Count -gt 0) {
        Info ("Your Windows was updated from build {0} to {1} since then - big updates often put settings back." -f ($oldBuilds -join '/'), $curBuild)
    }
    foreach ($d in $drift) {
        Write-Host ""
        Write-Host "   $($d.Title):" -ForegroundColor White
        foreach ($line in @($d.Details)) { Write-Host "     - $line" -ForegroundColor Gray }
    }

    if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
    Initialize-Tweaks | Out-Null
    # $safe: can be re-applied from here. $manual: removes apps / repair / needs care - never re-run from here.
    $safe   = [System.Collections.Generic.List[object]]::new()
    $manual = New-Object System.Collections.Generic.List[string]
    $cant   = New-Object System.Collections.Generic.List[string]
    foreach ($d in $drift) {
        $t = Get-DriftTweak $d.Title
        if (-not $t) { $cant.Add([string]$d.Title); continue }
        if (Test-DriftReapplySafe $t) { $safe.Add([pscustomobject]@{ Tweak = $t; Title = [string]$d.Title; Mine = ([int]$d.Mine -gt 0) }) }
        else {
            # Say why it isn't re-applied: app removal, a repair tweak, or one with a warning
            $why = 'it needs care - see its warning'
            if ($t.Interactive -or [string]$t.Title -match '^Remove ') { $why = 'it removes apps' }
            elseif ([string]$t.Cat -eq 'Fix problems found on your PC') { $why = 'it changes Windows repair settings' }
            $manual.Add("$($d.Title) - not re-applied automatically ($why)")
        }
    }
    if ($cant.Count -gt 0 -or $manual.Count -gt 0) { Write-Host "" }
    foreach ($c in $cant) { Info "$c - can't re-apply (no longer applies to this PC)" }
    foreach ($m in $manual) { Info "$m. Re-apply it from System tweaks (option 2) if you want." }
    if ($safe.Count -eq 0) { return }

    $note = "Only puts back what the tweaks set. Undo still takes your PC back to how it was before."
    if ($Script:Preview) { $note += "`nPreview mode: this only shows what would change." }
    $selected = [System.Collections.Generic.List[object]]::new()
    if ($safe.Count -eq 1) {
        $one = $safe[0]
        $tag = 'REC'
        if ($one.Mine) { $tag = 'CHOICE'; $note = "Some of it may have been changed by you.`n" + $note }
        if (Ask "Re-apply '$($one.Title)'?" $tag $note) { $selected.Add($one) }
    } else {
        $anyMine = @($safe | Where-Object { $_.Mine }).Count -gt 0
        Write-Host ""
        Write-Host "   Tweaks that can be re-applied:" -ForegroundColor White
        for ($i = 0; $i -lt $safe.Count; $i++) {
            $mark = ''
            if ($safe[$i].Mine) { $mark = '  (maybe changed by you)' }
            Write-Host ("   {0,3}. {1}{2}" -f ($i + 1), $safe[$i].Title, $mark)
        }
        foreach ($line in ($note -split "`n")) { Write-Host "     $line" -ForegroundColor DarkGray }
        $prompt = '[A] re-apply all, [P] pick, [0] none:'
        if ($anyMine) { $prompt = '[A] re-apply all (except ones you may have changed yourself), [P] pick, [0] none:' }
        $choice = Read-Choice $prompt @('A', 'P', '0')
        if ($choice -eq 'A') {
            foreach ($s in $safe) { if (-not $s.Mine) { $selected.Add($s) } }
        } elseif ($choice -eq 'P') {
            $hint = 'Numbers to re-apply (e.g. 1,3,5-7):'
            if ($anyMine) { $hint = 'Numbers to re-apply (e.g. 1,3,5-7), A = all except ones you may have changed yourself:' }
            foreach ($n in @(Read-DriftPick $hint $safe)) { $selected.Add($safe[$n - 1]) }
        }
    }
    if ($selected.Count -eq 0) { Info "Nothing was changed."; return }

    Write-Host ""
    $done = @()
    foreach ($s in $selected) { Invoke-Tweak $s.Tweak; $done += $s.Title }

    if (-not $Script:Preview) {
        # A re-applied tweak can overlap another one (e.g. both pick a power plan). Only offer to
        # re-apply, once, safe tweaks that were fine before - never ones the user left out above.
        $before = @($drift | ForEach-Object { [string]$_.Title })
        $more = @()
        foreach ($d in @(Get-TweakDrift)) {
            if ($done -contains $d.Title -or $before -contains $d.Title) { continue }
            $t = Get-DriftTweak $d.Title
            if ($t -and (Test-DriftReapplySafe $t)) { $more += $t }
        }
        if ($more.Count -gt 0) {
            $moreNames = @($more | ForEach-Object { $_.Title }) -join ', '
            if (Ask "Re-applying changed a setting that $moreNames also set. Re-apply $moreNames too?" 'REC') {
                Info "Also re-applying: $moreNames"
                foreach ($t in $more) { Invoke-Tweak $t; $done += $t.Title }
            }
        }
    }

    if ($Script:NeedsExplorerRestart) { Restart-Explorer }
    Write-Host ""
    if ($Script:Preview) { Done "Preview finished - nothing was changed."; return }
    $left   = @(Get-TweakDrift)
    $stuck  = @($left | Where-Object { $done -contains $_.Title })
    $notYet = @($left | Where-Object { $done -notcontains $_.Title })
    if ($stuck.Count -eq 0) { Done "The tweak(s) you picked are back in place." }
    else {
        $n = 0
        foreach ($d in $stuck) { $n += [int]$d.Count }
        Warn ("{0} setting(s) are still changed back: {1}. Windows or a policy (e.g. from your organization) keeps resetting them." -f $n, (@($stuck | ForEach-Object { $_.Title }) -join ', '))
    }
    if ($notYet.Count -gt 0) { Info ("Not re-applied: {0}" -f (@($notYet | ForEach-Object { $_.Title }) -join ', ')) }
    if ($Script:NeedsReboot) { Info "Restart your PC so every change takes effect." }
}

# One line for the PC report's tips, or $null. Quick: registry and service reads only.
function Get-DriftTip {
    try {
        if (@(Get-TweakJournal).Count -eq 0) { return $null }
        $drift = @(Get-TweakDrift -Fast)
        if ($drift.Count -eq 0) { return $null }
        $n = 0
        foreach ($d in $drift) { $n += [int]$d.Count }
        return ("{0} setting(s) from {1} of your tweaks were changed back (often by big Windows updates) - 'Did Windows undo my tweaks?' in PC check-up shows which and lets you put them back." -f $n, $drift.Count)
    } catch { return $null }
}

function Test-TweakDrift {
    param([switch]$RoundTrip)
    $fail = 0
    $check = {
        param([bool]$Ok, [string]$Text)
        Write-TestResult $Ok $Text
        if ($Ok) { return 0 } else { return 1 }
    }

    # --- checking the real journal never crashes ---
    $threw = $null
    try { $null = @(Get-TweakDrift) } catch { $threw = $_.Exception.Message }
    $fail += & $check ($null -eq $threw) ('Drift: checking the current undo journal does not throw ' + [string]$threw)
    $threw = $null
    $tip = 'not run'
    try { $tip = Get-DriftTip } catch { $threw = $_.Exception.Message }
    $fail += & $check (($null -eq $threw) -and ($null -eq $tip -or $tip -is [string])) 'Drift: PC report tip does not throw and returns text or nothing'

    # --- Test-ChangeStillApplied on hand-made entries (only reads; the key never exists) ---
    $missing = 'HKCU:\Software\LerxnaOptimizerDriftTest_' + [guid]::NewGuid().ToString('N')
    $regId = ("Reg|{0}|{1}" -f $missing, 'Value').ToLower()
    try {
        $old = [pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $false; OldKind = $null; OldValue = $null; CreatedKey = $null; Id = $regId }
        $fail += & $check ($null -eq (Test-ChangeStillApplied $old)) 'Drift: a registry entry without New* fields (older journal) is "unknown"'
        $svc = [pscustomobject]@{ Kind = 'Service'; Name = 'Spooler'; OldStart = 2; OldDelayed = $false; WasRunning = $true; Id = 'service|spooler' }
        $fail += & $check ($null -eq (Test-ChangeStillApplied $svc)) 'Drift: a service entry without NewStart is "unknown"'
        $others = @(
            [pscustomobject]@{ Kind = 'Note'; Text = 'drift test'; Id = 'Note|drift test' }
            [pscustomobject]@{ Kind = 'PowerSchemeCreated'; Guid = 'bf570316-d480-4f37-906e-fd5887f881c6'; Name = 'x' }
            [pscustomobject]@{ Kind = 'Power'; OldScheme = $Script:BalancedScheme; OldName = 'Balanced' }
            [pscustomobject]@{ Kind = 'PowerValue'; Scheme = $Script:BalancedScheme; Sub = 'SUB_SLEEP'; Setting = 'STANDBYIDLE'; OldAC = 0 }
            [pscustomobject]@{ Kind = 'Hibernate'; WasOn = $true }
        )
        $unknown = @($others | Where-Object { $null -eq (Test-ChangeStillApplied $_) })
        $fail += & $check ($unknown.Count -eq $others.Count) "Drift: notes, created plans and old power/hibernate entries are ""unknown"" ($($unknown.Count) of $($others.Count))"

        $gone = [pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $true; OldKind = 'DWord'; OldValue = 1; CreatedKey = $null; Id = $regId; NewExists = $false }
        $fail += & $check ((Test-ChangeStillApplied $gone) -eq $true) 'Drift: a deleted value that is still missing counts as still applied'
        $set = [pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $false; OldKind = $null; OldValue = $null; CreatedKey = $null; Id = $regId
                                  NewExists = $true; NewKind = 'DWord'; NewValue = 1 }
        $r = Test-ChangeStillApplied $set
        $fail += & $check (($null -ne $r) -and ($r -eq $false)) 'Drift: a set value that is missing now counts as changed back'
    } catch {
        $fail += & $check $false "Drift: Test-ChangeStillApplied crashed: $($_.Exception.Message)"
    }

    # --- risky tweaks (remove apps, Caution, can't round-trip) are never re-applied automatically ---
    try {
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        if (-not $Script:Tweaks) { Initialize-Tweaks | Out-Null }
        foreach ($name in @('Remove OneDrive', 'Remove built-in bloat apps', 'Turn off Memory Integrity')) {
            $t = @($Script:Tweaks | Where-Object { $_.Title -eq $name }) | Select-Object -First 1
            $fail += & $check (($null -ne $t) -and ((Test-DriftReapplySafe $t) -eq $false)) "Drift: '$name' is not re-applied automatically"
        }
        $t = @($Script:Tweaks | Where-Object { $_.Title -eq 'Dark mode' }) | Select-Object -First 1
        $fail += & $check (($null -ne $t) -and ((Test-DriftReapplySafe $t) -eq $true)) "Drift: 'Dark mode' can be re-applied"
        $fail += & $check ((Test-DriftReapplySafe $null) -eq $false) 'Drift: a missing tweak is never re-applied'
    } catch {
        $fail += & $check $false "Drift: re-apply safety checks crashed: $($_.Exception.Message)"
    }

    # --- Get-TweakDrift + Save-JournalChange on a throwaway journal file (no system changes) ---
    $realJournal = $Script:JournalFile
    $realRecord  = $Script:CurrentRecord
    $fake = Join-Path $Script:DataDir ("drifttest_{0}.json" -f [guid]::NewGuid().ToString('N'))
    try {
        $Script:JournalFile = $fake
        $mk = {
            param([string]$Title, [bool]$Exists)
            [pscustomobject]@{
                Title = $Title; Date = '2026-01-01 00:00'; Explorer = $false; Build = 19045
                Changes = @([pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $false; OldKind = $null; OldValue = $null
                                               CreatedKey = $null; Id = $regId; NewExists = $Exists; NewKind = 'DWord'; NewValue = 1 })
            }
        }
        $wantSet  = & $mk 'Drift test A' $true     # wants the value set: it isn't -> changed back
        $wantGone = & $mk 'Drift test B' $false    # wants it missing: it is -> fine

        Save-TweakJournal @($wantSet, $wantGone)
        $d = @(Get-TweakDrift)
        $fail += & $check ($d.Count -eq 0) 'Drift: when two tweaks set the same value, only the last one counts (last one still applied)'

        Save-TweakJournal @($wantGone, $wantSet)
        $d = @(Get-TweakDrift)
        $ok = ($d.Count -eq 1) -and ($d[0].Title -eq 'Drift test A') -and ([int]$d[0].Count -eq 1) -and (@($d[0].Details).Count -eq 1) -and
              ([string]@($d[0].Details)[0] -like '*LerxnaOptimizerDriftTest_*')
        $fail += & $check $ok 'Drift: when the last tweak was changed back it is reported with 1 setting and its registry path'
        $tip = Get-DriftTip
        $fail += & $check (($tip -is [string]) -and ($tip -match '1 setting')) "Drift: PC report tip shows the changed-back setting ($tip)"
        $ok = ($d.Count -eq 1) -and ([int]$d[0].Mine -eq 0) -and ([string]@($d[0].Details)[0] -notlike '*maybe you*')
        $fail += & $check $ok 'Drift: a setting back at its original value is not blamed on the user'

        # The value had 5 before the tweak, the tweak set 1, now it's missing: a third value -> maybe the user
        $third = [pscustomobject]@{
            Title = 'Drift test C'; Date = '2026-01-01 00:00'; Explorer = $false; Build = 19045
            Changes = @([pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $true; OldKind = 'DWord'; OldValue = 5
                                           CreatedKey = $null; Id = $regId; NewExists = $true; NewKind = 'DWord'; NewValue = 1 })
        }
        Save-TweakJournal @($third)
        $d = @(Get-TweakDrift)
        $ok = ($d.Count -eq 1) -and ([int]$d[0].Mine -eq 1) -and ([string]@($d[0].Details)[0] -like '*maybe you*')
        $fail += & $check $ok 'Drift: a setting changed to a third value says someone (maybe you) picked it'

        # Records that aren't tweaks are never reported, even when their setting changed back
        Save-TweakJournal @((& $mk 'Remove Windows.old' $true))
        $d = @(Get-TweakDrift)
        $fail += & $check ($d.Count -eq 0) "Drift: a 'Remove Windows.old' record is not reported as a changed-back tweak"

        $oldStyle = [pscustomobject]@{ Title = 'Drift test old'; Date = '2025-01-01 00:00'; Explorer = $false
                                       Changes = @([pscustomobject]@{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $false; OldKind = $null; OldValue = $null; CreatedKey = $null; Id = $regId }) }
        Save-TweakJournal @($oldStyle)
        $d = @(Get-TweakDrift)
        $fail += & $check (($d.Count -eq 0) -and ($null -eq (Get-DriftTip))) 'Drift: a journal from an older version (no New* fields) reports nothing'

        # Re-applying keeps the ORIGINAL old value and only refreshes the New* fields
        $Script:CurrentRecord = [pscustomobject]@{ Title = 'Drift test A'; Date = 'x'; Explorer = $false; Build = $null
                                                   Changes = @(@($wantSet.Changes)[0]) }
        Save-JournalChange @{ Kind = 'Reg'; Path = $missing; Name = 'Value'; Existed = $true; OldKind = 'DWord'; OldValue = 7; CreatedKey = $null
                              NewExists = $true; NewKind = 'DWord'; NewValue = 2 }
        $rec = @(Get-TweakJournal | Where-Object { $_.Title -eq 'Drift test A' }) | Select-Object -First 1
        $c = $null
        if ($rec) { $c = @($rec.Changes | Where-Object { $_ }) }
        $ok = ($null -ne $c) -and ($c.Count -eq 1) -and ($c[0].Existed -eq $false) -and ($null -eq $c[0].OldValue) -and ([int]$c[0].NewValue -eq 2)
        $fail += & $check $ok 'Drift: re-applying a tweak keeps the original old value and updates the new one'
    } catch {
        $fail += & $check $false "Drift: journal checks crashed: $($_.Exception.Message)"
    } finally {
        $Script:CurrentRecord = $realRecord
        $Script:JournalFile = $realJournal
        Remove-Item -LiteralPath $fake -Force -ErrorAction SilentlyContinue
    }

    # --- the three engine fixes are in place ---
    try {
        $src = (Get-Command Set-PowerValueAC -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check ($src -match "isn't available on this PC") 'Drift: unavailable sleep/hibernate timeouts are left alone'
        $src = (Get-Command Set-PowerScheme -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check ($src -match "throw ""Couldn't switch") 'Drift: a refused power plan switch is a failure, not "not available"'
        $src = (Get-Command Undo-Change -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check ($src -match 'BalancedScheme') 'Drift: Undo falls back to Balanced when the old power plan is gone'
    } catch {
        $fail += & $check $false "Drift: source checks crashed: $($_.Exception.Message)"
    }

    if (-not $RoundTrip) { return [int]$fail }

    # --- -RoundTrip (CI, elevated, throwaway VM): apply, reset one setting, re-apply, undo ---
    $backup     = "$($Script:JournalFile).before-drifttest"
    $hadJournal = Test-Path -LiteralPath $Script:JournalFile
    $moved      = $false
    $oldPreview = $Script:Preview
    $oldNeeds   = $Script:NeedsExplorerRestart
    $nApplied   = $Script:Applied.Count
    $nSkipped   = $Script:Skipped.Count
    $nFailed    = $Script:Failed.Count
    $candidates = @('Dark mode', 'Disable Sticky Keys popup')
    try {
        $Script:Preview = $false
        if ($hadJournal) { Move-Item -LiteralPath $Script:JournalFile -Destination $backup -Force -ErrorAction Stop; $moved = $true }
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        Initialize-Tweaks | Out-Null

        $tweak = $null; $rec = $null; $target = $null
        foreach ($name in $candidates) {
            $t = @($Script:Tweaks | Where-Object { $_.Title -eq $name -and ($null -eq $_.Show -or $_.Show) }) | Select-Object -First 1
            if (-not $t) { continue }
            Invoke-Tweak $t | Out-Null
            $r = @(Get-TweakJournal | Where-Object { $_.Title -eq $name }) | Select-Object -First 1
            if (-not $r) { continue }    # every value was already set on this machine: nothing journaled
            $c = @($r.Changes | Where-Object { $_ -and $_.Kind -eq 'Reg' -and $_.NewExists -eq $true }) | Select-Object -First 1
            if ($c) { $tweak = $t; $rec = $r; $target = $c; break }
            Undo-TweakRecord $r | Out-Null
        }

        if (-not $tweak) {
            Write-TestResult $true "Drift round trip: skipped (note: none of $($candidates -join ', ') changes anything on this machine)"
        } else {
            $title = $tweak.Title
            $fail += & $check ($Script:Failed.Count -eq $nFailed) "Drift round trip: '$title' applied without failing"
            $d0 = @(Get-TweakDrift)
            $fail += & $check ($d0.Count -eq 0) "Drift round trip: right after applying '$title' nothing is reported as changed back"

            # Pretend a Windows update put one setting back
            $label = Get-RegLabel $target.Path $target.Name
            if ($target.Existed) { Write-RegData $target.Path $target.Name (ConvertTo-RegData $target.OldValue $target.OldKind) $target.OldKind }
            else { Remove-RegData $target.Path $target.Name }
            $d1 = @(Get-TweakDrift)
            $ok = ($d1.Count -eq 1) -and ($d1[0].Title -eq $title) -and ([int]$d1[0].Count -eq 1)
            $fail += & $check $ok "Drift round trip: after resetting $label exactly that 1 setting of '$title' is reported"

            $changesBefore = @($rec.Changes | Where-Object { $_ }).Count
            Invoke-Tweak $tweak | Out-Null
            $fail += & $check ($Script:Failed.Count -eq $nFailed) "Drift round trip: re-applying '$title' did not fail"
            $d2 = @(Get-TweakDrift)
            $fail += & $check ($d2.Count -eq 0) 'Drift round trip: after re-applying nothing is reported as changed back'

            $rec2 = @(Get-TweakJournal | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
            $n2 = 0
            if ($rec2) { $n2 = @($rec2.Changes | Where-Object { $_ }).Count }
            $fail += & $check (($null -ne $rec2) -and ($n2 -eq $changesBefore)) "Drift round trip: re-applying added no extra journal entries ($n2 of $changesBefore)"
            if ($rec2) {
                $undoFails = Undo-TweakRecord $rec2
                $bad = @(@($rec2.Changes | Where-Object { $_ }) | Where-Object { -not (Test-ChangeRestored $_) })
                $fail += & $check (([int]$undoFails -eq 0) -and ($bad.Count -eq 0)) "Drift round trip: Undo after re-applying restores all $n2 original value(s)"
                foreach ($b in $bad) { Write-Host "         not restored: $(Get-ChangeDescription $b)" -ForegroundColor Yellow }
            }
        }
    } catch {
        $fail += & $check $false "Drift round trip crashed: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"
    } finally {
        # Only touch the journal if the real one is safely aside (or there wasn't one)
        if ($moved -or -not $hadJournal) {
            try {
                foreach ($r in @(Get-TweakJournal | Where-Object { $candidates -contains $_.Title })) { Undo-TweakRecord $r | Out-Null }
            } catch {}
            if ($moved -and (Test-Path -LiteralPath $backup)) {
                Move-Item -LiteralPath $backup -Destination $Script:JournalFile -Force -ErrorAction SilentlyContinue
            } elseif (-not $hadJournal -and @(Get-TweakJournal).Count -eq 0) {
                Remove-Item -LiteralPath $Script:JournalFile -Force -ErrorAction SilentlyContinue
            }
        }
        $Script:CurrentRecord = $null
        $Script:Preview = $oldPreview
        $Script:NeedsExplorerRestart = $oldNeeds
        if ($Script:Applied.Count -gt $nApplied) { $Script:Applied.RemoveRange($nApplied, $Script:Applied.Count - $nApplied) }
        if ($Script:Skipped.Count -gt $nSkipped) { $Script:Skipped.RemoveRange($nSkipped, $Script:Skipped.Count - $nSkipped) }
        if ($Script:Failed.Count -gt $nFailed)   { $Script:Failed.RemoveRange($nFailed, $Script:Failed.Count - $nFailed) }
    }

    return [int]$fail
}

# ============================================================
# APP UPDATES (winget)
# Lists the apps winget can update and updates the ones you pick.
# Only offered when winget (Microsoft "App Installer") is on the PC.
# App updates can't be undone, so they are not put in the undo
# journal (they are written to the log instead).
# ============================================================
$Script:WingetSupportsNoInteractivity = $false
$Script:WingetListExit = $null
$Script:WingetLastExit = $null

# Full path of winget.exe, or $null. When running elevated winget is
# sometimes not on PATH, so the App Installer package folder (found with
# Get-AppxPackage - listing WindowsApps is usually "Access denied") and
# the per-user app alias are tried too.
function Get-WingetExe {
    $cmd = $null
    try { $cmd = Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 } catch {}
    if ($cmd) {
        $src = [string]$cmd.Source
        if (-not $src) { $src = [string]$cmd.Path }
        if ($src) { return $src }
    }
    if ($Script:Has.Appx) {
        $pkgs = @()
        try { $pkgs = @(Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -ErrorAction SilentlyContinue) } catch { $pkgs = @() }
        $pkgs = @($pkgs | Where-Object { $_ -and $_.InstallLocation })
        if ($pkgs.Count -eq 0) {
            # -AllUsers needs admin; without it this just fails quietly
            try { $pkgs = @(Get-AppxPackage -Name 'Microsoft.DesktopAppInstaller' -AllUsers -ErrorAction SilentlyContinue) } catch { $pkgs = @() }
            $pkgs = @($pkgs | Where-Object { $_ -and $_.InstallLocation })
        }
        # Newest first, compared as versions (as text 1.9 would sort after 1.21)
        $sorted = @($pkgs | Sort-Object -Descending -Property @{ Expression = {
            $v = [version]'0.0'
            try { $v = [version]([string]$_.Version) } catch { $v = [version]'0.0' }
            $v
        } })
        foreach ($pkg in $sorted) {
            $exe = $null
            try { $exe = Join-Path ([string]$pkg.InstallLocation) 'winget.exe' } catch { $exe = $null }
            if ($exe -and (Test-FileExists $exe)) { return [string]$exe }
        }
    }
    if ($env:LOCALAPPDATA) {
        $alias = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-FileExists $alias) { return [string]$alias }
    }
    return $null
}

# winget's version as [version] (major.minor), or $null. Also works out
# whether --disable-interactivity can be used (winget 1.4 and newer).
function Get-WingetVersion {
    param([string]$Exe)
    $Script:WingetSupportsNoInteractivity = $false
    if (-not $Exe) { return $null }
    $ver = $null
    try {
        $text = (@(& $Exe --version 2>$null) | ForEach-Object { [string]$_ }) -join ' '
        if ($text -match 'v?(\d+)\.(\d+)') { $ver = [version]("{0}.{1}" -f $Matches[1], $Matches[2]) }
    } catch { $ver = $null }
    if ($ver -and $ver -ge [version]'1.4') { $Script:WingetSupportsNoInteractivity = $true }
    return $ver
}

# Turns the text table printed by "winget upgrade" into objects
# (Name, Id, Version, Available). Column positions come from the header
# line above the dashes, so it works with translated headers too.
function ConvertFrom-WingetTable {
    param([string[]]$Lines)
    $rows = [System.Collections.Generic.List[object]]::new()
    if (-not $Lines) { return $rows.ToArray() }

    # Progress spinners are redrawn with carriage returns / backspaces: keep only what was written last
    $clean = New-Object System.Collections.Generic.List[string]
    foreach ($raw in $Lines) {
        $l = [string]$raw
        $cr = $l.LastIndexOf([char]13)
        if ($cr -ge 0) { $l = $l.Substring($cr + 1) }
        $bs = $l.LastIndexOf([char]8)
        if ($bs -ge 0) { $l = $l.Substring($bs + 1) }
        $l = $l -replace "$([char]27)\[[0-9;?]*[A-Za-z]", ''
        $clean.Add($l.TrimEnd())
    }

    $dash = -1
    for ($i = 1; $i -lt $clean.Count; $i++) {
        if ($clean[$i] -match '^-{10,}') { $dash = $i; break }
    }
    if ($dash -lt 1) { return $rows.ToArray() }
    $header = $clean[$dash - 1]
    if (-not $header.Trim()) { return $rows.ToArray() }

    # A column starts at 0 and wherever a non-space character follows a space
    $starts = New-Object System.Collections.Generic.List[int]
    $starts.Add(0)
    for ($i = 1; $i -lt $header.Length; $i++) {
        if ($header[$i] -ne ' ' -and $header[$i - 1] -eq ' ') { $starts.Add($i) }
    }
    if ($starts.Count -lt 4) { return $rows.ToArray() }

    for ($r = $dash + 1; $r -lt $clean.Count; $r++) {
        $line = $clean[$r]
        if (-not $line.Trim()) { break }                              # blank line = end of the table
        if ($line -match '^\d+ (upgrades?|package)') { break }        # "3 upgrades available."
        if ($line.Length -le $starts[1]) { break }                    # a sentence, not a table row
        $vals = @()
        for ($c = 0; $c -lt 4; $c++) {
            $s = $starts[$c]
            if ($s -ge $line.Length) { $vals += ''; continue }
            $e = $line.Length
            if ($c + 1 -lt $starts.Count -and $starts[$c + 1] -lt $line.Length) { $e = $starts[$c + 1] }
            $vals += $line.Substring($s, $e - $s).Trim()
        }
        # Ids never contain spaces - anything else is not a package row
        if (-not $vals[1] -or $vals[1] -match '\s') { continue }
        $rows.Add([pscustomobject]@{ Name = $vals[0]; Id = $vals[1]; Version = $vals[2]; Available = $vals[3] })
    }
    return $rows.ToArray()
}

# Asks winget which installed apps have an update. Needs internet.
function Get-WingetUpgrades {
    param([string]$Exe)
    $Script:WingetListExit = $null
    if (-not $Exe) { return @() }
    $wgArgs = @('upgrade', '--accept-source-agreements')
    if ($Script:WingetSupportsNoInteractivity) { $wgArgs += '--disable-interactivity' }
    $oldEnc = $null
    try {
        $oldEnc = [Console]::OutputEncoding
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
    } catch {}
    $lines = @()
    try {
        $lines = @(& $Exe @wgArgs 2>$null | ForEach-Object { [string]$_ })
        $Script:WingetListExit = $LASTEXITCODE
    } catch {
        Write-Log "winget upgrade list failed: $($_.Exception.Message)"
    } finally {
        if ($oldEnc) { try { [Console]::OutputEncoding = $oldEnc } catch {} }
    }
    return @(ConvertFrom-WingetTable -Lines $lines)
}

# PC check-up menu: "Update my apps (winget)"
function Invoke-AppUpdates {
    Section "Update your apps (winget)"
    # Older versions journaled app updates as notes; drop that record from the Undo list
    if (-not $Script:Preview) { Remove-WingetJournalRecord }
    $wgExe = Get-WingetExe
    if (-not $wgExe) {
        Info "winget isn't available on this PC (install 'App Installer' from the Microsoft Store)"
        return
    }
    Get-WingetVersion $wgExe | Out-Null
    if ($Script:Preview) {
        $Script:PreviewLog.Add("")
        $Script:PreviewLog.Add("== App updates (winget) ==")
    }

    Info "Checking for app updates (needs internet)..."
    $apps = @(Get-WingetUpgrades $wgExe)
    if ($apps.Count -eq 0) {
        if ($null -ne $Script:WingetListExit -and $Script:WingetListExit -ne 0) {
            Done "No app updates found."
            Info "If you're not connected to the internet, connect and try again."
        } else {
            Done "All your apps are up to date."
        }
        if ($Script:Preview) { Save-PreviewReport }
        return
    }

    Write-Host ""
    Write-Host "   $($apps.Count) app update(s) available:" -ForegroundColor White
    for ($i = 0; $i -lt $apps.Count; $i++) {
        $a = $apps[$i]
        Write-Host ("   {0,3}. {1}  {2} -> {3}" -f ($i + 1), $a.Name, $a.Version, $a.Available)
    }

    $choice = Read-Choice '[A] update all, [N] pick numbers, [0] skip:' @('A', 'N', '0')
    $selected = @()
    if ($choice -eq 'A') {
        $selected = @($apps)
    } elseif ($choice -eq 'N') {
        Write-Host "  Numbers to update (e.g. 1,3,5-7): " -ForegroundColor White -NoNewline
        $nums = @(Parse-Selection ([string](Read-Host)) $apps.Count)
        foreach ($n in $nums) { $selected += $apps[$n - 1] }
    }
    if ($selected.Count -eq 0) {
        Skip "App updates"
        if ($Script:Preview) { Save-PreviewReport }
        return
    }

    Warn "Close the apps you're updating. Some installers restart the app."
    $okCount = 0
    # App updates can't be undone, so they are not journaled: with no current
    # record, Invoke-Step only runs the update (or prints "would run" in Preview)
    $Script:CurrentRecord = $null
    foreach ($wgApp in $selected) {
        $wgArgs = @('upgrade', '--id', $wgApp.Id, '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements')
        if ($Script:WingetSupportsNoInteractivity) { $wgArgs += '--disable-interactivity' }
        $desc = "Update $($wgApp.Name) ($($wgApp.Version) -> $($wgApp.Available)) with winget - app updates can't be undone automatically"
        $Script:WingetLastExit = $null
        if (-not $Script:Preview) { Pink "     Updating $($wgApp.Name)..." }
        try {
            Invoke-Step $desc {
                & $wgExe @wgArgs | Out-Host
                $Script:WingetLastExit = $LASTEXITCODE
            }
        } catch {
            Write-Log "winget upgrade $($wgApp.Id) failed: $($_.Exception.Message)"
        }
        if ($Script:Preview) { continue }
        $kind = 'Failed'
        if ($null -ne $Script:WingetLastExit) {
            try { $kind = Get-WingetResultKind $Script:WingetLastExit } catch { $kind = 'Failed' }
        }
        Write-Log "winget upgrade $($wgApp.Id) ($($wgApp.Version) -> $($wgApp.Available)): $kind, exit code $($Script:WingetLastExit)"
        switch ($kind) {
            'Updated' {
                $okCount++
                Done "Updated $($wgApp.Name) to $($wgApp.Available)"
            }
            'RestartNeeded' {
                $okCount++
                $Script:NeedsReboot = $true
                Done "Updated $($wgApp.Name) - restart to finish"
            }
            'NotNeeded' {
                Info "$($wgApp.Name): already up to date / no applicable update"
            }
            'InUse' {
                Warn "Close $($wgApp.Name) and try again"
                $Script:Failed.Add("App update: $($wgApp.Name) (app was open)")
            }
            default {
                Warn "couldn't update $($wgApp.Name) - update it from inside the app (some apps refuse to update as administrator)"
                $Script:Failed.Add("App update: $($wgApp.Name)")
            }
        }
    }

    if ($Script:Preview) { Save-PreviewReport; return }
    if ($okCount -gt 0) { $Script:Applied.Add("Updated $okCount app(s) with winget") }
    Write-Host ""
    Done "App updates finished: $okCount of $($selected.Count) updated."
}

# Unit tests for the winget table parser and exit codes (never runs "winget upgrade")
function Test-AppUpdates {
    $fails = 0
    $ell = [string][char]0x2026
    $fmt = '{0,-48}{1,-32}{2,-16}{3,-16}{4}'
    $sample = @(
        '   - \ '
        ("   - `r" + ($fmt -f 'Name', 'Id', 'Version', 'Available', 'Source'))
        ('-' * 118)
        ($fmt -f 'Mozilla Firefox (x64 en-US)', 'Mozilla.Firefox', '120.0', '121.0.1', 'winget')
        ($fmt -f ("Microsoft Visual C++ 2015-2022 Redistributabl" + $ell), 'Microsoft.VCRedist.2015+.x64', '14.38.33135.0', '14.40.33810.0', 'winget')
        ($fmt -f '7-Zip 23.01 (x64)', '7zip.7zip', '23.01', '24.08', 'winget')
        '3 upgrades available.'
        ''
        'The following packages have an upgrade available, but require explicit targeting for upgrade:'
        ($fmt -f 'Name', 'Id', 'Version', 'Available', 'Source')
        ('-' * 118)
        ($fmt -f 'Pinned App', 'Some.PinnedApp', '1.0', '2.0', 'winget')
    )
    $rows = @()
    $threw = $false
    try { $rows = @(ConvertFrom-WingetTable -Lines $sample) } catch { $threw = $true }
    $ok = (-not $threw) -and $rows.Count -eq 3
    Write-TestResult $ok "App updates: winget table parsed into 3 rows (got $($rows.Count))"
    if (-not $ok) { $fails++ }
    if ($rows.Count -eq 3) {
        $ok = ($rows[0].Id -eq 'Mozilla.Firefox' -and $rows[1].Id -eq 'Microsoft.VCRedist.2015+.x64' -and $rows[2].Id -eq '7zip.7zip')
        Write-TestResult $ok "App updates: package Ids read correctly ($(($rows | ForEach-Object { $_.Id }) -join ', '))"
        if (-not $ok) { $fails++ }
        $ok = ($rows[0].Available -eq '121.0.1' -and $rows[1].Available -eq '14.40.33810.0' -and $rows[2].Available -eq '24.08')
        Write-TestResult $ok "App updates: available versions read correctly ($(($rows | ForEach-Object { $_.Available }) -join ', '))"
        if (-not $ok) { $fails++ }
        $ok = ($rows[0].Version -eq '120.0' -and $rows[0].Name -eq 'Mozilla Firefox (x64 en-US)' -and $rows[1].Name.EndsWith($ell))
        Write-TestResult $ok "App updates: names and installed versions read correctly (truncated name kept)"
        if (-not $ok) { $fails++ }
    }

    # Output without a table (nothing to update / winget error) gives no rows
    $none = @()
    $threw = $false
    try {
        $none = @(ConvertFrom-WingetTable -Lines @('   - ', 'No installed package found matching input criteria.'))
        $none += @(ConvertFrom-WingetTable -Lines @())
    } catch { $threw = $true }
    $ok = (-not $threw) -and $none.Count -eq 0
    Write-TestResult $ok "App updates: output without a table gives no rows"
    if (-not $ok) { $fails++ }

    # winget exit codes -> result kind
    $cases = @(
        @{ Code = 0;           Want = 'Updated' }
        @{ Code = -1978335189; Want = 'NotNeeded' }
        @{ Code = -1978334967; Want = 'RestartNeeded' }
        @{ Code = 3010;        Want = 'RestartNeeded' }
        @{ Code = 1641;        Want = 'RestartNeeded' }
        @{ Code = -1978334975; Want = 'InUse' }
        @{ Code = -1978334973; Want = 'InUse' }
        @{ Code = 5;           Want = 'Failed' }
    )
    foreach ($case in $cases) {
        $got = 'error'
        try { $got = Get-WingetResultKind $case.Code } catch { $got = 'error' }
        $ok = ($got -eq $case.Want)
        Write-TestResult $ok "App updates: winget exit code $($case.Code) means $($case.Want) (got $got)"
        if (-not $ok) { $fails++ }
    }

    # App updates are no longer put in the undo journal
    $src = ''
    try { $src = [string](Get-Command Invoke-AppUpdates -CommandType Function -ErrorAction Stop).ScriptBlock } catch { $src = '' }
    $ok = ($src.Length -gt 0 -and $src -notmatch 'Start-TweakRecord')
    Write-TestResult $ok "App updates: Invoke-AppUpdates doesn't start an undo journal record"
    if (-not $ok) { $fails++ }

    # Only a notes-only old record is removed from the journal
    $notesOnly = [pscustomobject]@{ Title = 'App updates (winget)'; Changes = @([pscustomobject]@{ Kind = 'Note'; Text = 'a' }, [pscustomobject]@{ Kind = 'Note'; Text = 'b' }) }
    $mixed = [pscustomobject]@{ Title = 'App updates (winget)'; Changes = @([pscustomobject]@{ Kind = 'Note'; Text = 'a' }, [pscustomobject]@{ Kind = 'Reg'; Path = 'HKCU:\X'; Name = 'Y' }) }
    $ok = ((Test-JournalRecordOnlyNotes $notesOnly) -eq $true -and (Test-JournalRecordOnlyNotes $mixed) -eq $false)
    Write-TestResult $ok "App updates: only an old journal record made of notes is tidied away"
    if (-not $ok) { $fails++ }

    # Only check winget's version on the runner - never list or install updates in a test
    $exe = $null
    try { $exe = Get-WingetExe } catch {}
    if ($exe) {
        $ver = 'error'
        try { $ver = Get-WingetVersion $exe } catch { $ver = 'error' }
        $ok = ($null -eq $ver -or $ver -is [version])
        Write-TestResult $ok "App updates: winget found ($exe), version $(if ($ver) { $ver } else { 'unknown' })"
        if (-not $ok) { $fails++ }
    } else {
        Write-TestResult $true "App updates: winget not found on this PC (the menu option will say so)"
    }
    return [int]$fails
}

# ============================================================
# DISK SPACE REPORT ("Where did my disk space go?")
#  - Get-SpaceReport / Show-SpaceReport : read-only, measures the
#    usual space hogs with a time limit per folder
#  - Invoke-RemoveWindowsOld            : removes the previous
#    Windows version with Disk Cleanup (through the change engine)
# ============================================================
$Script:WindowsOldPath = "$env:SystemDrive\Windows.old"

function Test-WindowsOldExists {
    try { return [System.IO.Directory]::Exists($Script:WindowsOldPath) } catch { return $false }
}

# Adds up file sizes under the given folders, but stops after $Seconds.
# Returns @{ Bytes; Capped; Unreadable } - Capped = $true means "at least this
# much": the time ran out, or some folders couldn't be read (no permission),
# so their files aren't counted. Unreadable = how many folders that was.
function Get-FolderSizeCapped {
    param([string[]]$Paths, [double]$Seconds = 10)
    $total  = [double]0
    $capped = $false
    $unreadable = 0
    $sw     = [Diagnostics.Stopwatch]::StartNew()
    $stack  = New-Object 'System.Collections.Generic.Stack[System.IO.DirectoryInfo]'
    foreach ($p in @($Paths)) {
        if (-not $p) { continue }
        try { if ([System.IO.Directory]::Exists($p)) { $stack.Push((New-Object System.IO.DirectoryInfo -ArgumentList $p)) } } catch {}
    }
    while ($stack.Count -gt 0) {
        if ($sw.Elapsed.TotalSeconds -ge $Seconds) { $capped = $true; break }
        $dir = $stack.Pop()
        $readFailed = $false
        try { foreach ($f in $dir.GetFiles()) { $total += [double]$f.Length } } catch { $readFailed = $true }
        try {
            foreach ($d in $dir.GetDirectories()) {
                # Skip junctions/links so nothing is counted twice (or loops forever)
                if (($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) { $stack.Push($d) }
            }
        } catch { $readFailed = $true }
        if ($readFailed) { $unreadable++ }
    }
    $sw.Stop()
    if ($unreadable -gt 0) { $capped = $true }
    return [pscustomobject]@{ Bytes = $total; Capped = $capped; Unreadable = [int]$unreadable }
}

# Library folders listed in Steam's libraryfolders.vdf (pure function, unit-tested).
# Understands the current format ("path"  "D:\\SteamLibrary" inside numbered blocks)
# and the pre-2021 one ("1"  "D:\\SteamLibrary" directly under "LibraryFolders").
function Get-SteamLibraryPaths {
    param([string]$VdfText)
    $list = New-Object System.Collections.Generic.List[string]
    if (-not $VdfText) { return $list.ToArray() }
    $seen = @{}
    $opts = [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
    foreach ($m in [regex]::Matches($VdfText, '"path"\s+"([^"]+)"|"\d+"\s+"([A-Za-z]:\\[^"]+)"', $opts)) {
        $raw = if ($m.Groups[1].Success) { $m.Groups[1].Value } else { $m.Groups[2].Value }
        $p = ($raw -replace '\\\\', '\').Replace('/', '\')
        if (-not $p) { continue }
        $key = $p.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $list.Add($p)
    }
    return $list.ToArray()
}

# Every Steam "steamapps\common" folder on this PC
function Get-SteamGameFolders {
    $libs = New-Object System.Collections.Generic.List[string]
    $steam = Get-SteamRoot
    if ($steam) {
        $libs.Add($steam)
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-FileExists $vdf) {
            $text = ''
            try { $text = [System.IO.File]::ReadAllText($vdf) } catch {}
            foreach ($l in @(Get-SteamLibraryPaths $text)) { if ($l) { $libs.Add($l) } }
        }
    }
    $seen = @{}
    $result = New-Object System.Collections.Generic.List[string]
    foreach ($l in $libs) {
        $common = Join-Path $l.TrimEnd('\') 'steamapps\common'
        $key = $common.ToLower()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        try { if ([System.IO.Directory]::Exists($common)) { $result.Add($common) } } catch {}
    }
    return $result.ToArray()
}

function New-SpaceItem {
    param([string]$Name, [string]$Path, $Bytes, [string]$Advice, [bool]$Capped = $false)
    return [pscustomobject]@{ Name = $Name; Path = $Path; Bytes = [double]$Bytes; Advice = $Advice; Capped = $Capped }
}

# Read-only: measures the usual places disk space goes. Returns objects
# { Name; Path; Bytes; Advice; Capped } (unsorted). $Seconds is the time
# budget for ALL folders together; a folder that gets no time left is still
# returned, with Bytes 0, Capped $true and NotMeasured $true.
function Get-SpaceReport {
    param([int]$Seconds = 20)
    $items = [System.Collections.Generic.List[object]]::new()

    $oneDriveRoots = @($env:OneDrive, $env:OneDriveConsumer, $env:OneDriveCommercial |
        Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') + '\' } | Select-Object -Unique)

    $folders = [System.Collections.Generic.List[object]]::new()
    $folders.Add(@{ Name = 'Windows.old (previous Windows)'; Path = $Script:WindowsOldPath; User = $false
                    Advice = "Your previous Windows - safe to remove once you're happy with this version (Windows also deletes it by itself after about 10 days)." })
    $userDirs = @(
        @{ Name = 'Downloads'; Path = "$env:USERPROFILE\Downloads"; Advice = 'Check for old installers and files you no longer need.' }
        @{ Name = 'Desktop';   Path = [Environment]::GetFolderPath('Desktop'); Advice = 'Move or delete big files you no longer need.' }
        @{ Name = 'Videos';    Path = [Environment]::GetFolderPath('MyVideos'); Advice = 'Videos are big - move old ones to an external drive.' }
        @{ Name = 'Documents'; Path = [Environment]::GetFolderPath('MyDocuments'); Advice = 'Look for big files you no longer need.' }
    )
    foreach ($u in $userDirs) { $u.User = $true; $folders.Add($u) }
    foreach ($g in @(Get-SteamGameFolders)) {
        $folders.Add(@{ Name = "Steam games ($g)"; Path = $g; User = $false; Advice = "Uninstall games you don't play from the launcher." })
    }
    $folders.Add(@{ Name = 'Epic Games'; Path = "$env:ProgramFiles\Epic Games"; User = $false; Advice = "Uninstall games you don't play from the launcher." })
    $folders.Add(@{ Name = 'Xbox / Game Pass games'; Path = "$env:SystemDrive\XboxGames"; User = $false; Advice = "Uninstall games you don't play from the launcher." })

    # Only folders that exist share the time budget
    $seen = @{}
    $toMeasure = [System.Collections.Generic.List[object]]::new()
    foreach ($f in $folders) {
        $path = [string]$f.Path
        if (-not $path) { continue }
        $key = $path.TrimEnd('\').ToLower()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $exists = $false
        try { $exists = [System.IO.Directory]::Exists($path) } catch {}
        if ($exists) { $toMeasure.Add($f) }
    }

    # One stopwatch for all folders: each gets a fair share of what's left
    # (at least 1 second, but never more than the time remaining)
    $budget = [double][Math]::Max(0, $Seconds)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    for ($i = 0; $i -lt $toMeasure.Count; $i++) {
        $f = $toMeasure[$i]
        $path = [string]$f.Path
        $advice = [string]$f.Advice
        if ($f.User) {
            foreach ($r in $oneDriveRoots) {
                if (($path.TrimEnd('\') + '\').StartsWith($r, [StringComparison]::OrdinalIgnoreCase)) {
                    $advice += ' (includes OneDrive files that may be online-only)'
                    break
                }
            }
        }
        $remaining = $budget - $sw.Elapsed.TotalSeconds
        if ($remaining -lt 0.05) {
            $item = New-SpaceItem $f.Name $path 0 $advice $true
            $item | Add-Member -NotePropertyName NotMeasured -NotePropertyValue $true
            $items.Add($item)
            continue
        }
        $share = [Math]::Min($remaining, [Math]::Max([double]1, $remaining / ($toMeasure.Count - $i)))
        $size = Get-FolderSizeCapped @($path) $share
        $items.Add((New-SpaceItem $f.Name $path $size.Bytes $advice $size.Capped))
    }
    $sw.Stop()

    # Hidden system files
    $sysFiles = @(
        @{ Name = 'Hibernation file (hiberfil.sys)'; File = 'hiberfil.sys'; Advice = 'Turn off hibernation in Performance tweaks to free this.' }
        @{ Name = 'Page file (pagefile.sys)';        File = 'pagefile.sys'; Advice = 'Windows needs this as extra memory - best left alone.' }
    )
    foreach ($sf in $sysFiles) {
        $full = Join-Path $env:SystemDrive $sf.File
        $fi = $null
        try { $fi = Get-Item -Force -LiteralPath $full -ErrorAction Stop } catch {}
        if ($fi) { $items.Add((New-SpaceItem $sf.Name $full $fi.Length $sf.Advice)) }
    }

    # Biggest installed programs (size as reported by the program's installer)
    $progs = @()
    try {
        $progs = @(Get-ItemProperty -Path $Script:UninstallKeys -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -and $_.EstimatedSize -and $_.SystemComponent -ne 1 })
    } catch {}
    $bySize = @{}
    foreach ($p in $progs) {
        $kb = 0
        try { $kb = [double]$p.EstimatedSize } catch { continue }
        if ($kb -le 0) { continue }
        $name = ([string]$p.DisplayName).Trim()
        if (-not $bySize.ContainsKey($name) -or $bySize[$name].KB -lt $kb) {
            $bySize[$name] = @{ KB = $kb; Path = [string]$p.InstallLocation }
        }
    }
    $top = @($bySize.GetEnumerator() | Sort-Object { $_.Value.KB } -Descending | Select-Object -First 10)
    foreach ($e in $top) {
        $items.Add((New-SpaceItem "Program: $($e.Key)" $e.Value.Path ($e.Value.KB * 1KB) 'Uninstall from Settings > Apps if unused.'))
    }

    return $items.ToArray()
}

function Show-SpaceReport {
    param([int]$Seconds = 20, [switch]$NoHeader)
    if ($Script:NonInteractive -and $Seconds -gt 3) { $Seconds = 3 }
    if ($NoHeader) { Write-Host ""; Pink "  Where did my disk space go?" }
    else { Section "Where did my disk space go?" }
    if ($Script:Sys -and $Script:Sys.DiskSizeGB) {
        Write-Host ("  Windows drive ({0}): {1} GB free of {2} GB" -f $env:SystemDrive, $Script:Sys.DiskFreeGB, $Script:Sys.DiskSizeGB) -ForegroundColor Gray
    }
    Write-Host "  Measuring... (up to $Seconds seconds)" -ForegroundColor Gray
    $all = @()
    try { $all = @(Get-SpaceReport -Seconds $Seconds) }
    catch { Warn "Couldn't measure disk space: $($_.Exception.Message)"; return }
    $items = @($all | Where-Object { $_.Bytes -ge 100MB } | Sort-Object Bytes -Descending)
    $notMeasured = @($all | Where-Object { $_.PSObject.Properties['NotMeasured'] -and $_.NotMeasured })
    if ($items.Count -eq 0) {
        Info "Nothing big found."
        if ($notMeasured.Count -gt 0) { Info "Not measured (ran out of time): $(($notMeasured | ForEach-Object { $_.Name }) -join ', ')" }
        return
    }
    Write-Host ""
    foreach ($i in $items) {
        $size = Format-Size $i.Bytes
        if ($i.Capped) { $size = "more than $size" }
        Write-Host ("   {0,-52} {1,18}" -f (Get-Short $i.Name 52), $size) -ForegroundColor White
        if ($i.Advice) { Write-Host "      $($i.Advice)" -ForegroundColor DarkGray }
    }
    Write-Host ""
    if ($notMeasured.Count -gt 0) { Info "Not measured (ran out of time): $(($notMeasured | ForEach-Object { $_.Name }) -join ', ')" }
    if (@($items | Where-Object { $_.Capped }).Count -gt 0) {
        Info "'more than' = the time ran out or some folders couldn't be read, so the real size is bigger."
    }
    Info "Program sizes are what each installer reports; games can show up both as a program and in their game library."
    if (Test-WindowsOldExists) { Info "Lerxna can remove Windows.old for you: main menu option 9 (PC check-up) > 3." }
}

# Removes the previous Windows version (Windows.old) with Disk Cleanup
function Invoke-RemoveWindowsOld {
    Section "Remove Windows.old"
    $cleanmgr = "$env:SystemRoot\System32\cleanmgr.exe"
    $handler  = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Previous Installations'
    if (-not (Test-WindowsOldExists)) { Info "There's no Windows.old folder on this PC - nothing to remove."; return }
    if (-not (Test-FileExists $cleanmgr) -or -not (Test-RegKey $handler)) {
        Warn "Disk Cleanup isn't available on this PC. Use Settings > System > Storage > Temporary files > 'Previous Windows installation(s)' instead."
        return
    }
    $size = Get-FolderSizeCapped @($Script:WindowsOldPath) 10
    $sizeText = Format-Size $size.Bytes
    if ($size.Capped) { $sizeText = "more than $sizeText" }
    Info "Windows.old is using $sizeText."

    if ($Script:Preview) {
        $Script:PreviewLog.Add("")
        $Script:PreviewLog.Add("== Remove Windows.old ==")
    } elseif (-not (Ask "Remove Windows.old? ($sizeText)" 'CAUTION' "You can't go back to your previous Windows version after this")) {
        Skip 'Remove Windows.old'
        return
    }

    Start-TweakRecord 'Remove Windows.old'
    try {
        Set-Reg $handler 'StateFlags0042' 2
        if (-not $Script:Preview) { Pink "     Running Disk Cleanup, this can take several minutes..." }
        Invoke-Step "Remove Windows.old with Disk Cleanup (you can no longer go back to your previous Windows version)" {
            Start-Process "$env:SystemRoot\System32\cleanmgr.exe" '/sagerun:42' -Wait -ErrorAction Stop
        }
        if ($Script:Preview) {
            # Remove-Reg would say "not set" here, since Preview didn't really set it
            Add-PreviewLine 'would delete' "$(Get-RegLabel $handler 'StateFlags0042')   (the Disk Cleanup setting used for this run)"
            Save-PreviewReport
            return
        }
        if (Test-WindowsOldExists) {
            Warn "Disk Cleanup finished, but Windows.old is still there (some files are removed after a restart)."
        } else {
            Done "Windows.old removed - freed about $sizeText."
        }
        $Script:Applied.Add('Remove Windows.old')
    } catch {
        Warn "Removing Windows.old failed: $($_.Exception.Message)"
        $Script:Failed.Add('Remove Windows.old')
    } finally {
        # Clear the one-run Disk Cleanup setting again (also when Disk Cleanup failed), in the
        # same undo record: Undo then has nothing left to do for it, and the "Did Windows undo
        # my tweaks?" check sees it as still applied instead of reporting a false change.
        if (-not $Script:Preview) { try { Remove-Reg $handler 'StateFlags0042' } catch {} }
        $Script:CurrentRecord = $null
    }
}

# Tests: read-only checks, plus (with -RoundTrip) apply/undo of the Storage Sense tweak
function Test-SpaceReport {
    param([switch]$RoundTrip)
    $fails = 0

    # Time cap: 0 seconds must stop straight away and say so
    try {
        $r = Get-FolderSizeCapped @($env:windir) 0
        $ok = ($r.Capped -eq $true) -and ($r.Bytes -is [double])
        Write-TestResult $ok "Space report: folder measuring stops at the time limit"
        if (-not $ok) { $fails++ }
        $r = Get-FolderSizeCapped @("$env:SystemDrive\LerxnaNoSuchFolder_12345") 3
        $ok = ($r.Capped -eq $false) -and ([double]$r.Bytes -eq 0)
        Write-TestResult $ok "Space report: a missing folder measures 0 bytes"
        if (-not $ok) { $fails++ }
        # Folders that can't be read must make the size "more than" (not silently too low)
        $svi = "$env:SystemDrive\System Volume Information"
        $r = Get-FolderSizeCapped @($svi) 3
        $ok = ($r.Unreadable -is [int]) -and (($r.Unreadable -eq 0) -or ($r.Capped -eq $true))
        Write-TestResult $ok "Space report: unreadable folders counted ($($r.Unreadable) in System Volume Information) and mark the size as 'more than'"
        if (-not $ok) { $fails++ }
    } catch { Write-TestResult $false "Space report: folder measuring threw: $($_.Exception.Message)"; $fails++ }

    # Whole report with a 3-second TOTAL budget
    try {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $report = @(Get-SpaceReport -Seconds 3)
        $sw.Stop()
        $bad = @($report | Where-Object { -not ($_.Bytes -is [double]) -or -not $_.Name -or ($null -eq $_.Capped) })
        $ok = ($report.Count -ge 1) -and ($bad.Count -eq 0)
        Write-TestResult $ok ("Space report: {0} item(s) with numeric sizes in {1:N1} s" -f $report.Count, $sw.Elapsed.TotalSeconds)
        if (-not $ok) { $fails++ }
        $ok = $sw.Elapsed.TotalSeconds -lt 10
        Write-TestResult $ok ("Space report: a 3-second budget finished in {0:N1} s (must be under 10 s)" -f $sw.Elapsed.TotalSeconds)
        if (-not $ok) { $fails++ }
        $skipped = @($report | Where-Object { $_.PSObject.Properties['NotMeasured'] -and $_.NotMeasured })
        $ok = (@($skipped | Where-Object { $_.Bytes -ne 0 -or $_.Capped -ne $true })).Count -eq 0
        Write-TestResult $ok "Space report: $($skipped.Count) folder(s) out of time are shown as not measured (0 bytes, 'more than')"
        if (-not $ok) { $fails++ }
    } catch { Write-TestResult $false "Space report threw: $($_.Exception.Message)"; $fails++ }

    # Remove Windows.old must clear its one-run Disk Cleanup setting again
    try {
        $def = [string](Get-Command Invoke-RemoveWindowsOld -CommandType Function -ErrorAction Stop).Definition
        $ok = $def -match 'Remove-Reg\s+\$handler\s+''StateFlags0042'''
        Write-TestResult $ok "Remove Windows.old: clears StateFlags0042 again with Remove-Reg (no false 'Windows undid it' report)"
        if (-not $ok) { $fails++ }
    } catch { Write-TestResult $false "Remove Windows.old source check threw: $($_.Exception.Message)"; $fails++ }

    # Steam libraryfolders.vdf parsing
    try {
        $vdf = @(
            '"libraryfolders"'
            '{'
            "`t" + '"0"'
            "`t{"
            "`t`t" + '"path"' + "`t`t" + '"C:\\Program Files (x86)\\Steam"'
            "`t`t" + '"label"' + "`t`t" + '""'
            "`t}"
            "`t" + '"1"'
            "`t{"
            "`t`t" + '"path"' + "`t`t" + '"D:\\SteamLibrary"'
            "`t}"
            '}'
        ) -join "`n"
        $libs = @(Get-SteamLibraryPaths $vdf)
        $ok = ($libs.Count -eq 2) -and ($libs[0] -eq 'C:\Program Files (x86)\Steam') -and ($libs[1] -eq 'D:\SteamLibrary')
        Write-TestResult $ok "Space report: Steam library list parsed ($($libs -join '; '))"
        if (-not $ok) { $fails++ }
        $ok = (@(Get-SteamLibraryPaths '')).Count -eq 0
        Write-TestResult $ok "Space report: empty Steam library file gives no libraries"
        if (-not $ok) { $fails++ }
    } catch { Write-TestResult $false "Space report: Steam parsing threw: $($_.Exception.Message)"; $fails++ }

    if ($RoundTrip) {
        $title = 'Automatic cleanup (Storage Sense)'
        $sp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
        $rec = $null
        $undone = $false
        try {
            if (-not $Script:Tweaks -and $Script:Sys) { Initialize-Tweaks }
            $t = @($Script:Tweaks | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
            if (-not $t) { throw "tweak '$title' not found" }
            if (@(Get-TweakJournal | Where-Object { $_.Title -eq $title }).Count -gt 0) {
                # Don't touch a real undo record the user has for this tweak
                Write-TestResult $true "Storage Sense round trip skipped (the undo journal already has this tweak)"
            } else {
                Start-TweakRecord $title
                $rec = $Script:CurrentRecord
                & $t.Action | Out-Null
                $rec = $Script:CurrentRecord
                $Script:CurrentRecord = $null
                $on = Get-RegValue $sp '01'
                $ok = ($null -ne $on) -and ([int]$on -eq 1)
                Write-TestResult $ok "Storage Sense: turned on ('01' = 1)"
                if (-not $ok) { $fails++ }
                if ($rec) {
                    $changes = @($rec.Changes | Where-Object { $_ })
                    $undoFails = [int](Undo-TweakRecord $rec)
                    $undone = $true
                    $ok = ($undoFails -eq 0)
                    Write-TestResult $ok "Storage Sense: undo ran without errors"
                    if (-not $ok) { $fails++ }
                    foreach ($c in $changes) {
                        $ok = [bool](Test-ChangeRestored $c)
                        Write-TestResult $ok "Storage Sense restored: $(Get-ChangeDescription $c)"
                        if (-not $ok) { $fails++ }
                    }
                } else {
                    Write-TestResult $false "Storage Sense: no undo record was started"
                    $fails++
                }
            }
        } catch {
            Write-TestResult $false "Storage Sense round trip threw: $($_.Exception.Message)"
            $fails++
        } finally {
            $Script:CurrentRecord = $null
            if ($rec -and -not $undone) { try { Undo-TweakRecord $rec | Out-Null } catch {} }
        }
    }

    return [int]$fails
}

# ============================================================
# REPAIR: FIX WHAT OTHER TOOLS BROKE
# Many "debloat" scripts from videos turn off Windows Update,
# Defender, UAC or services Windows needs. Get-RepairState finds
# that, and the tweaks in the 'Fix problems found on your PC'
# category turn it back on. Each one only shows up when the
# problem really exists, so on a healthy PC the category is empty.
# Every change goes through the change engine (Preview + Undo work).
# ============================================================
$Script:RepairWUKey  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$Script:RepairAUKey  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'
$Script:RepairUacKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'

# Policy values that turn Windows Update off when set to 1
$Script:RepairWUPolicies = @(
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; N = 'NoAutoUpdate';               L = 'automatic updates turned off by policy' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate';    N = 'DisableWindowsUpdateAccess'; L = 'access to Windows Update blocked by policy' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate';    N = 'SetDisableUXWUAccess';       L = 'Windows Update settings page blocked by policy' }
)

# Policy values that turn Defender off when set to 1
$Script:RepairDefenderPolicies = @(
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender';                         N = 'DisableAntiSpyware' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection';    N = 'DisableRealtimeMonitoring' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection';    N = 'DisableBehaviorMonitoring' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection';    N = 'DisableOnAccessProtection' }
    @{ K = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Real-Time Protection';    N = 'DisableIOAVProtection' }
)

# Services Windows needs, and the startup type Windows uses for them by default
$Script:RepairServiceList = @(
    @{ N = 'Audiosrv';             L = 'Windows Audio';                  T = 'Automatic'; Need = '' }
    @{ N = 'AudioEndpointBuilder'; L = 'Windows Audio Endpoint Builder'; T = 'Automatic'; Need = '' }
    @{ N = 'WlanSvc';              L = 'WLAN AutoConfig (Wi-Fi)';        T = 'Automatic'; Need = 'Wifi' }
    @{ N = 'bthserv';              L = 'Bluetooth Support Service';      T = 'Manual';    Need = 'Bluetooth' }
    @{ N = 'Spooler';              L = 'Print Spooler';                  T = 'Automatic'; Need = '' }
)

# Is a registry value set to exactly this value?
function Test-RepairRegValue {
    param([string]$Path, [string]$Name, $Value)
    $st = Get-RegState $Path $Name
    return [bool]($st.Exists -and $null -ne $st.Value -and ([string]$st.Value) -eq ([string]$Value))
}

# Domain-joined or Azure AD (Entra) joined: IT sets update/antivirus policies on purpose
function Test-RepairManaged {
    try {
        $cs = @(Get-CimSafe 'Win32_ComputerSystem') | Select-Object -First 1
        if ($cs -and $cs.PartOfDomain -eq $true) { return $true }
    } catch {}
    try {
        if (Get-Command dsregcmd.exe -ErrorAction SilentlyContinue) {
            $out = (@(& dsregcmd.exe /status 2>$null) | ForEach-Object { [string]$_ }) -join "`n"
            if ($out -match 'AzureAdJoined\s*:\s*YES') { return $true }
        }
    } catch {}
    return $false
}

# UseWUServer = 1 pointing at no server or at this PC itself = updates can never download
function Test-RepairFakeWUServer {
    if (-not (Test-RepairRegValue $Script:RepairAUKey 'UseWUServer' 1)) { return $false }
    $server = [string](Get-RegValue $Script:RepairWUKey 'WUServer')
    return [bool]([string]::IsNullOrWhiteSpace($server) -or $server -match 'localhost|127\.0\.0\.1|0\.0\.0\.0')
}

function Test-RepairHasWifi {
    if (-not (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue)) { return $false }
    try {
        return (@(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.NdisPhysicalMedium -eq 9 }).Count -gt 0)
    } catch { return $false }
}

function Test-RepairHasBluetooth {
    if (-not (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue)) { return $false }
    try {
        return (@(Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue | Where-Object { $_ }).Count -gt 0)
    } catch { return $false }
}

# Names of enabled antivirus products that aren't Defender (none on Windows Server / no data)
function Get-RepairOtherAV {
    $names = @()
    try {
        foreach ($av in @(Get-CimSafe 'AntiVirusProduct' -Namespace 'root/SecurityCenter2')) {
            if (-not $av) { continue }
            $name = ([string]$av.displayName).Trim()
            if (-not $name -or $name -match 'Defender') { continue }
            # Same productState decoder as the health check. If it can't be read,
            # assume the product is on (the safe choice).
            $on = $true
            try { if ($null -ne $av.productState) { $on = [bool](ConvertFrom-AvProductState ([int]$av.productState)).RealTimeOn } } catch {}
            if ($on) { $names += $name }
        }
    } catch {}
    return $names
}

# The applicable services (hashtables from RepairServiceList) that are Disabled right now
function Get-RepairServiceTargets {
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($svc in $Script:RepairServiceList) {
        $ss = Get-ServiceState $svc.N
        if (-not $ss -or $ss.Start -ne 4) { continue }
        if ($svc.Need -eq 'Wifi' -and -not (Test-RepairHasWifi)) { continue }
        if ($svc.Need -eq 'Bluetooth' -and -not (Test-RepairHasBluetooth)) { continue }
        $list.Add($svc)
    }
    return $list
}

# One look at the PC. Booleans say which repair tweak to show; the arrays say why.
function Get-RepairState {
    $st = @{
        Managed = $false
        WindowsUpdate = $false; WUDetails = @()
        Defender = $false; DefenderPolicies = @(); OtherAV = @()
        UAC = $false; UACDetails = @()
        Services = $false; DisabledServices = @(); DisabledServiceNames = @()
    }

    # ---- Windows Update ----
    try {
        foreach ($svc in @('wuauserv', 'BITS')) {
            $ss = Get-ServiceState $svc
            if ($ss -and $ss.Start -eq 4) { $st.WUDetails += "service $svc is disabled" }
        }
        foreach ($p in $Script:RepairWUPolicies) {
            if (Test-RepairRegValue $p.K $p.N 1) { $st.WUDetails += "$($p.L) ($($p.N) = 1)" }
        }
        if (Test-RepairFakeWUServer) { $st.WUDetails += 'updates are pointed at a fake update server (UseWUServer)' }
    } catch { Write-Log "REPAIR update check failed: $($_.Exception.Message)" }

    # ---- Defender ----
    try {
        foreach ($p in $Script:RepairDefenderPolicies) {
            if (Test-RepairRegValue $p.K $p.N 1) { $st.DefenderPolicies += "$($p.N) = 1" }
        }
    } catch { Write-Log "REPAIR defender check failed: $($_.Exception.Message)" }

    # Only ask the (slower) "is this PC managed by IT?" question when it matters
    if ($st.WUDetails.Count -gt 0 -or $st.DefenderPolicies.Count -gt 0) { $st.Managed = [bool](Test-RepairManaged) }
    if ($st.DefenderPolicies.Count -gt 0) { $st.OtherAV = @(Get-RepairOtherAV) }
    $st.WindowsUpdate = [bool](-not $st.Managed -and $st.WUDetails.Count -gt 0)
    $st.Defender      = [bool](-not $st.Managed -and $st.DefenderPolicies.Count -gt 0 -and $st.OtherAV.Count -eq 0)

    # ---- UAC ----
    try {
        if (Test-RepairRegValue $Script:RepairUacKey 'EnableLUA' 0) { $st.UACDetails += 'UAC is switched off (EnableLUA = 0)' }
        if (Test-RepairRegValue $Script:RepairUacKey 'ConsentPromptBehaviorAdmin' 0) { $st.UACDetails += 'admin prompts are silently approved (ConsentPromptBehaviorAdmin = 0)' }
    } catch { Write-Log "REPAIR uac check failed: $($_.Exception.Message)" }
    $st.UAC = [bool]($st.UACDetails.Count -gt 0)

    # ---- Essential services ----
    try {
        foreach ($svc in @(Get-RepairServiceTargets)) {
            $st.DisabledServices     += $svc.L
            $st.DisabledServiceNames += $svc.N
        }
    } catch { Write-Log "REPAIR service check failed: $($_.Exception.Message)" }
    # Windows Server ships with some of these (e.g. Audio) disabled on purpose,
    # so there it isn't damage done by another tool: don't offer the fix
    $st.Services = [bool]($st.DisabledServiceNames.Count -gt 0 -and -not ($Script:Sys -and $Script:Sys.IsServer))

    return $st
}

# "`nFound: a; b" for a tweak's Note (or nothing)
function Format-RepairFound {
    param($Details)
    $d = @($Details | Where-Object { $_ })
    if ($d.Count -eq 0) { return '' }
    return "`nFound: $($d -join '; ')."
}

function Format-RepairServicesNote {
    param($State)
    $lines = @("Found disabled: $(@($State.DisabledServices) -join ', ').")
    if (@($State.DisabledServiceNames) -contains 'Spooler') {
        $lines += "The Print Spooler is sometimes disabled on purpose for security (PrintNightmare) -"
        $lines += "only turn it on if you print. You'll be asked about it separately."
    }
    $lines += 'The services start again after a restart.'
    return ($lines -join "`n")
}

# ---------------- the repair actions (called by the tweaks) ----------------
function Invoke-RepairWindowsUpdate {
    foreach ($svc in @('wuauserv', 'BITS')) {
        $ss = Get-ServiceState $svc
        if ($ss -and $ss.Start -eq 4) { Set-ServiceStartup $svc 'Manual' }
    }
    foreach ($p in $Script:RepairWUPolicies) {
        if (Test-RepairRegValue $p.K $p.N 1) { Remove-Reg $p.K $p.N }
    }
    if (Test-RepairFakeWUServer) {
        Remove-Reg $Script:RepairAUKey 'UseWUServer'
        Remove-Reg $Script:RepairWUKey 'WUServer'
    }
}

function Invoke-RepairDefender {
    foreach ($p in $Script:RepairDefenderPolicies) {
        if (Test-RepairRegValue $p.K $p.N 1) { Remove-Reg $p.K $p.N }
    }
}

function Invoke-RepairUAC {
    Set-Reg $Script:RepairUacKey 'EnableLUA' 1
    # Only replace the "never ask" setting; a stricter choice the user made is kept
    if (Test-RepairRegValue $Script:RepairUacKey 'ConsentPromptBehaviorAdmin' 0) {
        Set-Reg $Script:RepairUacKey 'ConsentPromptBehaviorAdmin' 5
    }
}

function Invoke-RepairServices {
    $targets = @(Get-RepairServiceTargets)
    $others  = @($targets | Where-Object { $_.N -ne 'Spooler' })
    foreach ($svc in $targets) {
        if ($svc.N -eq 'Spooler' -and $others.Count -gt 0 -and -not $Script:Preview) {
            # Bundled with other services, so the user gets a say about the spooler on its own
            if (-not (Ask 'Also turn the Print Spooler back on? (only needed if you print)' 'CHOICE' 'It is sometimes disabled on purpose for security (PrintNightmare).')) {
                Skip 'Print Spooler'
                continue
            }
        }
        Set-ServiceStartup $svc.N $svc.T
    }
}

# ---------------- for the PC report ----------------
# One WARN per problem the repair tweaks can fix. The caller adds them to the health list.
# -DefenderActive: Defender still runs (read by the caller's antivirus check), so a
# Defender policy only turns off part of it (or Tamper Protection ignores it)
function Get-RepairHealthChecks {
    param($State = $null, [bool]$DefenderActive = $false)
    $results = [System.Collections.Generic.List[object]]::new()
    try {
        if (-not $State) { $State = Get-RepairState }
        $hint = '(option 2 > Fix problems can fix this)'
        if ($State.WindowsUpdate) { $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "Windows Update is turned off $hint" }) }
        if ($State.Defender) {
            if ($DefenderActive) {
                $found = @($State.DefenderPolicies | Where-Object { $_ }) -join '; '
                $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "Microsoft Defender is on, but a policy turns off part of it (Found: $found) $hint" })
            } else {
                $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "Microsoft Defender is turned off and no other antivirus is running $hint" })
            }
        }
        if ($State.UAC) {
            # UAC itself off (EnableLUA = 0), or only "never ask" for admins (ConsentPromptBehaviorAdmin = 0)
            if ((@($State.UACDetails) -join ' ') -match 'EnableLUA') {
                $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "User Account Control (UAC) is turned off - Microsoft Store apps and Game Pass games won't start, and the PC is less protected $hint" })
            } else {
                $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "User Account Control (UAC) never asks before admin changes - the PC is less protected $hint" })
            }
        }
        if ($State.Services)      { $results.Add([pscustomobject]@{ Status = 'WARN'; Text = "Windows services are disabled: $(@($State.DisabledServices) -join ', ') $hint" }) }
    } catch { Write-Log "REPAIR health check failed: $($_.Exception.Message)" }
    return $results
}

# ---------------- tests ----------------
function Test-RepairCategory {
    param([switch]$RoundTrip)
    $fails = 0
    $cat   = 'Fix problems found on your PC'
    $titles = @('Turn Windows Update back on', 'Turn Microsoft Defender back on', 'Turn User Account Control back on', 'Turn essential services back on', 'Stop pinning Windows to an old version')

    # ---- read-only checks ----
    $state = $null
    try {
        $state = Get-RepairState
        $ok = ($state -is [hashtable])
        foreach ($k in @('Managed', 'WindowsUpdate', 'Defender', 'UAC', 'Services')) {
            if (-not ($state.ContainsKey($k) -and $state[$k] -is [bool])) { $ok = $false }
        }
        foreach ($k in @('WUDetails', 'DefenderPolicies', 'OtherAV', 'UACDetails', 'DisabledServices', 'DisabledServiceNames')) {
            if (-not $state.ContainsKey($k)) { $ok = $false }
        }
        Write-TestResult $ok 'Repair: Get-RepairState returns the expected booleans and details'
        if (-not $ok) { $fails++ }
        $found = @('WindowsUpdate', 'Defender', 'UAC', 'Services' | Where-Object { $state[$_] })
        Write-Host "         repair problems found here: $(if ($found.Count) { $found -join ', ' } else { 'none' })$(if ($state.Managed) { ' (managed PC)' })"
    } catch {
        Write-TestResult $false "Repair: Get-RepairState threw: $($_.Exception.Message)"
        $fails++
    }

    try {
        $checks = @(Get-RepairHealthChecks $state)
        $ok = $true
        foreach ($c in $checks) { if (-not ($c.Status -eq 'WARN' -and ([string]$c.Text).Length -gt 0)) { $ok = $false } }
        if ($state) {
            $expected = @('WindowsUpdate', 'Defender', 'UAC', 'Services' | Where-Object { $state[$_] }).Count
            if ($checks.Count -ne $expected) { $ok = $false }
        }
        Write-TestResult $ok "Repair: Get-RepairHealthChecks returns one WARN per problem ($($checks.Count))"
        if (-not $ok) { $fails++ }
    } catch {
        Write-TestResult $false "Repair: Get-RepairHealthChecks threw: $($_.Exception.Message)"
        $fails++
    }

    # Made-up state: a Defender policy is set but Defender still runs (Tamper Protection,
    # or only part of it is off). The report then shows "Antivirus: Microsoft Defender is on",
    # so the repair WARN must not also say "Defender is turned off"
    try {
        $fake = @{
            Managed = $false; WindowsUpdate = $false; WUDetails = @()
            Defender = $true; DefenderPolicies = @('DisableIOAVProtection = 1'); OtherAV = @()
            UAC = $false; UACDetails = @(); Services = $false; DisabledServices = @(); DisabledServiceNames = @()
        }
        $report = @([pscustomobject]@{ Status = 'OK'; Text = 'Antivirus: Microsoft Defender is on' }) + @(Get-RepairHealthChecks -State $fake -DefenderActive $true)
        $onLines  = @($report | Where-Object { $_.Status -eq 'OK' -and [string]$_.Text -match 'Defender.* on\b' })
        $offLines = @($report | Where-Object { [string]$_.Text -match 'Defender is turned off' })
        $partLine = @($report | Where-Object { $_.Status -eq 'WARN' -and [string]$_.Text -match 'Defender is on, but' })
        $offOnly  = @(Get-RepairHealthChecks -State $fake -DefenderActive $false | Where-Object { [string]$_.Text -match 'Defender is turned off' })
        $ok = ($onLines.Count -eq 1 -and $offLines.Count -eq 0 -and $partLine.Count -eq 1 -and $offOnly.Count -eq 1)
        Write-TestResult $ok 'Repair: a running Defender is never also reported as turned off'
        if (-not $ok) { $fails++ }
    } catch {
        Write-TestResult $false "Repair: Defender on/off wording check threw: $($_.Exception.Message)"
        $fails++
    }

    if ($Script:Sys) {
        try {
            Initialize-Tweaks | Out-Null
            $items = @($Script:Tweaks | Where-Object { $_.Cat -eq $cat })
            $ok = ($Script:Categories -contains $cat) -and ($items.Count -eq $titles.Count)
            foreach ($t in $items) {
                if (-not ($titles -contains $t.Title) -or $t.Show -isnot [bool] -or $t.Action -isnot [scriptblock]) { $ok = $false }
            }
            Write-TestResult $ok "Repair: the '$cat' category has its $($titles.Count) tweaks"
            if (-not $ok) { $fails++ }

            # Every repair action must preview cleanly (visible or not) and change nothing
            $journalBefore = Test-Path -LiteralPath $Script:JournalFile
            $wasPreview = $Script:Preview
            $Script:Preview = $true
            $ok = $true
            try {
                foreach ($t in $items) {
                    try { & $t.Action | Out-Null }
                    catch { $ok = $false; Write-Host "         preview of '$($t.Title)' threw: $($_.Exception.Message)" }
                }
            } finally { $Script:Preview = $wasPreview }
            if ((Test-Path -LiteralPath $Script:JournalFile) -ne $journalBefore) { $ok = $false }
            Write-TestResult $ok 'Repair: every repair action previews without errors or changes'
            if (-not $ok) { $fails++ }
        } catch {
            Write-TestResult $false "Repair: building the tweak list threw: $($_.Exception.Message)"
            $fails++
        }
    }

    if (-not $RoundTrip) { return [int]$fails }

    # ---- round trip: fake a broken Windows Update, fix it, undo the fix ----
    $title   = 'Turn Windows Update back on'
    $aside   = "$($Script:JournalFile).before-repairtest"
    # Start with an empty journal so an earlier real fix isn't mixed into this test.
    # If the real journal can't be moved aside (e.g. locked), skip the round trip:
    # it would otherwise write to the real journal and then delete it.
    $hadJournal = Test-Path -LiteralPath $Script:JournalFile
    $moved      = $false
    if ($hadJournal) {
        try { Move-Item -LiteralPath $Script:JournalFile -Destination $aside -Force -ErrorAction Stop; $moved = $true }
        catch {
            Write-TestResult $false "Repair round trip: skipped: couldn't move the journal aside ($($_.Exception.Message))"
            return [int]($fails + 1)
        }
    }
    $orig    = Get-RegState $Script:RepairAUKey 'NoAutoUpdate'
    $created = if ($orig.KeyExists) { $null } else { Get-MissingKeyRoot $Script:RepairAUKey }
    $wasPreview = $Script:Preview
    $Script:Preview = $false
    try {
        Write-RegData $Script:RepairAUKey 'NoAutoUpdate' 1 'DWord'
        Initialize-Tweaks | Out-Null
        $rs = Get-RepairState
        $t  = @($Script:Tweaks | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
        if ($rs.Managed) {
            Write-TestResult $true "Repair: '$title' visibility not checked (this PC is managed by IT, so it is hidden on purpose)"
        } else {
            $ok = [bool]($t -and $t.Show)
            Write-TestResult $ok "Repair: '$title' shows up when NoAutoUpdate = 1"
            if (-not $ok) { $fails++ }
        }
        if (-not $t) { throw "tweak '$title' not found" }

        Invoke-Tweak $t | Out-Null
        $ok = -not (Get-RegState $Script:RepairAUKey 'NoAutoUpdate').Exists
        Write-TestResult $ok "Repair: '$title' removed NoAutoUpdate"
        if (-not $ok) { $fails++ }

        $rec = @(Get-TweakJournal | Where-Object { $_.Title -eq $title }) | Select-Object -First 1
        if (-not $rec) { throw "no undo record for '$title'" }
        $undoFails = [int](@(Undo-TweakRecord $rec)[-1])
        $now = Get-RegState $Script:RepairAUKey 'NoAutoUpdate'
        $ok = ($undoFails -eq 0) -and $now.Exists -and ([string]$now.Value -eq '1')
        Write-TestResult $ok "Repair: undo put NoAutoUpdate back to 1"
        if (-not $ok) { $fails++ }
    } catch {
        Write-TestResult $false "Repair round trip: $($_.Exception.Message)"
        $fails++
    } finally {
        try {
            # If something failed halfway, undo whatever the test applied
            foreach ($r in @(Get-TweakJournal | Where-Object { $_.Title -eq $title })) { Undo-TweakRecord $r | Out-Null }
        } catch {}
        try {
            if ($orig.Exists) { Write-RegData $Script:RepairAUKey 'NoAutoUpdate' $orig.Value $orig.Kind }
            else {
                Remove-RegData $Script:RepairAUKey 'NoAutoUpdate'
                if ($created) { Remove-RegTreeIfEmpty $created }
            }
        } catch {
            Write-TestResult $false "Repair round trip: couldn't restore NoAutoUpdate: $($_.Exception.Message)"
            $fails++
        }
        # Only touch the journal if the real one is safely aside (or there wasn't one)
        if ($moved -or -not $hadJournal) {
            Remove-Item -LiteralPath $Script:JournalFile -Force -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath $aside) { Move-Item -LiteralPath $aside -Destination $Script:JournalFile -Force }
        }
        $Script:Preview = $wasPreview
        try { Initialize-Tweaks | Out-Null } catch {}
    }
    return [int]$fails
}

# ============================================================
# PC CHECK-UP MENU (main menu option 9)
# Reports and one-off fixes: crashes, disk space, app updates,
# tweaks Windows changed back, before/after numbers.
# ============================================================
function Invoke-CheckupMenu {
    while ($true) {
        Section "PC Check-up"
        $hasOld = $false
        try { $hasOld = [bool](Test-WindowsOldExists) } catch {}
        $valid = @('0', '1', '2', '4', '5', '6', '7', 'S', 'N', 'G', 'W')
        Write-Host "   [1] Crash and freeze report (blue screens, freezes, crashing apps)"
        Write-Host "   [2] Where did my disk space go?"
        if ($hasOld) {
            Write-Host "   [3] Remove Windows.old (your previous Windows version)"
            $valid += '3'
        }
        Write-Host "   [4] Update my apps (winget)"
        Write-Host "   [5] Did Windows undo my tweaks?"
        Write-Host "   [6] Before / after report"
        Write-Host "   [7] Start a new before / after baseline"
        Write-Host "   [S] Why is my PC slow right now?"
        Write-Host "   [N] Why am I lagging? (network check)"
        Write-Host "   [G] Fix games that won't start (Visual C++ / DirectX)"
        Write-Host "   [W] Why won't my PC sleep? / What woke it up?"
        Write-Host "   [0] Back"
        $c = Read-Choice "Choose:" $valid
        switch ($c) {
            '0' { return }
            '1' { Invoke-Safely -Name 'Crash report'       -Block { Show-CrashReport } }
            '2' { Invoke-Safely -Name 'Disk space report'  -Block { Show-SpaceReport } }
            '3' { Invoke-Safely -Name 'Remove Windows.old' -Block { Invoke-RemoveWindowsOld } }
            '4' { Invoke-Safely -Name 'App updates'        -Block { Invoke-AppUpdates } }
            '5' { Invoke-Safely -Name 'Tweak check'        -Block { Invoke-DriftCheck } }
            '6' { Invoke-Safely -Name 'Before / after'     -Block { Show-PerfComparison } }
            '7' { Invoke-Safely -Name 'New baseline'       -Block { Reset-PerfBaseline } }
            'S' { Invoke-Safely -Name 'Slow PC check'      -Block { Show-SlowNow } }
            'N' { Invoke-Safely -Name 'Network check'      -Block { Invoke-NetworkCheck } }
            'G' { Invoke-Safely -Name 'Game runtimes'      -Block { Invoke-RuntimeFix } }
            'W' { Invoke-Safely -Name 'Sleep check'        -Block { Invoke-SleepCheck } }
        }
        if (-not $Script:NonInteractive) { try { Read-Host "`n  Press Enter to go back to the check-up menu" | Out-Null } catch {} }
    }
}

# Self-test for the check-up menu: everything it calls exists, and in
# non-interactive mode it returns straight away without doing anything.
function Test-CheckupMenu {
    $fail = 0
    foreach ($fn in @('Show-SlowNow', 'Invoke-NetworkCheck', 'Invoke-RuntimeFix', 'Invoke-SleepCheck',
                      'Show-CrashReport', 'Show-SpaceReport', 'Test-WindowsOldExists', 'Invoke-RemoveWindowsOld',
                      'Invoke-AppUpdates', 'Invoke-DriftCheck', 'Show-PerfComparison', 'Reset-PerfBaseline', 'Invoke-Safely')) {
        $ok = [bool](Get-Command $fn -CommandType Function -ErrorAction SilentlyContinue)
        Write-TestResult $ok "Check-up menu: $fn exists"
        if (-not $ok) { $fail++ }
    }
    try {
        Invoke-CheckupMenu | Out-Null
        Write-TestResult $true 'Check-up menu: returns straight away in non-interactive mode'
    } catch {
        Write-TestResult $false "Check-up menu threw: $($_.Exception.Message)"
        $fail++
    }
    return [int]$fail
}

# ============================================================
# DEVICE PROBLEMS (read-only, shown in the PC report health list)
# ============================================================
# Devices with a Device Manager problem code: "Unknown device",
# missing chipset/LAN/Wi-Fi drivers, code 43 GPUs and USB devices.
# Report only - nothing here enables, disables or installs anything.

# Pure filter: keeps real problem devices, drops unplugged/not-present
# devices and the virtual-machine / remote-session noise.
function Select-DeviceProblems {
    param($Items)
    $out = [System.Collections.Generic.List[object]]::new()
    foreach ($d in @($Items)) {
        if ($null -eq $d) { continue }
        $code = 0
        try { $code = [int]$d.ConfigManagerErrorCode } catch { $code = 0 }
        if ($code -eq 0 -or $code -eq 45 -or $code -eq 24) { continue }   # 45 = not connected, 24 = not present
        if ($d.PSObject.Properties['Present'] -and $d.Present -eq $false) { continue }
        $name = ([string]$d.Name).Trim()
        if ($name -match 'Kernel Debug|Remote Desktop|Hyper-V|Microsoft Basic Display') { continue }
        if (-not $name) { $name = 'Unknown device' }
        $class = ''
        if ($d.PSObject.Properties['PNPClass']) { $class = ([string]$d.PNPClass).Trim() }
        if (-not $class -and $d.PSObject.Properties['ClassGuid']) { $class = ([string]$d.ClassGuid).Trim() }   # Windows 8.1 has no PNPClass
        $out.Add([pscustomobject]@{
            Name                   = $name
            PNPClass               = $class
            DeviceID               = [string]$d.DeviceID
            ConfigManagerErrorCode = $code
        })
    }
    return $out
}

# All problem devices on this PC (empty if WMI can't be read)
function Get-DeviceProblems {
    $raw = @()
    try { $raw = @(Get-CimSafe 'Win32_PnPEntity' 'ConfigManagerErrorCode <> 0') } catch { $raw = @() }
    return @(Select-DeviceProblems $raw)
}

# Pure: plain-English meaning of a Device Manager problem code
function Get-DeviceProblemText {
    param([int]$Code, [string]$Class = '')
    $isDisplay = ($Class -match 'Display') -or ($Class -match '4d36e968-e325-11ce-bfc1-08002be10318')
    $isUsb     = ($Class -match '^USB') -or ($Class -match '36fc9e60-c465-11cf-8056-444553540000')
    switch ($Code) {
        28 { return 'No driver installed - get chipset/motherboard drivers from the PC or motherboard maker, or the optional updates in Windows Update (Windows 11: Settings > Windows Update > Advanced options > Optional updates; Windows 10: Update & Security > Windows Update > View optional updates)' }
        1  { return 'Driver broken - reinstall it' }
        18 { return 'Driver broken - reinstall it' }
        31 { return 'Driver broken - reinstall it' }
        37 { return 'Driver broken - reinstall it' }
        39 { return 'Driver broken - reinstall it' }
        10 { return "Can't start - update or reinstall its driver" }
        43 {
            if ($isDisplay) { return 'Device reported a problem - clean-reinstall the graphics driver' }
            if ($isUsb)     { return 'Device reported a problem - replug it or try another USB port' }
            return 'Device reported a problem and was stopped - replug it or update its driver'
        }
        14 { return 'Restart needed to finish setting it up' }
        22 { return 'Disabled (maybe on purpose)' }
        32 { return 'Its driver service is disabled - often a debloat tool; reinstall the driver or use System Restore' }
        48 { return 'Driver blocked by Windows as known-bad - get an updated driver' }
        52 { return "Driver signature can't be verified" }
    }
    return "Problem code $Code"
}

# Pure formatter: problem devices -> health items. Real problems first,
# at most $Max device lines, then "and N more" and a Device Manager hint.
function Format-DeviceHealthChecks {
    param($Problems, [int]$Max = 5)
    $results = [System.Collections.Generic.List[object]]::new()
    $list = @(@($Problems) | Where-Object { $null -ne $_ })
    if ($list.Count -eq 0) { return $results }
    $ordered = @($list | Where-Object { [int]$_.ConfigManagerErrorCode -ne 22 }) + @($list | Where-Object { [int]$_.ConfigManagerErrorCode -eq 22 })
    $shown = 0
    foreach ($p in $ordered) {
        if ($shown -ge $Max) { break }
        $code = [int]$p.ConfigManagerErrorCode
        $status = 'WARN'
        if ($code -eq 22) { $status = 'INFO' }
        $text = Get-DeviceProblemText $code ([string]$p.PNPClass)
        $results.Add([pscustomobject]@{ Status = $status; Text = "Device '$($p.Name)': $text (code $code)" })
        $shown++
    }
    $rest = @($ordered | Select-Object -Skip $shown)
    if ($rest.Count -gt 0) {
        $restStatus = 'INFO'
        if (@($rest | Where-Object { [int]$_.ConfigManagerErrorCode -ne 22 }).Count -gt 0) { $restStatus = 'WARN' }
        $results.Add([pscustomobject]@{ Status = $restStatus; Text = "...and $($rest.Count) more device(s) with problems" })
    }
    $results.Add([pscustomobject]@{ Status = 'INFO'; Text = 'Open Device Manager: right-click Start > Device Manager' })
    return $results
}

# Health items for the PC report (never throws)
function Get-DeviceHealthChecks {
    try { return @(Format-DeviceHealthChecks @(Get-DeviceProblems)) }
    catch { Write-Log "DEVICE check failed: $($_.Exception.Message)" }
    return @()
}

# Self-test: problem texts, filter, cap and the live check
function Test-DeviceCheck {
    $fail = 0
    $valid = @('OK', 'WARN', 'INFO')
    try {
        $t = Get-DeviceProblemText 28 ''
        $ok = ($t -match 'No driver') -and ($t -match 'chipset')
        Write-TestResult $ok "Device check: code 28 text ($t)"; if (-not $ok) { $fail++ }

        $t = Get-DeviceProblemText 43 'Display'
        $ok = $t -match 'graphics'
        Write-TestResult $ok "Device check: code 43 on a GPU mentions graphics ($t)"; if (-not $ok) { $fail++ }

        $t = Get-DeviceProblemText 43 '{4d36e968-e325-11ce-bfc1-08002be10318}'
        $ok = $t -match 'graphics'
        Write-TestResult $ok "Device check: code 43 with the Display class GUID (Windows 8.1) mentions graphics"; if (-not $ok) { $fail++ }

        $t = Get-DeviceProblemText 43 'USB'
        $ok = $t -match 'port'
        Write-TestResult $ok "Device check: code 43 on USB says try another port ($t)"; if (-not $ok) { $fail++ }

        $t = Get-DeviceProblemText 22 ''
        $ok = $t -match 'Disabled'
        Write-TestResult $ok "Device check: code 22 text ($t)"; if (-not $ok) { $fail++ }

        $t = Get-DeviceProblemText 999 ''
        $ok = $t -eq 'Problem code 999'
        Write-TestResult $ok "Device check: unknown code text ($t)"; if (-not $ok) { $fail++ }
    } catch {
        Write-TestResult $false "Device check: problem texts threw: $($_.Exception.Message)"; $fail++
    }

    try {
        $items = @(
            [pscustomobject]@{ Name = '';        PNPClass = $null;   ClassGuid = $null; DeviceID = 'A'; ConfigManagerErrorCode = 28; Present = $true }
            [pscustomobject]@{ Name = 'Mouse';   PNPClass = 'Mouse'; ClassGuid = $null; DeviceID = 'B'; ConfigManagerErrorCode = 45; Present = $true }
            [pscustomobject]@{ Name = 'Gone';    PNPClass = 'USB';   ClassGuid = $null; DeviceID = 'C'; ConfigManagerErrorCode = 24; Present = $true }
            [pscustomobject]@{ Name = 'Ghost';   PNPClass = 'USB';   ClassGuid = $null; DeviceID = 'D'; ConfigManagerErrorCode = 43; Present = $false }
            [pscustomobject]@{ Name = 'Microsoft Kernel Debug Network Adapter'; PNPClass = 'Net'; ClassGuid = $null; DeviceID = 'E'; ConfigManagerErrorCode = 10; Present = $true }
            [pscustomobject]@{ Name = 'Fine';    PNPClass = 'Net';   ClassGuid = $null; DeviceID = 'F'; ConfigManagerErrorCode = 0;  Present = $true }
            [pscustomobject]@{ Name = 'Webcam';  PNPClass = 'Camera'; ClassGuid = $null; DeviceID = 'G'; ConfigManagerErrorCode = 22; Present = $true }
            [pscustomobject]@{ Name = 'Old GPU'; ClassGuid = '{4d36e968-e325-11ce-bfc1-08002be10318}'; DeviceID = 'H'; ConfigManagerErrorCode = 43 }
        )
        $kept = @(Select-DeviceProblems $items)
        $ids = @($kept | ForEach-Object { $_.DeviceID }) -join ','
        $ok = $ids -eq 'A,G,H'
        Write-TestResult $ok "Device check: filter drops code 45/24, not-present and VM devices (kept: $ids)"; if (-not $ok) { $fail++ }

        $unknown = @($kept | Where-Object { $_.DeviceID -eq 'A' })
        $ok = ($unknown.Count -eq 1) -and ($unknown[0].Name -eq 'Unknown device')
        Write-TestResult $ok "Device check: a device without a name is called 'Unknown device'"; if (-not $ok) { $fail++ }

        $gpu = @($kept | Where-Object { $_.DeviceID -eq 'H' })
        $ok = ($gpu.Count -eq 1) -and ($gpu[0].PNPClass -match '4d36e968')
        Write-TestResult $ok "Device check: falls back to ClassGuid when PNPClass is missing"; if (-not $ok) { $fail++ }

        $ok = @(Select-DeviceProblems $null).Count -eq 0
        Write-TestResult $ok "Device check: filter handles no devices"; if (-not $ok) { $fail++ }
    } catch {
        Write-TestResult $false "Device check: filter threw: $($_.Exception.Message)"; $fail++
    }

    try {
        $many = @()
        for ($i = 1; $i -le 7; $i++) { $many += [pscustomobject]@{ Name = "Dev$i"; PNPClass = 'System'; DeviceID = "X$i"; ConfigManagerErrorCode = 28 } }
        $many = @([pscustomobject]@{ Name = 'Off'; PNPClass = 'Camera'; DeviceID = 'X0'; ConfigManagerErrorCode = 22 }) + $many
        $lines = @(Format-DeviceHealthChecks $many)
        $devLines = @($lines | Where-Object { $_.Text -like "Device '*" })
        $moreLine = @($lines | Where-Object { $_.Text -match '\b3 more\b' })
        $dmLine   = @($lines | Where-Object { $_.Text -match 'Device Manager' })
        $offShown = @($lines | Where-Object { $_.Text -like "Device 'Off'*" })
        $bad      = @($lines | Where-Object { ($valid -notcontains [string]$_.Status) -or -not ([string]$_.Text).Trim() })
        $ok = ($lines.Count -eq 7) -and ($devLines.Count -eq 5) -and ($moreLine.Count -eq 1) -and ($moreLine[0].Status -eq 'WARN') -and
              ($dmLine.Count -eq 1) -and ($offShown.Count -eq 0) -and ($bad.Count -eq 0)
        Write-TestResult $ok "Device check: shows at most 5 devices (real problems first), then 'and 3 more' and the Device Manager hint ($($lines.Count) line(s))"
        if (-not $ok) { $fail++ }

        $one = @(Format-DeviceHealthChecks @([pscustomobject]@{ Name = 'Off'; PNPClass = 'Camera'; DeviceID = 'X0'; ConfigManagerErrorCode = 22 }))
        $ok = ($one.Count -eq 2) -and ($one[0].Status -eq 'INFO') -and ($one[1].Text -match 'Device Manager')
        Write-TestResult $ok "Device check: a disabled device is INFO, not a warning"; if (-not $ok) { $fail++ }

        $ok = @(Format-DeviceHealthChecks @()).Count -eq 0
        Write-TestResult $ok "Device check: nothing is listed when there are no problem devices"; if (-not $ok) { $fail++ }
    } catch {
        Write-TestResult $false "Device check: formatter threw: $($_.Exception.Message)"; $fail++
    }

    try {
        $live = @(Get-DeviceHealthChecks)
        $bad = @($live | Where-Object { -not $_ -or ($valid -notcontains [string]$_.Status) -or -not ([string]$_.Text).Trim() })
        $ok = $bad.Count -eq 0
        Write-TestResult $ok "Device check: runs on this PC ($($live.Count) item(s), all valid)"; if (-not $ok) { $fail++ }
        foreach ($l in $live) { Write-Host "         $($l.Status): $($l.Text)" }
    } catch {
        Write-TestResult $false "Device check: live check threw: $($_.Exception.Message)"; $fail++
    }
    return [int]$fail
}

# ============================================================
# WINGET RESULT HELPERS
#  - Get-WingetResultKind       : what a "winget upgrade" exit code means
#  - Remove-WingetJournalRecord : drops the old "App updates (winget)"
#    record (notes only) that older versions put in the Undo list
# ============================================================
$Script:WingetJournalTitle = 'App updates (winget)'

# Exit codes from winget's returnCodes list (shown as signed 32-bit, as in $LASTEXITCODE):
#   0x8A15002B  UPDATE_NOT_APPLICABLE           -> no applicable update
#   0x8A150109  INSTALL_REBOOT_REQUIRED_TO_FINISH -> restart to finish
#   0x8A150101  INSTALL_PACKAGE_IN_USE          -> the app is running
#   0x8A150103  INSTALL_FILE_IN_USE             -> a file is in use
#   3010 / 1641 Windows Installer "restart required" / "restart started"
function Get-WingetResultKind {
    param([int]$Code)
    if ($Code -eq 0) { return 'Updated' }
    if (@(-1978334967, 3010, 1641) -contains $Code) { return 'RestartNeeded' }
    if ($Code -eq -1978335189) { return 'NotNeeded' }
    if (@(-1978334975, -1978334973) -contains $Code) { return 'InUse' }
    return 'Failed'
}

# $true when every change in a journal record is a Note (nothing Undo could reverse)
function Test-JournalRecordOnlyNotes {
    param($Record)
    if (-not $Record) { return $false }
    foreach ($c in @($Record.Changes | Where-Object { $_ })) {
        if ([string]$c.Kind -ne 'Note') { return $false }
    }
    return $true
}

function Remove-WingetJournalRecord {
    if ($Script:Preview) { return }
    try {
        $journal = @(Get-TweakJournal)
        $old = @($journal | Where-Object { $_ -and $_.Title -eq $Script:WingetJournalTitle })
        if ($old.Count -eq 0) { return }
        foreach ($rec in $old) {
            if (-not (Test-JournalRecordOnlyNotes $rec)) { return }
        }
        Save-TweakJournal @($journal | Where-Object { $_ -and $_.Title -ne $Script:WingetJournalTitle })
        Write-Log "JOURNAL removed the old '$($Script:WingetJournalTitle)' record (app updates are no longer journaled)"
    } catch {
        Write-Log "JOURNAL could not tidy the '$($Script:WingetJournalTitle)' record: $($_.Exception.Message)"
    }
}

# ============================================================
# DISPLAY REFRESH RATE CHECK (read-only)
#   "Your 144 Hz monitor is running at 60 Hz" - the most common free
#   smoothness loss for gamers. Reads the current display mode and the
#   list of modes the driver offers (user32 EnumDisplaySettings).
#   Never changes the display mode - it only tells the user where to fix it.
# ============================================================
$Script:DisplayInfoSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace Lerxna
{
    public class DisplayModeInfo
    {
        public string Adapter;
        public string AdapterName;
        public string Monitor;
        public int StateFlags;
        public int CurW;
        public int CurH;
        public int CurHz;
        public int MaxHzAtCurRes;
        public int MaxW;
        public int MaxH;
    }

    public static class DisplayInfo
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        public struct DISPLAY_DEVICE
        {
            public int cb;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]  public string DeviceName;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceString;
            public int StateFlags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceID;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 128)] public string DeviceKey;
        }

        [StructLayout(LayoutKind.Sequential)]
        public struct POINTL
        {
            public int x;
            public int y;
        }

        // DEVMODEW, display-device variant of the first union (220 bytes)
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        public struct DEVMODE
        {
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
            public short dmSpecVersion;
            public short dmDriverVersion;
            public short dmSize;
            public short dmDriverExtra;
            public int dmFields;
            public POINTL dmPosition;
            public int dmDisplayOrientation;
            public int dmDisplayFixedOutput;
            public short dmColor;
            public short dmDuplex;
            public short dmYResolution;
            public short dmTTOption;
            public short dmCollate;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
            public short dmLogPixels;
            public int dmBitsPerPel;
            public int dmPelsWidth;
            public int dmPelsHeight;
            public int dmDisplayFlags;
            public int dmDisplayFrequency;
            public int dmICMMethod;
            public int dmICMIntent;
            public int dmMediaType;
            public int dmDitherType;
            public int dmReserved1;
            public int dmReserved2;
            public int dmPanningWidth;
            public int dmPanningHeight;
        }

        [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "EnumDisplayDevicesW")]
        public static extern bool EnumDisplayDevices(string lpDevice, uint iDevNum, ref DISPLAY_DEVICE lpDisplayDevice, uint dwFlags);

        [DllImport("user32.dll", CharSet = CharSet.Unicode, EntryPoint = "EnumDisplaySettingsW")]
        public static extern bool EnumDisplaySettings(string lpszDeviceName, int iModeNum, ref DEVMODE lpDevMode);

        const int ENUM_CURRENT_SETTINGS = -1;
        const int ATTACHED_TO_DESKTOP = 0x1;
        const int MIRRORING_DRIVER = 0x8;
        const int DM_INTERLACED = 0x2;

        static DEVMODE NewMode()
        {
            DEVMODE dm = new DEVMODE();
            dm.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
            dm.dmDriverExtra = 0;
            return dm;
        }

        public static DisplayModeInfo[] Query()
        {
            List<DisplayModeInfo> result = new List<DisplayModeInfo>();
            for (uint a = 0; a < 64; a++)
            {
                DISPLAY_DEVICE ad = new DISPLAY_DEVICE();
                ad.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
                if (!EnumDisplayDevices(null, a, ref ad, 0)) break;
                if ((ad.StateFlags & ATTACHED_TO_DESKTOP) == 0) continue;
                if ((ad.StateFlags & MIRRORING_DRIVER) != 0) continue;

                DEVMODE cur = NewMode();
                if (!EnumDisplaySettings(ad.DeviceName, ENUM_CURRENT_SETTINGS, ref cur)) continue;

                DisplayModeInfo info = new DisplayModeInfo();
                info.Adapter = ad.DeviceString;
                info.AdapterName = ad.DeviceName;
                info.StateFlags = ad.StateFlags;
                info.CurW = cur.dmPelsWidth;
                info.CurH = cur.dmPelsHeight;
                info.CurHz = cur.dmDisplayFrequency;
                info.MaxHzAtCurRes = cur.dmDisplayFrequency;
                info.MaxW = cur.dmPelsWidth;
                info.MaxH = cur.dmPelsHeight;

                DISPLAY_DEVICE mon = new DISPLAY_DEVICE();
                mon.cb = Marshal.SizeOf(typeof(DISPLAY_DEVICE));
                if (EnumDisplayDevices(ad.DeviceName, 0, ref mon, 0)) info.Monitor = mon.DeviceString;

                long maxPixels = (long)info.MaxW * (long)info.MaxH;
                for (int i = 0; i < 100000; i++)
                {
                    DEVMODE m = NewMode();
                    if (!EnumDisplaySettings(ad.DeviceName, i, ref m)) break;
                    if ((m.dmDisplayFlags & DM_INTERLACED) != 0) continue;
                    bool sameRes = (m.dmPelsWidth == info.CurW && m.dmPelsHeight == info.CurH) ||
                                   (m.dmPelsWidth == info.CurH && m.dmPelsHeight == info.CurW);
                    if (sameRes && m.dmDisplayFrequency > info.MaxHzAtCurRes) info.MaxHzAtCurRes = m.dmDisplayFrequency;
                    long px = (long)m.dmPelsWidth * (long)m.dmPelsHeight;
                    if (px > maxPixels)
                    {
                        maxPixels = px;
                        info.MaxW = m.dmPelsWidth;
                        info.MaxH = m.dmPelsHeight;
                    }
                }
                result.Add(info);
            }
            return result.ToArray();
        }
    }
}
'@

# Virtual / remote display adapters: their refresh rate means nothing
$Script:VirtualDisplayPattern = 'Remote Display|Hyper-V|Parsec|Virtual Display|Meta Virtual|Citrix|VMware SVGA|VirtualBox'

# Loads the user32 helper once. Returns $true if it is available.
function Initialize-DisplayInfoType {
    if ('Lerxna.DisplayInfo' -as [type]) { return $true }
    if ($Script:DisplayInfoFailed) { return $false }
    try {
        Add-Type -TypeDefinition $Script:DisplayInfoSource -Language CSharp -ErrorAction Stop | Out-Null
        return [bool]('Lerxna.DisplayInfo' -as [type])
    } catch {
        Write-Log "DISPLAY Add-Type failed: $($_.Exception.Message)"
        $Script:DisplayInfoFailed = $true
        return $false
    }
}

# One raw Lerxna.DisplayModeInfo (or any object with the same fields: Monitor,
# AdapterName, Adapter, StateFlags, CurW, CurH, CurHz, MaxHzAtCurRes, MaxW, MaxH)
# as the display object the checks use. Pure; the self-test feeds it made-up displays.
function ConvertFrom-DisplayModeInfo {
    param($Info)
    if ($null -eq $Info) { return $null }
    $name = [string]$Info.Monitor
    if (-not $name -or -not $name.Trim()) { $name = [string]$Info.AdapterName }
    return [pscustomobject]@{
        Name          = $name.Trim()
        Adapter       = ([string]$Info.Adapter).Trim()
        Primary       = [bool]([int]$Info.StateFlags -band 0x4)
        CurW          = [int]$Info.CurW
        CurH          = [int]$Info.CurH
        CurHz         = [int]$Info.CurHz
        MaxHzAtCurRes = [int]$Info.MaxHzAtCurRes
        MaxW          = [int]$Info.MaxW
        MaxH          = [int]$Info.MaxH
        Fallback      = $false
    }
}

# Every active display with its current mode and the best mode it offers.
# Returns an array (maybe empty) of objects: Name, Adapter, Primary, CurW, CurH,
# CurHz, MaxHzAtCurRes, MaxW, MaxH, Fallback. Never throws.
# Plain "return $list.ToArray()" like the rest of the script, NOT "return , $list":
# callers wrap the call in @(), and @() does not unroll a single array written
# by "return ,", so @(Get-DisplayModes) would be one item holding the real array.
function Get-DisplayModes {
    $out = [System.Collections.Generic.List[object]]::new()
    try {
        if (Initialize-DisplayInfoType) {
            foreach ($d in @([Lerxna.DisplayInfo]::Query())) {
                if (-not $d) { continue }
                $out.Add((ConvertFrom-DisplayModeInfo $d)) | Out-Null
            }
        } else {
            # No user32 helper: report the current mode only, no "supports more" advice
            foreach ($vc in @(Get-CimSafe 'Win32_VideoController' | Where-Object { $_ })) {
                if (-not $vc.CurrentRefreshRate -or [int]$vc.CurrentRefreshRate -le 1) { continue }
                $w = 0; $h = 0
                if ($vc.CurrentHorizontalResolution) { $w = [int]$vc.CurrentHorizontalResolution }
                if ($vc.CurrentVerticalResolution)   { $h = [int]$vc.CurrentVerticalResolution }
                $out.Add([pscustomobject]@{
                    Name          = ([string]$vc.Name).Trim()
                    Adapter       = ([string]$vc.Name).Trim()
                    Primary       = $false
                    CurW          = $w
                    CurH          = $h
                    CurHz         = [int]$vc.CurrentRefreshRate
                    MaxHzAtCurRes = $null
                    MaxW          = $w
                    MaxH          = $h
                    Fallback      = $true
                }) | Out-Null
            }
        }
    } catch {
        Write-Log "DISPLAY mode scan failed: $($_.Exception.Message)"
    }
    return $out.ToArray()
}

# Pure: turns one display mode object into one health result.
#   WARN  - runs well below the refresh rate it supports at this resolution
#   INFO  - same but on battery (laptops drop to 60 Hz on purpose), or the
#           resolution is below the panel's best
#   OK    - running at its best
function Get-DisplayAdvice {
    param($Mode, [bool]$OnBattery = $false)
    if (-not $Mode) { return $null }
    $name  = [string]$Mode.Name
    $curHz = 0; if ($Mode.CurHz) { $curHz = [int]$Mode.CurHz }
    $maxHz = 0; if ($Mode.MaxHzAtCurRes) { $maxHz = [int]$Mode.MaxHzAtCurRes }
    $curW = [int]$Mode.CurW; $curH = [int]$Mode.CurH
    $maxW = [int]$Mode.MaxW; $maxH = [int]$Mode.MaxH

    # Refresh rate: only compare modes at the current resolution. Small gaps
    # (59 vs 60, 143 vs 144) are the same rate reported two ways.
    if ($curHz -gt 1 -and $maxHz -ge 75 -and ($maxHz - $curHz) -ge 15) {
        $build = 0
        if ($Script:Sys -and $Script:Sys.Build) { $build = [int]$Script:Sys.Build } elseif ($OSBuild) { $build = [int]$OSBuild }
        $where = 'Settings > System > Display > Advanced display > Choose a refresh rate'
        if ($build -gt 0 -and $build -lt 22000) { $where = 'Settings > System > Display > Advanced display settings > Refresh rate' }
        $text = "Display '$name' runs at $curHz Hz but supports $maxHz Hz at this resolution - $where (also check the game's own setting)"
        if ($OnBattery) {
            return [pscustomobject]@{ Status = 'INFO'; Text = "$text. You are on battery - laptops often drop to $curHz Hz on battery on purpose to save power." }
        }
        return [pscustomobject]@{ Status = 'WARN'; Text = $text }
    }

    $resText = "${curW}x${curH}"
    if ($curW -gt 0 -and $curH -gt 0 -and ([long]$maxW * [long]$maxH) -gt ([long]$curW * [long]$curH)) {
        return [pscustomobject]@{ Status = 'INFO'; Text = "Display '$name' runs at $resText but supports ${maxW}x${maxH} - text may look blurry (Settings > System > Display > Display resolution)" }
    }

    if ($curHz -gt 1) {
        return [pscustomobject]@{ Status = 'OK'; Text = "Display '$name': $resText at $curHz Hz" }
    }
    return [pscustomobject]@{ Status = 'OK'; Text = "Display '$name': $resText" }
}

# True when running on battery power right now (Win32_Battery BatteryStatus 1 = discharging)
function Test-OnBattery {
    try {
        foreach ($b in @(Get-CimSafe 'Win32_Battery' | Where-Object { $_ })) {
            if ($b.BatteryStatus -and [int]$b.BatteryStatus -eq 1) { return $true }
        }
    } catch {}
    return $false
}

# Health check items ([pscustomobject]@{ Status; Text }) for every real display.
# Skipped in Remote Desktop sessions and for virtual / remote display adapters.
# -Modes / -OnBattery replace the real scan (self-test). Plain return, see Get-DisplayModes.
function Get-DisplayHealthChecks {
    param($Modes, $OnBattery)
    $items = [System.Collections.Generic.List[object]]::new()
    try {
        if ($PSBoundParameters.ContainsKey('Modes')) {
            $list = @($Modes)
        } else {
            if ([string]$env:SESSIONNAME -like 'RDP*') { return $items.ToArray() }
            $list = @(Get-DisplayModes)
        }
        if ($list.Count -eq 0) { return $items.ToArray() }
        if ($PSBoundParameters.ContainsKey('OnBattery')) { $bat = [bool]$OnBattery } else { $bat = [bool](Test-OnBattery) }
        foreach ($m in $list) {
            if (-not $m) { continue }
            if (Test-DisplayVirtual $m) { continue }
            $r = Get-DisplayAdvice -Mode $m -OnBattery $bat
            if ($r) { $items.Add($r) | Out-Null }
        }
    } catch {
        Write-Log "DISPLAY health check failed: $($_.Exception.Message)"
    }
    return $items.ToArray()
}

# True for a virtual / remote display (Hyper-V, RDP, Parsec...) - its refresh rate means nothing
function Test-DisplayVirtual {
    param($Mode)
    if (-not $Mode) { return $false }
    return [bool]([string]$Mode.Name -match $Script:VirtualDisplayPattern -or [string]$Mode.Adapter -match $Script:VirtualDisplayPattern)
}

# Self-test: advice rules on made-up displays, and the real scan never throws.
function Test-DisplayCheck {
    $fail = 0
    $mk = {
        param([int]$W, [int]$H, [int]$Hz, [int]$MaxHz, [int]$MW, [int]$MH)
        [pscustomobject]@{ Name = 'Test Monitor'; Adapter = 'Test GPU'; Primary = $true; CurW = $W; CurH = $H; CurHz = $Hz
                           MaxHzAtCurRes = $MaxHz; MaxW = $MW; MaxH = $MH; Fallback = $false }
    }
    $cases = @(
        @{ Name = '144 Hz panel at 60 Hz -> WARN';                   Mode = (& $mk 2560 1440 60 144 2560 1440);  Bat = $false; Want = 'WARN' },
        @{ Name = '144 Hz panel at 60 Hz on battery -> INFO';        Mode = (& $mk 2560 1440 60 144 2560 1440);  Bat = $true;  Want = 'INFO' },
        @{ Name = '4K at 60 (144 Hz only at 1080p) -> OK';           Mode = (& $mk 3840 2160 60 60 3840 2160);   Bat = $false; Want = 'OK' },
        @{ Name = '59 vs 60 Hz -> OK';                               Mode = (& $mk 1920 1080 59 60 1920 1080);   Bat = $false; Want = 'OK' },
        @{ Name = '143 vs 144 Hz -> OK';                             Mode = (& $mk 1920 1080 143 144 1920 1080); Bat = $false; Want = 'OK' },
        @{ Name = '1600x900 on a 1080p panel -> INFO';               Mode = (& $mk 1600 900 60 60 1920 1080);    Bat = $false; Want = 'INFO' }
    )
    foreach ($c in $cases) {
        $got = ''
        try {
            $r = Get-DisplayAdvice -Mode $c.Mode -OnBattery $c.Bat
            if ($r) { $got = [string]$r.Status }
        } catch { $got = "threw: $($_.Exception.Message)" }
        $ok = ($got -eq $c.Want)
        Write-TestResult $ok "Display check: $($c.Name) (got $got)"
        if (-not $ok) { $fail++ }
    }

    try {
        $r = Get-DisplayAdvice -Mode (& $mk 2560 1440 60 144 2560 1440) -OnBattery $false
        $ok = ($r -and [string]$r.Text -match '60 Hz but supports 144 Hz')
    } catch { $ok = $false }
    Write-TestResult $ok 'Display check: warning names current and supported refresh rate'
    if (-not $ok) { $fail++ }

    # A health item must be ONE object with Status OK/INFO/WARN and a Text (not an array)
    $isGood = {
        param($x)
        return [bool]($null -ne $x -and -not ($x -is [array]) -and @('OK', 'INFO', 'WARN') -contains [string]$x.Status -and [string]$x.Text)
    }
    # Type and properties of a bad item, so a failure on a real PC says what came back
    $describe = {
        param($x)
        if ($null -eq $x) { return '$null' }
        $t = $x.GetType().FullName
        if ($x -is [array]) {
            $inner = @($x | ForEach-Object { if ($null -eq $_) { '$null' } else { $_.GetType().FullName } }) -join ', '
            return "$t with $($x.Count) element(s) [$inner]"
        }
        $props = @($x.PSObject.Properties | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join '; '
        return "$t {$props}"
    }

    # The GitHub Windows VM's display, built the way the real scan builds it
    # (a Lerxna.DisplayModeInfo turned into a display object by ConvertFrom-DisplayModeInfo)
    $newRaw = {
        param([string]$Adapter, [string]$Monitor, [int]$W, [int]$H, [int]$Hz, [int]$MaxHz, [int]$MW, [int]$MH)
        $raw = $null
        if (Initialize-DisplayInfoType) { try { $raw = New-Object Lerxna.DisplayModeInfo } catch { $raw = $null } }
        if (-not $raw) {
            $raw = [pscustomobject]@{ Adapter = ''; AdapterName = ''; Monitor = ''; StateFlags = 0; CurW = 0; CurH = 0
                                      CurHz = 0; MaxHzAtCurRes = 0; MaxW = 0; MaxH = 0 }
        }
        $raw.Adapter = $Adapter; $raw.AdapterName = '\\.\DISPLAY1'; $raw.Monitor = $Monitor; $raw.StateFlags = 5
        $raw.CurW = $W; $raw.CurH = $H; $raw.CurHz = $Hz; $raw.MaxHzAtCurRes = $MaxHz; $raw.MaxW = $MW; $raw.MaxH = $MH
        return (ConvertFrom-DisplayModeInfo $raw)
    }
    try {
        $ci = & $newRaw 'Microsoft Basic Display Adapter' 'Generic PnP Monitor' 1024 768 64 64 1920 1080
        $r = Get-DisplayAdvice -Mode $ci -OnBattery $false
        $ok = ((& $isGood $r) -and [string]$r.Status -eq 'INFO' -and [string]$r.Text -match '1024x768 but supports 1920x1080')
        Write-TestResult $ok 'Display check: CI display (1024x768 at 64 Hz, max 64, best 1920x1080) -> INFO'
        if (-not $ok) { Write-Host ("         got: {0}" -f (& $describe $r)) }
    } catch {
        $ok = $false
        Write-TestResult $false "Display check: CI display threw: $($_.Exception.Message)"
    }
    if (-not $ok) { $fail++ }

    # The whole health check on made-up displays: one proper item per real display,
    # none for a virtual one, and never an array inside the result
    $shapeCases = @(
        @{ Name = 'one real display -> 1 item';     Modes = @((& $newRaw 'Microsoft Basic Display Adapter' 'Generic PnP Monitor' 1024 768 64 64 1920 1080)); Want = 1 },
        @{ Name = 'Hyper-V display -> no items';    Modes = @((& $newRaw 'Microsoft Hyper-V Video' 'Generic PnP Monitor' 1024 768 64 64 1920 1080)); Want = 0 },
        @{ Name = 'two real displays -> 2 items';   Modes = @((& $newRaw 'NVIDIA GeForce RTX 4070' 'DELL S2721DGF' 2560 1440 60 165 2560 1440),
                                                              (& $newRaw 'NVIDIA GeForce RTX 4070' 'Generic PnP Monitor' 1920 1080 60 60 1920 1080)); Want = 2 },
        @{ Name = 'no displays -> no items';        Modes = @(); Want = 0 }
    )
    foreach ($c in $shapeCases) {
        try {
            $items = @(Get-DisplayHealthChecks -Modes $c.Modes -OnBattery $false)
            $ok = ($items.Count -eq $c.Want)
            foreach ($i in $items) { if (-not (& $isGood $i)) { $ok = $false } }
            Write-TestResult $ok "Display check: health items, $($c.Name) (got $($items.Count))"
            if (-not $ok) { foreach ($i in $items) { Write-Host ("         item: {0}" -f (& $describe $i)) } }
        } catch {
            $ok = $false
            Write-TestResult $false "Display check: health items, $($c.Name) threw: $($_.Exception.Message)"
        }
        if (-not $ok) { $fail++ }
    }

    try {
        $modes = @(Get-DisplayModes)
        $ok = $true
        foreach ($m in $modes) { if ($null -eq $m -or $m -is [array]) { $ok = $false } }
        Write-TestResult $ok "Display check: display scan runs without throwing ($($modes.Count) display(s))"
        foreach ($m in $modes) {
            if (-not $m) { continue }
            if ($m -is [array]) { Write-Host ("         bad display entry: {0}" -f (& $describe $m)); continue }
            $note = ''
            if (Test-DisplayVirtual $m) { $note = ' - virtual, not checked' }
            Write-Host ("         {0} on '{1}': {2}x{3} at {4} Hz (max {5} Hz at this resolution, best {6}x{7}){8}" -f $m.Name, $m.Adapter, $m.CurW, $m.CurH, $m.CurHz, $m.MaxHzAtCurRes, $m.MaxW, $m.MaxH, $note)
        }
    } catch {
        $ok = $false
        Write-TestResult $false "Display check: display scan threw: $($_.Exception.Message)"
    }
    if (-not $ok) { $fail++ }

    try {
        $items = @(Get-DisplayHealthChecks)
        $ok = $true
        foreach ($i in $items) { if (-not (& $isGood $i)) { $ok = $false } }
        Write-TestResult $ok "Display check: health items are well-formed ($($items.Count) item(s))"
        foreach ($i in $items) {
            if (& $isGood $i) { Write-Host ("         [{0}] {1}" -f $i.Status, $i.Text) }
            else { Write-Host ("         bad item: {0}" -f (& $describe $i)) }
        }
    } catch {
        $ok = $false
        Write-TestResult $false "Display check: health items threw: $($_.Exception.Message)"
    }
    if (-not $ok) { $fail++ }

    return [int]$fail
}

# ============================================================
# GPU KIND + STEAM FOLDER HELPERS
#   Which graphics adapters are dedicated / integrated (used by the system
#   profile, HAGS and "Run games on the fast graphics card"), and where Steam is.
# ============================================================

# Remote-desktop / VM / streaming display adapters (same list as the GPU driver health check)
function Test-GpuVirtual {
    param([string]$Name)
    return [bool]([string]$Name -match 'Remote Display|Hyper-V|Parsec|Virtual Display|Meta Virtual|Citrix|VMware SVGA|VirtualBox')
}

# A separate graphics card: NVIDIA, AMD Radeon RX / Pro, Intel Arc A/B series (A770, A370M, B580).
# Not the integrated "Intel(R) Arc(TM) Graphics" of Core Ultra or "Arc(TM) 140V" of Lunar Lake.
function Test-GpuDedicated {
    param([string]$Name)
    $n = ([string]$Name).Trim()
    if (-not $n -or (Test-GpuVirtual $n)) { return $false }
    # Ryzen APUs report "Radeon(TM) RX Vega 10 Graphics" - that's integrated graphics
    if ($n -match 'Vega\s+\d+\s+Graphics') { return $false }
    return [bool]($n -match 'NVIDIA' -or
                  $n -match 'Radeon(\(TM\))?\s+(RX|Pro)\b' -or
                  $n -match '\bArc(\(TM\))?\s+(Pro\s+)?[AB]\d{2,3}')
}

# Graphics built into the CPU: any Intel that isn't a dedicated Arc card, and AMD
# "Radeon 610M / 760M / 780M / 8060S", "Radeon Vega", "Radeon R7 Graphics", "Radeon(TM) Graphics"
function Test-GpuIntegrated {
    param([string]$Name)
    $n = ([string]$Name).Trim()
    if (-not $n -or (Test-GpuVirtual $n) -or (Test-GpuDedicated $n)) { return $false }
    return [bool]($n -match 'Intel' -or
                  $n -match 'Vega\s+\d+\s+Graphics' -or
                  $n -match 'Radeon(\(TM\))?\s+(\d{3,4}[MS]\b|Vega\b|R\d\s+Graphics|Graphics\b)')
}

# The value of one Name=Value pair inside a "a=1;b=2;" string, or $null if it isn't there
# (the reading side of Set-DxGlobalSetting; pure function, unit-tested)
function Get-DxSetting {
    param([string]$Current, [string]$Name)
    foreach ($part in @(([string]$Current) -split ';')) {
        $t = $part.Trim()
        if (-not $t) { continue }
        $kv = $t -split '=', 2
        if ($kv[0].Trim() -eq $Name) {
            if ($kv.Count -ge 2) { return $kv[1].Trim() }
            return ''
        }
    }
    return $null
}

# Picks the Steam folder from the per-user value (SteamPath) or else the machine-wide one
# (InstallPath), with "/" turned into "\" and no trailing "\" (pure function, unit-tested)
function Select-SteamRoot {
    param([string]$UserPath, [string]$MachinePath)
    foreach ($p in @($UserPath, $MachinePath)) {
        $t = ([string]$p).Trim()
        if ($t) { return $t.Replace('/', '\').TrimEnd('\') }
    }
    return ''
}

# Steam's install folder, or '' if Steam isn't installed. Read-only.
function Get-SteamRoot {
    $user = [string](Get-RegValue 'HKCU:\Software\Valve\Steam' 'SteamPath')
    $machine = [string](Get-RegValue 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' 'InstallPath')
    if (-not $machine) { $machine = [string](Get-RegValue 'HKLM:\SOFTWARE\Valve\Steam' 'InstallPath') }
    return (Select-SteamRoot $user $machine)
}

# ============================================================
# TWEAK DRIFT: WHAT IS SAFE TO RE-APPLY
# Used by Invoke-DriftCheck / Get-TweakDrift. Some journal records
# aren't tweaks (Windows.old cleanup, app updates, the GPU test) and
# some tweaks must never be re-run behind the user's back (they remove
# apps, open menus, or need care).
# ============================================================

# Journal records that aren't tweaks: the drift check ignores them
$Script:DriftIgnoreTitles = @('Remove Windows.old', 'App updates (winget)', 'GPU self-test')

# Added to a drift detail line when a setting has a third value (not the original one)
$Script:DriftMineSuffix = ' (someone picked a different setting - maybe you)'

# Can the drift check re-apply this tweak? Not if it is interactive (app removal menus),
# can't be undone exactly (NoRoundTrip, e.g. Remove OneDrive) or is marked Caution.
function Test-DriftReapplySafe {
    param($Tweak)
    if ($null -eq $Tweak) { return $false }
    return -not ($Tweak.Interactive -or $Tweak.NoRoundTrip -or $Tweak.Caution)
}

# The tweak (from $Script:Tweaks) with this title that applies to this PC, or $null
function Get-DriftTweak {
    param([string]$Title)
    $t = @($Script:Tweaks | Where-Object { $_ -and $_.Title -eq $Title -and ($null -eq $_.Show -or $_.Show) }) | Select-Object -First 1
    return $t
}

# Asks which of the listed tweaks to re-apply; returns their numbers (1-based).
# "A" / "all" = every one except those the user may have changed (Mine).
# Never asks in non-interactive mode.
function Read-DriftPick {
    param([string]$Prompt, $Items)
    $list = @($Items)
    if ($Script:NonInteractive -or $list.Count -eq 0) { return @() }
    Write-Host "  $Prompt " -ForegroundColor White -NoNewline
    $txt = ''
    try { $txt = [string](Read-Host) } catch { $txt = '' }
    if ($txt -match '^\s*(a|all|\*)\s*$') {
        $nums = @()
        for ($i = 0; $i -lt $list.Count; $i++) { if (-not $list[$i].Mine) { $nums += ($i + 1) } }
        return $nums
    }
    return @(Parse-Selection $txt $list.Count)
}

# ============================================================
# WINDOWS SUPPORT STATUS + WINDOWS 11 READINESS
# "Is my Windows still getting security updates?" The last-update
# check can't tell: an old Windows version keeps installing small
# updates but stops getting security fixes. Dates are Microsoft's
# lifecycle dates. Read-only, except the repair tweak
# 'Stop pinning Windows to an old version' (via the change engine).
# ============================================================
$Script:SupportWUKey  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$Script:SupportEsuEnd = '2026-10-13'   # last day of the consumer Windows 10 Extended Security Updates year
$Script:SupportWin10End = '2025-10-14'

# Last day of security updates per build and edition group ('ended' = long ago)
$Script:SupportLifecycle = @(
    @{ Build = 10240; Win = 10; Name = '1507'; HomePro = 'ended';      EntEdu = 'ended';      LTSC = '2025-10-14'; LtscName = 'LTSB 2015' }
    @{ Build = 14393; Win = 10; Name = '1607'; HomePro = 'ended';      EntEdu = 'ended';      LTSC = '2026-10-13'; LtscName = 'LTSB 2016' }
    @{ Build = 17763; Win = 10; Name = '1809'; HomePro = 'ended';      EntEdu = 'ended';      LTSC = '2029-01-09'; LtscName = 'LTSC 2019' }
    @{ Build = 19044; Win = 10; Name = '21H2'; HomePro = '2023-06-13'; EntEdu = '2024-06-11'; LTSC = '2027-01-12'; IoTLTSC = '2032-01-13'; LtscName = 'LTSC 2021' }
    @{ Build = 19045; Win = 10; Name = '22H2'; HomePro = '2025-10-14'; EntEdu = '2025-10-14' }
    @{ Build = 22000; Win = 11; Name = '21H2'; HomePro = '2023-10-10'; EntEdu = '2024-10-08' }
    @{ Build = 22621; Win = 11; Name = '22H2'; HomePro = '2024-10-08'; EntEdu = '2025-10-14' }
    @{ Build = 22631; Win = 11; Name = '23H2'; HomePro = '2025-11-11'; EntEdu = '2026-11-10' }
    @{ Build = 26100; Win = 11; Name = '24H2'; HomePro = '2026-10-13'; EntEdu = '2027-10-12'; LTSC = '2029-10-09'; IoTLTSC = '2034-10-10'; LtscName = 'LTSC 2024' }
    @{ Build = 26200; Win = 11; Name = '25H2'; HomePro = '2027-10-12'; EntEdu = '2028-10-10' }
)

function ConvertTo-SupportDate {
    param([string]$Text)
    return [datetime]::ParseExact($Text, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
}

function Format-SupportMonth {
    param([datetime]$Date)
    return $Date.ToString('MMM yyyy', [Globalization.CultureInfo]::InvariantCulture)
}

# Pure: no registry or WMI, so it can be unit tested with any build/edition/date.
# Returns @{ Status = OK/INFO/WARN; Version; EndDate; Text; Win; Group; IsLtsc } or $null (Server / unknown)
function Get-WindowsSupportStatus {
    param([int]$Build, [string]$EditionId = '', [datetime]$Now = (Get-Date), [string]$DisplayVersion = '')
    if ($EditionId -match '^Server') { return $null }
    if ($Build -le 0) { return $null }

    # Order matters: IoTEnterpriseS must not fall into the IoTEnterprise group
    $group = 'HomePro'   # Home, Pro, Pro Education, Pro for Workstations, and anything unknown
    if     ($EditionId -match '^IoTEnterpriseS') { $group = 'IoTLTSC' }
    elseif ($EditionId -match '^EnterpriseS')    { $group = 'LTSC' }
    elseif ($EditionId -match '^Enterprise$|^EnterpriseN$|^Education|^IoTEnterprise$') { $group = 'EntEdu' }
    $isLtsc = ($group -eq 'LTSC' -or $group -eq 'IoTLTSC')
    $win    = 10
    if ($Build -ge 22000) { $win = 11 }
    $today  = $Now.Date
    $res = @{ Status = 'OK'; Version = $DisplayVersion; EndDate = $null; Text = ''; Win = $win; Group = $group; IsLtsc = $isLtsc }

    if ($Build -lt 10240) {
        $res.Status = 'WARN'
        if (-not $res.Version) { $res.Version = "build $Build" }
        $res.Text = "This Windows version (build $Build) no longer gets security updates - it is older than Windows 10"
        return $res
    }

    $rows     = @($Script:SupportLifecycle | Sort-Object { $_.Build })
    $newest   = $rows[-1]
    $newest11 = @($rows | Where-Object { $_.Win -eq 11 })[-1]
    $row      = @($rows | Where-Object { $_.Build -eq $Build }) | Select-Object -First 1

    if ($Build -gt $newest.Build) {
        if (-not $res.Version) { $res.Version = "build $Build" }
        $res.Text = "Windows $win $($res.Version): newer than this app knows - keep Windows Update on"
        return $res
    }

    $endText = $null
    $label   = ''
    if ($row) {
        if (-not $res.Version) { $res.Version = $row.Name }
        $label = "Windows $win $($res.Version)"
        if ($isLtsc) {
            $endText = $row[$group]
            if (-not $endText -and $group -eq 'IoTLTSC') { $endText = $row['LTSC'] }
            if ($endText -and $row.LtscName) {
                $iot = ''
                if ($group -eq 'IoTLTSC') { $iot = 'IoT ' }
                $label = "Windows $win $iot$($row.LtscName)"
            }
        }
        if (-not $endText) {
            # No LTSC date for this build: LTSC is treated like Enterprise
            if ($group -eq 'HomePro') { $endText = $row['HomePro'] } else { $endText = $row['EntEdu'] }
        }
        if ($isLtsc -and -not $row.LtscName) { $label = "Windows $win $($res.Version) (LTSC)" }
    } elseif ($win -eq 10) {
        # 1511, 1703, 1903, 2004, 21H1 ... all long out of support
        if (-not $res.Version) { $res.Version = "build $Build" }
        $label   = "Windows 10 $($res.Version)"
        $endText = 'ended'
    } else {
        # A Windows 11 build that is no release this app knows (an Insider Preview?)
        if (-not $res.Version) { $res.Version = "build $Build" }
        $res.Text = "Windows 11 $($res.Version): not a release this app knows (Insider Preview?) - support dates not checked"
        return $res
    }

    $ended = ($endText -eq 'ended')
    $end   = $null
    if (-not $ended) { $end = ConvertTo-SupportDate $endText; $res.EndDate = $end }
    $past  = $ended -or ($today -gt $end)
    $soon  = (-not $past) -and (($end - $today).TotalDays -le 90)

    # What to do next
    $upgrade11 = 'install the newest version: Settings > Windows Update'
    if ($Build -lt $newest11.Build) { $upgrade11 += " (look for 'version $($newest11.Name) is available')" }
    $endMonth = 'a while ago'
    if ($end) { $endMonth = Format-SupportMonth $end }

    if (-not $past -and -not $soon) {
        $res.Status = 'OK'
        $res.Text   = "${label}: security updates until $endMonth"
        return $res
    }

    if ($soon) {
        $res.Status = 'INFO'
        if ($isLtsc)       { $res.Text = "${label}: security updates end $endMonth - plan the move to a newer version with whoever set up this PC" }
        elseif ($win -eq 11) { $res.Text = "${label}: security updates end $endMonth - $upgrade11" }
        else               { $res.Text = "${label}: security updates end $endMonth - plan the move to Windows 11" }
        return $res
    }

    # Past the end date
    $res.Status = 'WARN'
    if ($isLtsc) {
        $res.Text = "$label no longer gets security updates (support ended $endMonth)"
    } elseif ($win -eq 11) {
        $res.Text = "$label no longer gets security updates (support ended $endMonth) - $upgrade11"
    } elseif ($Build -eq 19045) {
        $esuEnd = ConvertTo-SupportDate $Script:SupportEsuEnd
        if ($group -eq 'EntEdu') {
            $res.Text = 'Windows 10 no longer gets security updates (support ended Oct 2025) unless your organization pays for Extended Security Updates'
        } elseif ($today -gt $esuEnd) {
            $res.Text = 'Windows 10 no longer gets security updates (support ended Oct 2025; the optional Extended Security Updates year ended Oct 2026)'
        } else {
            $res.Text = "Windows 10 support ended Oct 2025 - this PC only gets security updates if it's enrolled in the optional Extended Security Updates year (until Oct 2026, Settings > Windows Update)"
        }
    } else {
        $res.Text = "$label no longer gets security updates (this version's support ended $endMonth)"
        if ($today -gt (ConvertTo-SupportDate $Script:SupportWin10End)) { $res.Text += ' - and Windows 10 itself is past end of support since Oct 2025' }
        else { $res.Text += ' - update to Windows 10 22H2 or Windows 11 (Settings > Windows Update)' }
    }
    return $res
}

# The support status of this PC (or $null on Server)
function Get-CurrentSupportStatus {
    if ($Script:Sys -and $Script:Sys.IsServer) { return $null }
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = 0
    if ($Script:Sys -and $Script:Sys.Build) { $build = [int]$Script:Sys.Build }
    if (-not $build) { try { $build = [int](Get-RegValue $cv 'CurrentBuildNumber') } catch {} }
    $edition = ''
    if ($Script:Sys -and $Script:Sys.Edition) { $edition = [string]$Script:Sys.Edition }
    if (-not $edition) { $edition = [string](Get-RegValue $cv 'EditionID') }
    # DisplayVersion exists since 20H2; older builds use the table's name
    $dv = [string](Get-RegValue $cv 'DisplayVersion')
    return Get-WindowsSupportStatus -Build $build -EditionId $edition -Now (Get-Date) -DisplayVersion $dv
}

# Microsoft's own Windows 11 compatibility verdict (written by the Compatibility Appraiser task)
function Get-Win11AppraiserVerdict {
    $base = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\TargetVersionUpgradeExperienceIndicators'
    $v = @{ Found = $false; Release = ''; UpgEx = ''; RedReason = ''; CpuBlocked = $false }
    try {
        $best = $null; $bestRank = -1
        foreach ($k in @(Get-ChildItem -LiteralPath $base -ErrorAction Stop)) {
            $name = [string]$k.PSChildName
            # Subkeys are named like CO21H2, NI22H2, GE24H2: newest = highest year/half
            if (-not ($name -match '(\d\d)H(\d)')) { continue }
            $rank = [int]$Matches[1] * 10 + [int]$Matches[2]
            if (-not [string]$k.GetValue('UpgEx', '')) { continue }
            if ($rank -gt $bestRank) { $bestRank = $rank; $best = $k }
        }
        if ($best) {
            $v.Found     = $true
            $v.Release   = [string]$best.PSChildName
            $v.UpgEx     = [string]$best.GetValue('UpgEx', '')
            $v.RedReason = [string]$best.GetValue('RedReason', '')
            $tokens = @($v.RedReason -split '[\s,;|]+' | Where-Object { $_ })
            $v.CpuBlocked = [bool](@($tokens | Where-Object { $_ -match 'Cpu' }).Count -gt 0)
        }
    } catch {}
    return $v
}

# What stops this Windows 10 PC from running Windows 11 (read-only)
function Get-Win11Readiness {
    $r = @{ Failed = @(); BiosOnly = $true; CpuUnknown = $false; LegacyBoot = $false; Mbr = $false; SecureBootOff = $false }
    $s = $Script:Sys

    # TPM 2.0, turned on
    try {
        $tpm = Get-CimSafe 'Win32_Tpm' -Namespace 'root/cimv2/Security/MicrosoftTpm' | Where-Object { $_ } | Select-Object -First 1
        $tpmVer = ''
        if ($tpm -and $tpm.SpecVersion) { $tpmVer = ([string]$tpm.SpecVersion).Split(',')[0].Trim() }
        if (-not $tpm -or $tpm.IsEnabled_InitialValue -eq $false) {
            $r.Failed += 'TPM 2.0 turned on (BIOS: fTPM on AMD, PTT on Intel)'
        } elseif ($tpmVer -and $tpmVer -notlike '2.0*') {
            $r.Failed += "TPM 2.0 (yours reports TPM $tpmVer)"
            $r.BiosOnly = $false
        }
    } catch { Write-Log "SUPPORT tpm check failed: $($_.Exception.Message)" }

    # UEFI boot (PEFirmwareType: 1 = legacy BIOS, 2 = UEFI). Secure Boot must be
    # supported, not switched on, so "off" is only a tip.
    try {
        $fw = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control' 'PEFirmwareType'
        $sbKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State'
        $uefi = $false
        if ($null -ne $fw) { $uefi = ([int]$fw -eq 2) } else { $uefi = Test-RegKey $sbKey }
        if (-not $uefi) {
            $r.LegacyBoot = $true
            $r.BiosOnly   = $false
            $r.Failed    += 'UEFI boot mode instead of Legacy/CSM (BIOS)'
        } else {
            $sb = Get-RegValue $sbKey 'UEFISecureBootEnabled'
            if ($null -ne $sb -and [int]$sb -ne 1) { $r.SecureBootOff = $true }
        }
    } catch { Write-Log "SUPPORT boot mode check failed: $($_.Exception.Message)" }

    # System disk: GPT and at least 64 GB
    $diskBytes = 0.0
    if ($Script:Has.Storage -and (Get-Command Get-Partition -ErrorAction SilentlyContinue) -and (Get-Command Get-Disk -ErrorAction SilentlyContinue)) {
        try {
            $disk = Get-Partition -DriveLetter $env:SystemDrive.Substring(0, 1) -ErrorAction Stop | Get-Disk -ErrorAction Stop | Select-Object -First 1
            if ($disk) {
                if ([string]$disk.PartitionStyle -eq 'MBR') { $r.Mbr = $true }
                if ($disk.Size) { $diskBytes = [double]$disk.Size }
            }
        } catch { Write-Log "SUPPORT disk check failed: $($_.Exception.Message)" }
    }
    if ($r.Mbr) {
        $r.Failed  += 'a GPT system disk (yours is MBR)'
        $r.BiosOnly = $false
    }
    $smallDisk = $false
    if ($diskBytes -gt 0) { $smallDisk = $diskBytes -lt 60e9 }   # "64 GB" disks show a bit less
    elseif ($s -and $s.DiskSizeGB -gt 0) { $smallDisk = $s.DiskSizeGB -lt 55 }
    if ($smallDisk) { $r.Failed += 'a 64 GB or bigger system disk'; $r.BiosOnly = $false }

    # RAM (Windows shows a little less than what's installed) and 64-bit
    if ($s -and $s.RamGB -gt 0 -and $s.RamGB -lt 3.5) { $r.Failed += "4 GB of RAM (yours has $($s.RamGB) GB)"; $r.BiosOnly = $false }
    if ($s -and $s.Arch -eq 'x86') { $r.Failed += '64-bit Windows (yours is 32-bit - needs a clean install)'; $r.BiosOnly = $false }

    # Processor: only Microsoft's appraiser knows the supported-CPU list
    $v = Get-Win11AppraiserVerdict
    if (-not $v.Found) { $r.CpuUnknown = $true }
    elseif ($v.CpuBlocked) { $r.Failed += "a supported processor (Microsoft's check says yours isn't on the Windows 11 list)"; $r.BiosOnly = $false }

    return $r
}

# Pinned by policy to a feature version (TargetReleaseVersion = 1)
function Test-SupportPinned {
    $st = Get-RegState $Script:SupportWUKey 'TargetReleaseVersion'
    return [bool]($st.Exists -and $null -ne $st.Value -and ([string]$st.Value) -eq '1')
}

# Show the repair tweak? Pinned + no longer supported + not set by IT on purpose
function Test-SupportPinFixNeeded {
    try {
        if (-not (Test-SupportPinned)) { return $false }
        $st = Get-CurrentSupportStatus
        if (-not $st -or $st.Status -ne 'WARN') { return $false }
        return [bool](-not (Test-RepairManaged))
    } catch { return $false }
}

function Format-SupportPinNote {
    $text = "A debloat tool or a 'stay on Windows 10 / stay on this version' guide set a policy that keeps Windows on an old version, and that version no longer gets security updates.`nThis removes the pin so Windows Update can offer the newest version again (on Windows 10 that's the free Windows 11 upgrade, if your PC supports it)."
    try {
        $found = @()
        foreach ($n in @('ProductVersion', 'TargetReleaseVersionInfo')) {
            $val = Get-RegValue $Script:SupportWUKey $n
            if ($val) { $found += "$n = $val" }
        }
        if ($found.Count) { $text += "`nFound: TargetReleaseVersion = 1; $($found -join '; ')" }
    } catch {}
    return $text
}

function Invoke-RepairSupportPin {
    foreach ($n in @('TargetReleaseVersion', 'TargetReleaseVersionInfo', 'ProductVersion')) {
        Remove-Reg $Script:SupportWUKey $n
    }
}

# ---------------- for the PC report ----------------
# The support status line, a pin warning, and (on Windows 10) one Windows 11 readiness line
function Get-SupportHealthChecks {
    $results = [System.Collections.Generic.List[object]]::new()
    try {
        if ($Script:Sys -and $Script:Sys.IsServer) { return $results.ToArray() }
        $st = Get-CurrentSupportStatus
        if (-not $st) { return $results.ToArray() }
        $results.Add([pscustomobject]@{ Status = $st.Status; Text = $st.Text })

        if ($st.Status -eq 'WARN' -and (Test-SupportPinFixNeeded)) {
            $results.Add([pscustomobject]@{ Status = 'WARN'; Text = 'Windows Update is pinned to this old version by a policy (option 2 > Fix problems can fix this)' })
        }

        $build = 0
        if ($Script:Sys -and $Script:Sys.Build) { $build = [int]$Script:Sys.Build }
        if (-not $build) { $build = [int](Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'CurrentBuildNumber') }
        if ($build -ge 10240 -and $build -lt 22000 -and -not $st.IsLtsc) {
            $rd = Get-Win11Readiness
            $cpuHint = "CPU: check with Microsoft's PC Health Check app (Windows' own compatibility data is missing - turning off the telemetry tasks, as this app's privacy tweak does, stops it updating)"
            $sbTip = ''
            if ($rd.SecureBootOff) { $sbTip = ' (also turn on Secure Boot in the BIOS - recommended)' }
            if (@($rd.Failed).Count -eq 0) {
                if ($rd.CpuUnknown) {
                    $results.Add([pscustomobject]@{ Status = 'INFO'; Text = "Windows 11: TPM, boot mode, RAM and disk are ready; $cpuHint$sbTip" })
                } else {
                    $results.Add([pscustomobject]@{ Status = 'OK'; Text = "Your PC can run Windows 11 - Settings > Windows Update or Microsoft's Installation Assistant$sbTip" })
                }
            } else {
                $txt = "Windows 11 needs: $(@($rd.Failed) -join ', ')"
                if ($rd.BiosOnly) { $txt += ' - often just BIOS settings' }
                if ($rd.CpuUnknown) { $txt += "; $cpuHint" }
                if ($rd.LegacyBoot -or $rd.Mbr) {
                    $txt += ". Careful: switching the BIOS from Legacy/CSM to UEFI needs the disk converted with MBR2GPT first or Windows won't boot - don't just flip the BIOS setting"
                }
                $results.Add([pscustomobject]@{ Status = 'INFO'; Text = $txt })
            }
        }
    } catch { Write-Log "SUPPORT health check failed: $($_.Exception.Message)" }
    return $results.ToArray()
}

# ---------------- tests ----------------
function Test-SupportStatus {
    $fails = 0
    $check = {
        param([string]$Name, [scriptblock]$Block)
        $ok = $false
        try { $ok = [bool](& $Block) } catch { $Name = "$Name ($($_.Exception.Message))" }
        Write-TestResult $ok "Support status: $Name"
        if ($ok) { return 0 } else { return 1 }
    }
    $d = { param([string]$t) [datetime]::ParseExact($t, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture) }

    $cases = @(
        @{ B = 19045; E = 'Core';           N = '2026-12-01'; S = 'WARN' }
        @{ B = 26200; E = 'Professional';   N = '2026-12-01'; S = 'OK' }
        @{ B = 26100; E = 'Core';           N = '2026-08-01'; S = 'INFO' }
        @{ B = 26100; E = 'Enterprise';     N = '2026-12-01'; S = 'OK' }
        @{ B = 19044; E = 'EnterpriseS';    N = '2026-12-01'; S = 'INFO' }
        @{ B = 99999; E = 'Core';           N = '2026-12-01'; S = 'OK' }
        @{ B = 19045; E = 'Enterprise';     N = '2026-12-01'; S = 'WARN' }
        @{ B = 22631; E = 'Professional';   N = '2026-12-01'; S = 'WARN' }
        @{ B = 17763; E = 'EnterpriseS';    N = '2026-12-01'; S = 'OK' }
        @{ B = 18363; E = 'Professional';   N = '2026-12-01'; S = 'WARN' }
    )
    foreach ($c in $cases) {
        $fails += & $check "$($c.B) $($c.E) on $($c.N) is $($c.S)" {
            $r = Get-WindowsSupportStatus -Build $c.B -EditionId $c.E -Now (& $d $c.N)
            if (-not $r) { throw 'returned nothing' }
            if (-not ([string]$r.Text).Trim()) { throw 'no text' }
            if ($r.Status -ne $c.S) { throw "got $($r.Status): $($r.Text)" }
            $true
        }
    }
    $fails += & $check 'IoTEnterpriseS is not mistaken for IoTEnterprise (24H2 IoT LTSC ends 2034)' {
        $r = Get-WindowsSupportStatus -Build 26100 -EditionId 'IoTEnterpriseS' -Now (& $d '2026-12-01')
        ($r.Status -eq 'OK') -and ($r.EndDate -is [datetime]) -and ($r.EndDate.Year -eq 2034)
    }
    $fails += & $check 'Windows 10 Home text says support ended' {
        $r = Get-WindowsSupportStatus -Build 19045 -EditionId 'Core' -Now (& $d '2026-12-01')
        ([string]$r.Text) -match 'no longer gets security updates'
    }
    $fails += & $check 'LTSC is never told to upgrade' {
        $r = Get-WindowsSupportStatus -Build 10240 -EditionId 'EnterpriseS' -Now (& $d '2026-12-01')
        ($r.Status -eq 'WARN') -and (([string]$r.Text) -notmatch 'Windows Update|Windows 11')
    }
    $fails += & $check 'Server editions return nothing' {
        $null -eq (Get-WindowsSupportStatus -Build 20348 -EditionId 'ServerDatacenter' -Now (& $d '2026-12-01'))
    }
    $fails += & $check 'Get-CurrentSupportStatus runs on this PC' {
        $r = Get-CurrentSupportStatus
        if ($r) { Write-Host "         this PC: [$($r.Status)] $($r.Text)" } else { Write-Host '         this PC: not checked (Windows Server)' }
        ($null -eq $r) -or (@('OK', 'WARN', 'INFO') -contains $r.Status)
    }
    $fails += & $check 'Get-Win11Readiness runs' {
        $r = Get-Win11Readiness
        ($r -is [hashtable]) -and ($r.ContainsKey('Failed')) -and ($r.CpuUnknown -is [bool])
    }
    $fails += & $check 'Get-SupportHealthChecks runs and every result has a valid status' {
        $h = @(Get-SupportHealthChecks)
        foreach ($c in $h) { if (@('OK', 'WARN', 'INFO') -notcontains [string]$c.Status -or -not ([string]$c.Text).Trim()) { throw "bad item: $($c.Status) $($c.Text)" } }
        $true
    }
    $fails += & $check 'pin repair tweak visibility check returns true/false' { (Test-SupportPinFixNeeded) -is [bool] }
    return [int]$fails
}

# ============================================================
# FIX GAMES THAT WON'T START (Visual C++ / DirectX runtimes)
# "MSVCP140.dll was not found", "VCRUNTIME140_1.dll is missing" and
# "d3dx9_43.dll is missing" are the most common reasons a game or
# launcher won't start. Apps built with Visual Studio 2022 17.10 and
# newer can also crash (in std::mutex) when the installed Visual C++
# runtime is older than 14.40.
# The checks only read the registry, files and event logs. The fix
# installs the runtime with winget, one question per runtime. Installs
# are not tweaks, so they are not put in the undo journal (Preview
# still shows them). Nothing is ever uninstalled.
# ============================================================
$Script:VcMinVersion    = New-Object System.Version(14, 40, 0, 0)
$Script:RuntimeLastExit = $null
$Script:RuntimeWhere    = "PC check-up > Fix games that won't start"
# Faulting modules (Application Error 1000) that mean "crashed inside the VC++ runtime"
$Script:VcCrashModulePattern = '^(msvcp140|vcruntime140|vcruntime140_1|msvcp140_1|msvcp140_2|concrt140)\.dll$'
# DLL names in "... was not found / is missing" popups (DLL names are never translated)
$Script:RuntimePopupPattern  = '(?i)\b((?:msvcp|msvcr|vcruntime)\d+[a-z0-9_]*\.dll|mfcm?140u?\.dll|concrt140\.dll|d3dx9_\d+\.dll|d3dx1[01]_\d+\.dll|xinput1_3\.dll|d3dcompiler_43\.dll|xaudio2_7\.dll)\b'

# 'v14.40.33810.00' / '14.36.32532' -> [version] with all 4 parts (or $null)
function ConvertFrom-VcVersion {
    param([string]$Text)
    try {
        $t = ([string]$Text).Trim()
        if ($t -match '^[vV]') { $t = $t.Substring(1) }
        if (-not ($t -match '^(\d{1,9})\.(\d{1,9})(?:\.(\d{1,9}))?(?:\.(\d{1,9}))?')) { return $null }
        $maj = [int]$Matches[1]; $min = [int]$Matches[2]; $bld = 0; $rev = 0
        if ($Matches[3]) { $bld = [int]$Matches[3] }
        if ($Matches[4]) { $rev = [int]$Matches[4] }
        return (New-Object System.Version($maj, $min, $bld, $rev))
    } catch { return $null }
}

# '14.40.33810' (or '14.40' with -Short). $null -> 'unknown'
function Format-VcVersion {
    param($Version, [switch]$Short)
    if ($null -eq $Version) { return 'unknown' }
    $v = ConvertFrom-VcVersion ([string]$Version)
    if ($null -eq $v) { return [string]$Version }
    if ($Short) { return ('{0}.{1}' -f $v.Major, $v.Minor) }
    return ('{0}.{1}.{2}' -f $v.Major, $v.Minor, $v.Build)
}

# True when a VC++ 2015-2022 runtime version is older than 14.40
# (always compared with 4 parts: [version]'14.40' would sort below 14.40.0.0)
function Test-VcRuntimeOutdated {
    param($Version)
    if ($null -eq $Version) { return $false }
    $v = ConvertFrom-VcVersion ([string]$Version)
    if ($null -eq $v) { return $false }
    return [bool]($v -lt $Script:VcMinVersion)
}

# Which runtime a DLL belongs to: 'VC' (Visual C++ 2015-2022), 'VCOld'
# (Visual C++ 2013 or older - not fixed by the 2015-2022 runtime),
# 'DirectX' (old DirectX 9/10/11 files from the DirectX End-User Runtime) or $null
function Get-RuntimeForModule {
    param([string]$Name)
    $n = ([string]$Name).Trim()
    if (-not $n) { return $null }
    try { $n = [System.IO.Path]::GetFileName($n) } catch {}
    $n = $n.ToLower()
    if ($n -match '^(msvcp140(_1|_2|_atomic_wait|_codecvt_ids)?|vcruntime140(_1)?|concrt140|vccorlib140|vcomp140|vcamp140|mfc140u?|mfcm140u?)\.dll$') { return 'VC' }
    if ($n -match '^(msvcp|msvcr)(71|80|90|100|110|120)\.dll$') { return 'VCOld' }
    if ($n -match '^(d3dx9_\d+|d3dx10(_\d+)?|d3dx11_\d+|d3dcompiler_(3\d|4[0-3])|xinput1_[123]|xaudio2_[0-7]|x3daudio1_\d+|xactengine\d_\d+)\.dll$') { return 'DirectX' }
    return $null
}

# Runtimes to check on this PC: x64 + x86 (+ arm64 on ARM64 Windows), x86 only on 32-bit Windows
function Get-RuntimeArchList {
    if (-not [Environment]::Is64BitOperatingSystem) { return @('x86') }
    $arch = [string]$env:PROCESSOR_ARCHITEW6432
    if (-not $arch) { $arch = [string]$env:PROCESSOR_ARCHITECTURE }
    $machineArch = [string](Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' 'PROCESSOR_ARCHITECTURE')
    if ($arch -match 'ARM64' -or $machineArch -match 'ARM64') { return @('x64', 'x86', 'arm64') }
    return @('x64', 'x86')
}

# What is installed. Runtimes = one entry per architecture; DirectX9 = the
# old d3dx9_43.dll is present (only reported when a crash points to it).
function Get-RuntimeStatus {
    $list  = [System.Collections.Generic.List[object]]::new()
    $archs = @(Get-RuntimeArchList)
    $is64  = [Environment]::Is64BitOperatingSystem
    $isArm = $archs -contains 'arm64'
    $winDir = [string]$env:windir
    if (-not $winDir) { $winDir = [string]$env:SystemRoot }
    $sys32 = Join-Path $winDir 'System32'
    if ($is64 -and -not [Environment]::Is64BitProcess) { $sys32 = Join-Path $winDir 'Sysnative' }   # 32-bit PowerShell sees SysWOW64 as System32
    $wow = Join-Path $winDir 'SysWOW64'
    $roots = @(
        'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes'
    )
    foreach ($a in $archs) {
        $installed = $false; $ver = $null; $source = ''
        foreach ($root in $roots) {
            $key = "$root\$a"
            $inst = Get-RegValue $key 'Installed'
            if ($null -eq $inst) { continue }
            $instNum = 0
            try { $instNum = [int]$inst } catch {}
            if ($instNum -ne 1) { continue }
            $installed = $true; $source = 'registry'
            $v = ConvertFrom-VcVersion ([string](Get-RegValue $key 'Version'))
            if ($v -and (-not $ver -or $v -gt $ver)) { $ver = $v }
        }
        # Fallback (and cross-check): the DLL that apps actually load. Not on
        # ARM64 Windows, where System32 doesn't hold a plain x64 copy.
        $dll = $null
        if ($a -eq 'x86') {
            if ($is64) { $dll = Join-Path $wow 'msvcp140.dll' } else { $dll = Join-Path $sys32 'msvcp140.dll' }
        } elseif ($a -eq 'x64' -and -not $isArm) {
            $dll = Join-Path $sys32 'msvcp140.dll'
        }
        if ($dll -and (Test-FileExists $dll)) {
            $fv = $null
            try {
                $vi = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($dll)
                $fv = New-Object System.Version([int]$vi.FileMajorPart, [int]$vi.FileMinorPart, [int]$vi.FileBuildPart, [int]$vi.FilePrivatePart)
            } catch { $fv = $null }
            if ($fv -and $fv.Major -ge 14) {
                if (-not $installed) { $installed = $true; $source = 'file' }
                if (-not $ver -or $fv -gt $ver) { $ver = $fv }
            }
        }
        $list.Add([pscustomobject]@{
            Arch      = $a
            Installed = [bool]$installed
            Version   = $ver
            Outdated  = [bool]($installed -and (Test-VcRuntimeOutdated $ver))
            Source    = $source
            WingetId  = "Microsoft.VCRedist.2015+.$a"
            Url       = "https://aka.ms/vs/17/release/vc_redist.$a.exe"
        })
    }
    $dx9 = (Test-FileExists (Join-Path $sys32 'd3dx9_43.dll'))
    if ($is64) { $dx9 = $dx9 -or (Test-FileExists (Join-Path $wow 'd3dx9_43.dll')) }
    return [pscustomobject]@{ Runtimes = $list.ToArray(); DirectX9 = [bool]$dx9 }
}

# Crash evidence from the last $Days days:
#  VcCrashes   - apps whose crash (Application Error 1000) was inside a VC++ runtime DLL
#  MissingDlls - "MSVCP140.dll was not found"-style popups (System log, Application Popup 26).
#                Medium confidence: the popup text is matched for DLL names only.
function Get-RuntimeCrashEvidence {
    param([int]$Days = 30)
    $since   = (Get-Date).AddDays(-$Days)
    $vcApps  = @{}
    $missing = @{}
    try {
        foreach ($e in @(Get-CrashEvents @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $since })) {
            $app = ''; $mod = ''
            try { $app = ([string]$e.Properties[0].Value).Trim() } catch {}
            try { $mod = ([string]$e.Properties[3].Value).Trim() } catch {}
            if (-not $mod) { continue }
            $leaf = $mod
            try { $leaf = [System.IO.Path]::GetFileName($mod) } catch {}
            if ($leaf -notmatch $Script:VcCrashModulePattern) { continue }
            if (-not $app) { $app = '(unknown app)' }
            $key = $app.ToLower()
            if (-not $vcApps.ContainsKey($key)) { $vcApps[$key] = [pscustomobject]@{ App = $app; Times = 0; Module = $leaf } }
            $vcApps[$key].Times = $vcApps[$key].Times + 1
        }
    } catch { Write-Log "RUNTIME crash events failed: $($_.Exception.Message)" }
    try {
        foreach ($e in @(Get-CrashEvents @{ LogName = 'System'; ProviderName = 'Application Popup'; Id = 26; StartTime = $since })) {
            $text = ''
            try { $text = (@($e.Properties | ForEach-Object { [string]$_.Value }) -join ' ') } catch {}
            if (-not $text) { try { $text = [string]$e.Message } catch {} }
            if (-not $text) { continue }
            if (-not ($text -match $Script:RuntimePopupPattern)) { continue }
            $dll = [string]$Matches[1]
            $kind = Get-RuntimeForModule $dll
            if (-not $kind) { continue }
            $app = ''
            if ($text -match '([^\\/:*?"<>|\s]+\.exe)\b') { $app = [string]$Matches[1] }
            $key = $dll.ToLower()
            if (-not $missing.ContainsKey($key)) {
                $missing[$key] = [pscustomobject]@{ Dll = $dll; Kind = $kind; Times = 0; Apps = (New-Object System.Collections.Generic.List[string]) }
            }
            $missing[$key].Times = $missing[$key].Times + 1
            if ($app -and -not $missing[$key].Apps.Contains($app)) { $missing[$key].Apps.Add($app) }
        }
    } catch { Write-Log "RUNTIME popup events failed: $($_.Exception.Message)" }
    $byTimes = @{ Expression = { $_.Times }; Descending = $true }
    return [pscustomobject]@{
        Days        = [int]$Days
        VcCrashes   = @($vcApps.Values | Sort-Object -Property $byTimes, App)
        MissingDlls = @($missing.Values | Sort-Object -Property $byTimes, Dll)
    }
}

# Short lines for the PC report's health checks (nothing when all is fine).
# -Status / -Evidence are only passed by the self-test.
function Get-RuntimeHealthChecks {
    param($Status, $Evidence)
    $results = [System.Collections.Generic.List[object]]::new()
    $where = " - $($Script:RuntimeWhere)"
    try {
        if ($null -eq $Status) { $Status = Get-RuntimeStatus }
        if ($null -eq $Evidence) { $Evidence = Get-RuntimeCrashEvidence }
        $rts = @($Status.Runtimes | Where-Object { $_ })
        # Missing / outdated is only a warning when something actually failed
        # because of it (a crash inside it or a "VC DLL missing" popup); a missing x64 one always is
        $hasVcEvidence = $false
        if ($Evidence) {
            if (@($Evidence.VcCrashes | Where-Object { $_ }).Count) { $hasVcEvidence = $true }
            if (@($Evidence.MissingDlls | Where-Object { $_ -and [string]$_.Kind -eq 'VC' }).Count) { $hasVcEvidence = $true }
        }
        $rtStatus = 'INFO'
        if ($hasVcEvidence) { $rtStatus = 'WARN' }
        foreach ($rt in @($rts | Where-Object { -not $_.Installed })) {
            $missStatus = $rtStatus
            if ([string]$rt.Arch -eq 'x64') { $missStatus = 'WARN' }
            $results.Add([pscustomobject]@{ Status = $missStatus; Text = "Visual C++ runtime ($($rt.Arch)) is missing - many games and launchers need it$where" })
        }
        $old = @($rts | Where-Object { $_.Installed -and $_.Outdated })
        if ($old.Count) {
            $lowest = @($old | Sort-Object -Property { ConvertFrom-VcVersion ([string]$_.Version) })[0]
            $archText = @($old | ForEach-Object { $_.Arch }) -join ', '
            $results.Add([pscustomobject]@{ Status = $rtStatus; Text = "Visual C++ runtime ($archText) is outdated ($(Format-VcVersion $lowest.Version -Short)) - apps built with newer tools can crash$where" })
        }
        $needsFix = @($rts | Where-Object { -not $_.Installed -or $_.Outdated }).Count -gt 0
        $days = 30
        if ($Evidence -and $Evidence.Days) { $days = [int]$Evidence.Days }
        # With an up-to-date runtime, a crash inside it is usually the app's own bug - so only INFO then
        $crashStatus = 'INFO'
        if ($needsFix) { $crashStatus = 'WARN' }
        foreach ($c in @($Evidence.VcCrashes | Where-Object { $_ } | Select-Object -First 3)) {
            $results.Add([pscustomobject]@{ Status = $crashStatus; Text = "$($c.App) crashed $($c.Times) time(s) inside the Visual C++ runtime in the last $days days$where" })
        }
        foreach ($m in @($Evidence.MissingDlls | Where-Object { $_ } | Select-Object -First 3)) {
            $who = 'A program'
            $apps = @($m.Apps | Where-Object { $_ })
            if ($apps.Count) { $who = (@($apps | Select-Object -First 2)) -join ', ' }
            switch ([string]$m.Kind) {
                'VC'      { $what = "$($m.Dll) (Visual C++ runtime)" }
                'VCOld'   { $what = "$($m.Dll) (an older Visual C++ runtime)" }
                'DirectX' {
                    if ($Status.DirectX9) { $what = "$($m.Dll) (old DirectX file)" }
                    else { $what = "$($m.Dll) (old DirectX file - the DirectX End-User Runtime isn't installed)" }
                }
                default   { $what = [string]$m.Dll }
            }
            $results.Add([pscustomobject]@{ Status = 'INFO'; Text = "$who couldn't start because $what was missing ($($m.Times) time(s) in the last $days days)$where" })
        }
    } catch { Write-Log "HEALTH runtime check failed: $($_.Exception.Message)" }
    return $results.ToArray()
}

# PC check-up menu: "Fix games that won't start"
function Invoke-RuntimeFix {
    Section "Fix games that won't start (Visual C++ / DirectX)"
    Write-Host "   Checking the Visual C++ runtimes and recent crashes (nothing is changed yet)..." -ForegroundColor Gray
    $st = Get-RuntimeStatus
    $ev = $null
    try { $ev = Get-RuntimeCrashEvidence } catch { Write-Log "RUNTIME evidence failed: $($_.Exception.Message)" }
    $rts = @($st.Runtimes | Where-Object { $_ })

    foreach ($rt in $rts) {
        $label = "Visual C++ 2015-2022 runtime ($($rt.Arch))"
        if (-not $rt.Installed)  { Warn "${label}: missing" }
        elseif ($rt.Outdated)    { Warn "${label}: $(Format-VcVersion $rt.Version) - outdated (apps built with current tools need 14.40 or newer)" }
        elseif ($rt.Version)     { Done "${label}: $(Format-VcVersion $rt.Version)" }
        else                     { Done "${label}: installed" }
    }
    $vcCrashes = @()
    $missing   = @()
    if ($ev) {
        $vcCrashes = @($ev.VcCrashes | Where-Object { $_ })
        $missing   = @($ev.MissingDlls | Where-Object { $_ })
    }
    if ($vcCrashes.Count -or $missing.Count) {
        Write-Host ""
        Write-Host "   In the last $($ev.Days) days:" -ForegroundColor White
        foreach ($c in @($vcCrashes | Select-Object -First 5)) {
            Info "- $($c.App) crashed $($c.Times) time(s) inside the Visual C++ runtime ($($c.Module))"
        }
        foreach ($m in $missing) {
            $apps = @($m.Apps | Where-Object { $_ })
            $forApps = ''
            if ($apps.Count) { $forApps = " (" + ((@($apps | Select-Object -First 3)) -join ', ') + ")" }
            Info "- Windows said '$($m.Dll) is missing' $($m.Times) time(s)$forApps"
        }
    }

    $dxMissing = @($missing | Where-Object { $_.Kind -eq 'DirectX' })
    if ($dxMissing.Count) {
        Write-Host ""
        Warn "A game needs the old DirectX files ($((@($dxMissing | ForEach-Object { $_.Dll })) -join ', '))"
        Info "Install the DirectX End-User Runtime from Microsoft (search 'DirectX End-User Runtime Web Installer' on microsoft.com)"
    }
    $oldVc = @($missing | Where-Object { $_.Kind -eq 'VCOld' })
    if ($oldVc.Count) {
        Write-Host ""
        Warn "A program needs an older Visual C++ runtime ($((@($oldVc | ForEach-Object { $_.Dll })) -join ', '))"
        Info "Reinstall that program (it usually brings it along), or get that version from Microsoft's 'Visual C++ Redistributable' download page."
    }

    $todo = @($rts | Where-Object { -not $_.Installed -or $_.Outdated })
    if ($todo.Count -eq 0) {
        Write-Host ""
        Done "The Visual C++ runtimes are installed and up to date."
        if ($vcCrashes.Count) { Info "So the crashes above are most likely a bug in the app itself - update it, or verify/repair its files in Steam or its launcher." }
        return
    }

    $wgExe = $null
    try { $wgExe = Get-WingetExe } catch {}
    if (-not $wgExe) {
        Write-Host ""
        Info "winget isn't available on this PC - download and run these from Microsoft:"
        foreach ($rt in $todo) { Info "  Visual C++ runtime ($($rt.Arch)): $($rt.Url)" }
        return
    }
    try { Get-WingetVersion $wgExe | Out-Null } catch {}

    $Script:CurrentRecord = $null   # installs are not tweaks: nothing goes in the undo journal
    $previewHeader = $false
    $okCount = 0
    foreach ($rt in $todo) {
        $what = "Install the Visual C++ runtime ($($rt.Arch))"
        if ($rt.Installed) { $what = "Update the Visual C++ runtime ($($rt.Arch)) from $(Format-VcVersion $rt.Version) to the latest" }
        if (-not (Ask "${what}?" 'REC' "Free, from Microsoft, installed with winget (needs internet).`nCan't be undone automatically, but it's safe to keep - nothing is uninstalled.")) {
            Skip $what
            continue
        }
        if ($Script:NonInteractive) { continue }   # never install from the self-test
        if ($Script:Preview -and -not $previewHeader) {
            $Script:PreviewLog.Add("")
            $Script:PreviewLog.Add("== Fix games that won't start (Visual C++ runtimes) ==")
            $previewHeader = $true
        }
        # An installed-but-old runtime: if "install" doesn't update it, try "upgrade"
        $verbs = @('install')
        if ($rt.Installed) { $verbs += 'upgrade' }
        $after = $null
        $fixed = $false
        foreach ($verb in $verbs) {
            $wgArgs = @($verb, '--id', $rt.WingetId, '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements')
            if ($Script:WingetSupportsNoInteractivity) { $wgArgs += '--disable-interactivity' }
            $verbText = 'Install'
            if ($verb -eq 'upgrade') { $verbText = 'Upgrade' }
            $Script:RuntimeLastExit = $null
            if (-not $Script:Preview) { Pink "     $verbText Visual C++ runtime ($($rt.Arch))..." }
            try {
                Invoke-Step "$verbText Microsoft Visual C++ 2015-2022 runtime ($($rt.Arch)) with winget - can't be undone automatically" {
                    & $wgExe @wgArgs | Out-Host
                    $Script:RuntimeLastExit = $LASTEXITCODE
                }
            } catch {
                Write-Log "winget $verb $($rt.WingetId) failed: $($_.Exception.Message)"
            }
            if ($Script:Preview) { break }
            Write-Log "winget $verb $($rt.WingetId) exit code $($Script:RuntimeLastExit)"
            # 3010 / 1641 = installed, restart needed. Success itself is judged by checking again
            # (the exit code isn't reliable: 1638 means a newer one was already there).
            if ($Script:RuntimeLastExit -eq 3010 -or $Script:RuntimeLastExit -eq 1641) { $Script:NeedsReboot = $true }
            $after = @(@((Get-RuntimeStatus).Runtimes) | Where-Object { $_ -and $_.Arch -eq $rt.Arch }) | Select-Object -First 1
            if ($after -and $after.Installed -and -not $after.Outdated) { $fixed = $true; break }
        }
        if ($Script:Preview) { continue }
        if ($fixed) {
            $okCount++
            Done "Visual C++ runtime ($($rt.Arch)): now $(Format-VcVersion $after.Version)"
        } else {
            Warn "couldn't install the Visual C++ runtime ($($rt.Arch)) - download it from Microsoft: $($rt.Url)"
            $Script:Failed.Add("Visual C++ runtime ($($rt.Arch))")
        }
    }

    if ($Script:Preview) { Save-PreviewReport; return }
    if ($okCount -gt 0) {
        $Script:Applied.Add("Installed/updated $okCount Visual C++ runtime(s)")
        Write-Host ""
        if ($Script:NeedsReboot) { Info "Restart your PC, then try the game again." }
        else { Info "Try the game again. If it still won't start, restart the PC first." }
    }
}

# Self-test: version parsing, outdated rule, DLL mapping, health lines from
# made-up data, real read-only checks. Never installs anything.
function Test-RuntimeCheck {
    $fails = 0
    $check = {
        param([string]$Name, [scriptblock]$Block)
        $ok = $false
        try { $ok = [bool](& $Block) } catch { $Name = "$Name ($($_.Exception.Message))" }
        Write-TestResult $ok "Runtime check: $Name"
        if ($ok) { return 0 } else { return 1 }
    }

    $fails += & $check "'v14.40.33810.00' -> 14.40.33810.0" {
        $v = ConvertFrom-VcVersion 'v14.40.33810.00'
        ($v -is [version]) -and $v -eq (New-Object System.Version(14, 40, 33810, 0))
    }
    $fails += & $check "' V14.29.30139.00 ' -> 14.29.30139.0" { (ConvertFrom-VcVersion ' V14.29.30139.00 ') -eq (New-Object System.Version(14, 29, 30139, 0)) }
    $fails += & $check "'14.36.32532' -> 14.36.32532.0"       { (ConvertFrom-VcVersion '14.36.32532') -eq (New-Object System.Version(14, 36, 32532, 0)) }
    $fails += & $check "'' and 'not a version' -> nothing"     { ($null -eq (ConvertFrom-VcVersion '')) -and ($null -eq (ConvertFrom-VcVersion 'not a version')) }
    $fails += & $check '14.36 is outdated'                     { Test-VcRuntimeOutdated 'v14.36.32532.00' }
    $fails += & $check '14.40 is not outdated'                 { -not (Test-VcRuntimeOutdated 'v14.40.33810.00') }
    $fails += & $check "[version]'14.40' is not outdated"      { -not (Test-VcRuntimeOutdated ([version]'14.40')) }
    $fails += & $check '14.42 is not outdated'                 { -not (Test-VcRuntimeOutdated ([version]'14.42.34433.0')) }
    $fails += & $check 'unknown version is not outdated'       { -not (Test-VcRuntimeOutdated $null) }
    $fails += & $check "'MSVCP140.dll' -> VC"                  { (Get-RuntimeForModule 'MSVCP140.dll') -eq 'VC' }
    $fails += & $check "'VCRUNTIME140_1.dll' -> VC"            { (Get-RuntimeForModule 'VCRUNTIME140_1.dll') -eq 'VC' }
    $fails += & $check "full path to msvcp140.dll -> VC"       { (Get-RuntimeForModule 'C:\Windows\System32\msvcp140.dll') -eq 'VC' }
    $fails += & $check "'d3dx9_43.dll' -> DirectX"             { (Get-RuntimeForModule 'd3dx9_43.dll') -eq 'DirectX' }
    $fails += & $check "'XINPUT1_3.DLL' -> DirectX"            { (Get-RuntimeForModule 'XINPUT1_3.DLL') -eq 'DirectX' }
    $fails += & $check "'msvcr120.dll' -> VCOld"               { (Get-RuntimeForModule 'msvcr120.dll') -eq 'VCOld' }
    $fails += & $check "'kernel32.dll' -> nothing"             { $null -eq (Get-RuntimeForModule 'kernel32.dll') }
    $fails += & $check 'popup text: DLL name found' {
        $t = 'Game.exe - System Error The code execution cannot proceed because MSVCP140.dll was not found. Reinstalling the program may fix this problem.'
        ($t -match $Script:RuntimePopupPattern) -and $Matches[1] -eq 'MSVCP140.dll'
    }

    $tail = "PC check-up > Fix games that won't start"
    $fails += & $check 'health lines from made-up data (x86 missing, x64 14.36, crashes, DirectX popup)' {
        $fakeStatus = [pscustomobject]@{
            Runtimes = @(
                [pscustomobject]@{ Arch = 'x64'; Installed = $true;  Version = (New-Object System.Version(14, 36, 32532, 0)); Outdated = $true }
                [pscustomobject]@{ Arch = 'x86'; Installed = $false; Version = $null; Outdated = $false }
            )
            DirectX9 = $false
        }
        $fakeEv = [pscustomobject]@{
            Days        = 30
            VcCrashes   = @([pscustomobject]@{ App = 'Game.exe'; Times = 3; Module = 'msvcp140.dll' })
            MissingDlls = @([pscustomobject]@{ Dll = 'd3dx9_43.dll'; Kind = 'DirectX'; Times = 1; Apps = @('OldGame.exe') })
        }
        $h = @(Get-RuntimeHealthChecks -Status $fakeStatus -Evidence $fakeEv)
        if ($h.Count -ne 4) { throw "expected 4 lines, got $($h.Count)" }
        $texts = @($h | ForEach-Object { [string]$_.Text })
        if (-not @($h | Where-Object { $_.Status -eq 'WARN' -and $_.Text -match '^Visual C\+\+ runtime \(x86\) is missing' }).Count) { throw 'no x86 missing WARN line (crash evidence)' }
        if (-not @($h | Where-Object { $_.Status -eq 'WARN' -and $_.Text -match 'Visual C\+\+ runtime \(x64\) is outdated \(14\.36\)' }).Count) { throw 'no outdated WARN line (crash evidence)' }
        if (-not @($h | Where-Object { $_.Status -eq 'WARN' -and $_.Text -match '^Game\.exe crashed 3 time' }).Count) { throw 'no crash line' }
        if (-not @($h | Where-Object { $_.Status -eq 'INFO' -and $_.Text -match 'd3dx9_43\.dll' }).Count) { throw 'no DirectX line' }
        foreach ($t in $texts) { if (-not $t.EndsWith($tail)) { throw "line doesn't point to the fix: $t" } }
        $true
    }
    $fails += & $check 'x86 missing / x64 outdated with no crash or popup -> INFO; x64 missing -> WARN' {
        $noEv = [pscustomobject]@{ Days = 30; VcCrashes = @(); MissingDlls = @([pscustomobject]@{ Dll = 'd3dx9_43.dll'; Kind = 'DirectX'; Times = 1; Apps = @() }) }
        $st1 = [pscustomobject]@{
            Runtimes = @(
                [pscustomobject]@{ Arch = 'x64'; Installed = $true;  Version = (New-Object System.Version(14, 36, 32532, 0)); Outdated = $true }
                [pscustomobject]@{ Arch = 'x86'; Installed = $false; Version = $null; Outdated = $false }
            )
            DirectX9 = $true
        }
        $h1 = @(Get-RuntimeHealthChecks -Status $st1 -Evidence $noEv)
        if (-not @($h1 | Where-Object { $_.Status -eq 'INFO' -and $_.Text -match '\(x86\) is missing' }).Count) { throw 'x86 missing is not INFO' }
        if (-not @($h1 | Where-Object { $_.Status -eq 'INFO' -and $_.Text -match '\(x64\) is outdated' }).Count) { throw 'outdated is not INFO' }
        if (@($h1 | Where-Object { $_.Status -eq 'WARN' }).Count) { throw 'a WARN without evidence' }
        $st2 = [pscustomobject]@{ Runtimes = @([pscustomobject]@{ Arch = 'x64'; Installed = $false; Version = $null; Outdated = $false }); DirectX9 = $true }
        $h2 = @(Get-RuntimeHealthChecks -Status $st2 -Evidence $noEv)
        if (-not @($h2 | Where-Object { $_.Status -eq 'WARN' -and $_.Text -match '\(x64\) is missing' }).Count) { throw 'x64 missing is not WARN' }
        $true
    }
    $fails += & $check 'no health lines when everything is fine' {
        $okStatus = [pscustomobject]@{
            Runtimes = @([pscustomobject]@{ Arch = 'x64'; Installed = $true; Version = (New-Object System.Version(14, 40, 33810, 0)); Outdated = $false })
            DirectX9 = $true
        }
        $noEv = [pscustomobject]@{ Days = 30; VcCrashes = @(); MissingDlls = @() }
        @(Get-RuntimeHealthChecks -Status $okStatus -Evidence $noEv).Count -eq 0
    }
    $fails += & $check 'Get-RuntimeStatus reads this PC' {
        $s = Get-RuntimeStatus
        $rts = @($s.Runtimes | Where-Object { $_ })
        if ($rts.Count -lt 1) { throw 'no runtimes listed' }
        if ([Environment]::Is64BitOperatingSystem -and (@($rts | ForEach-Object { $_.Arch }) -notcontains 'x64' -or @($rts | ForEach-Object { $_.Arch }) -notcontains 'x86')) { throw 'x64/x86 not both listed' }
        foreach ($rt in $rts) {
            if (@('x64', 'x86', 'arm64') -notcontains $rt.Arch) { throw "bad arch $($rt.Arch)" }
            if ($rt.Installed -isnot [bool] -or $rt.Outdated -isnot [bool]) { throw 'Installed/Outdated not true/false' }
            if ($null -ne $rt.Version -and $rt.Version -isnot [version]) { throw 'Version is not a version' }
            Write-Host ("         {0}: installed={1} version={2} ({3})" -f $rt.Arch, $rt.Installed, (Format-VcVersion $rt.Version), $rt.Source)
        }
        if ($s.DirectX9 -isnot [bool]) { throw 'DirectX9 not true/false' }
        $true
    }
    $fails += & $check 'Get-RuntimeCrashEvidence runs' {
        $e = Get-RuntimeCrashEvidence
        if ($null -eq $e) { throw 'returned nothing' }
        Write-Host ("         {0} app(s) crashed in the VC++ runtime, {1} missing-DLL popup(s)" -f @($e.VcCrashes).Count, @($e.MissingDlls).Count)
        $true
    }
    $fails += & $check 'Get-RuntimeHealthChecks runs on this PC' {
        foreach ($c in @(Get-RuntimeHealthChecks)) {
            if (@('OK', 'WARN', 'INFO') -notcontains $c.Status -or -not $c.Text) { throw "bad item: $($c.Status) $($c.Text)" }
        }
        $true
    }
    $fails += & $check 'Invoke-RuntimeFix installs nothing in non-interactive mode' {
        $wasNI = $Script:NonInteractive
        $appliedBefore = $Script:Applied.Count
        $Script:RuntimeLastExit = 'not run'
        try {
            $Script:NonInteractive = $true
            Invoke-RuntimeFix | Out-Null
        } finally { $Script:NonInteractive = $wasNI }
        if ($Script:RuntimeLastExit -ne 'not run') { throw 'winget was run' }
        $Script:RuntimeLastExit = $null
        $Script:Applied.Count -eq $appliedBefore
    }
    return [int]$fails
}

# ============================================================
# "WHY IS MY PC SLOW RIGHT NOW?" (read-only, except closing apps you pick)
# Measures how much processor time and disk/network activity every
# program uses over a few seconds (two WMI snapshots of Win32_Process -
# Get-Process can't read protected processes like Defender) and says
# in plain English what the busy ones are: a Defender scan, Windows
# Update, Search indexing, full RAM... Closing an app isn't a setting,
# so it isn't journaled (there is nothing to undo).
# ============================================================
$Script:SlowNowPowerSaver = 'a1841308-3541-4fab-bc81-f71556f20b4a'   # built-in "Power saver" plan

# Never offered in "close apps" (regex, matched against "name path"):
# anti-cheat (closing one mid-game kicks you) and GPU driver helpers
$Script:SlowNowNeverClose = 'EasyAntiCheat|\bBEService|BattlEye|FACEIT|AntiCheatExpert|\bACE-|GameGuard|nProtect|xigncode|mhyprot|' +
                            'nvcontainer|NVDisplay\.Container|NVIDIA Share|NVIDIA Overlay|RadeonSoftware|AMD Software|\bamdow|AMDRSServ|AMDRSSrcExt|atieclxx'

# What a busy program usually means. First match wins.
# P = process name without .exe (regex, must match the whole name)
# S = svchost only: one of the services inside it must match this
$Script:ProcessExplain = @(
    @{ P = 'MsMpEng|MpDefenderCoreService'; T = 'Microsoft Defender is scanning - usually finishes in a few minutes' }
    @{ P = 'TiWorker|TrustedInstaller|MoUsoCoreWorker'; T = 'Windows Update is installing - let it finish, then restart' }
    @{ P = 'svchost'; S = '^(wuauserv|UsoSvc)$'; T = 'Windows Update is installing - let it finish, then restart' }
    @{ P = 'svchost'; S = '^DiagTrack$'; T = "Windows telemetry (see the 'Disable telemetry' tweak)" }
    @{ P = 'SearchIndexer|SearchProtocolHost|SearchFilterHost'; T = "Windows Search is indexing files (see the 'Disable search indexing' tweak)" }
    @{ P = 'CompatTelRunner'; T = "Windows telemetry (see the 'Disable telemetry' tweak)" }
    @{ P = 'Memory Compression'; T = 'RAM is full - close some apps' }
    @{ P = 'dwm'; T = 'Desktop/graphics - high when idle can mean a GPU driver problem' }
    @{ P = 'System'; T = 'Drivers - constantly high means a driver problem (update your chipset, graphics and network drivers)' }
    @{ P = 'WmiPrvSE'; T = 'An app keeps asking Windows for system info (often RGB/monitoring tools)' }
    @{ P = 'OneDrive'; T = 'OneDrive is syncing' }
    @{ P = 'msedge|chrome|firefox|brave|opera'; T = 'Browser tabs' }
    @{ P = 'steamwebhelper'; T = "Steam's built-in browser" }
)

# Pure: the plain-English meaning of a busy program, or '' if we don't know it.
# $Services: service names and/or display names running inside it (for svchost)
function Get-ProcessExplanation {
    param([string]$Name, [string[]]$Services = @())
    $n = ([string]$Name) -replace '\.exe$', ''
    foreach ($e in $Script:ProcessExplain) {
        if ($n -notmatch "^(?:$($e.P))$") { continue }
        if ($e.S) {
            $hit = $false
            foreach ($svc in @($Services)) { if ([string]$svc -match $e.S) { $hit = $true; break } }
            if (-not $hit) { continue }
        }
        return [string]$e.T
    }
    return ''
}

# WMI numbers can be UInt64, strings (old WMI) or missing
function ConvertTo-SlowNowNumber {
    param($Value)
    if ($null -eq $Value) { return [double]0 }
    try { return [double]$Value } catch { return [double]0 }
}

# One look at every running process. Callers should wrap the result in @().
function Get-ProcessSnapshot {
    $props = @('ProcessId', 'Name', 'ExecutablePath', 'KernelModeTime', 'UserModeTime', 'ReadTransferCount', 'WriteTransferCount', 'WorkingSetSize')
    $raw = @()
    try { $raw = @(Get-CimInstance -ClassName Win32_Process -Property $props -ErrorAction Stop) }
    catch { $raw = @(Get-CimSafe 'Win32_Process') }
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($p in $raw) {
        if ($null -eq $p) { continue }
        $list.Add([pscustomobject]@{
            ProcessId          = [int](ConvertTo-SlowNowNumber $p.ProcessId)
            Name               = [string]$p.Name
            ExecutablePath     = [string]$p.ExecutablePath
            KernelModeTime     = ConvertTo-SlowNowNumber $p.KernelModeTime       # 100 ns units
            UserModeTime       = ConvertTo-SlowNowNumber $p.UserModeTime         # 100 ns units
            ReadTransferCount  = ConvertTo-SlowNowNumber $p.ReadTransferCount    # bytes
            WriteTransferCount = ConvertTo-SlowNowNumber $p.WriteTransferCount   # bytes
            WorkingSetSize     = ConvertTo-SlowNowNumber $p.WorkingSetSize       # bytes
        })
    }
    return $list.ToArray()
}

# Pure: turns two snapshots into per-program activity, busiest first is up to the caller.
#  CPU   = % of the whole processor (all cores) used between the snapshots
#  IOMBs = MB per second read + written (files, network and devices)
# Programs with the same name are added together, except svchost (one row per
# process, so the services inside each one can be named). PID 0 (Idle) and
# processes that aren't in both snapshots are left out. Callers should wrap the result in @().
function ConvertTo-ProcessActivity {
    param($Before, $After, [double]$ElapsedMs, [int]$Cores)
    if ($ElapsedMs -le 0) { return @() }
    if ($Cores -lt 1) { $Cores = 1 }
    $seconds = $ElapsedMs / 1000.0
    $old = @{}
    foreach ($p in @($Before)) { if ($null -ne $p) { $old[[int]$p.ProcessId] = $p } }

    $groups = @{}
    $order = New-Object System.Collections.Generic.List[string]
    foreach ($p in @($After)) {
        if ($null -eq $p) { continue }
        $procId = [int]$p.ProcessId
        if ($procId -eq 0) { continue }
        if (-not $old.ContainsKey($procId)) { continue }
        $b = $old[$procId]
        if ([string]$b.Name -ne [string]$p.Name) { continue }   # the PID was reused by another program

        $dCpu = ((ConvertTo-SlowNowNumber $p.KernelModeTime) - (ConvertTo-SlowNowNumber $b.KernelModeTime)) +
                ((ConvertTo-SlowNowNumber $p.UserModeTime) - (ConvertTo-SlowNowNumber $b.UserModeTime))
        $dIo  = ((ConvertTo-SlowNowNumber $p.ReadTransferCount) - (ConvertTo-SlowNowNumber $b.ReadTransferCount)) +
                ((ConvertTo-SlowNowNumber $p.WriteTransferCount) - (ConvertTo-SlowNowNumber $b.WriteTransferCount))
        $cpu = $dCpu / ($ElapsedMs * 10000 * $Cores) * 100
        if ($cpu -lt 0) { $cpu = 0 }
        $io = $dIo / $seconds / 1MB
        if ($io -lt 0) { $io = 0 }

        $name = ([string]$p.Name) -replace '\.exe$', ''
        if (-not $name) { $name = "PID $procId" }
        $key = $name.ToLower()
        if ($key -eq 'svchost') { $key = "svchost|$procId" }
        if (-not $groups.ContainsKey($key)) {
            $groups[$key] = [pscustomobject]@{
                Name = $name; Label = $name; Instances = 0
                Pids = (New-Object System.Collections.Generic.List[int]); Path = ''
                CPU = [double]0; IOMBs = [double]0; MemMB = [double]0
                Services = @(); ServiceNames = @(); Explain = ''
            }
            $order.Add($key)
        }
        $g = $groups[$key]
        $g.Instances = $g.Instances + 1
        $g.Pids.Add($procId)
        if (-not $g.Path -and $p.ExecutablePath) { $g.Path = [string]$p.ExecutablePath }
        $g.CPU   = $g.CPU + $cpu
        $g.IOMBs = $g.IOMBs + $io
        $g.MemMB = $g.MemMB + ((ConvertTo-SlowNowNumber $p.WorkingSetSize) / 1MB)
    }

    $out = [System.Collections.Generic.List[object]]::new()
    foreach ($key in $order) {
        $g = $groups[$key]
        if ($g.CPU -gt 100) { $g.CPU = [double]100 }
        $g.CPU     = [math]::Round([double]$g.CPU, 1)
        $g.IOMBs   = [math]::Round([double]$g.IOMBs, 2)
        $g.MemMB   = [math]::Round([double]$g.MemMB, 0)
        $g.Explain = Get-ProcessExplanation $g.Name
        $out.Add($g)
    }
    return $out.ToArray()
}

# PID -> the services running in it (Name + DisplayName)
function Get-ServiceProcessMap {
    $map = @{}
    foreach ($svc in @(Get-CimSafe 'Win32_Service' 'ProcessId <> 0')) {
        if ($null -eq $svc) { continue }
        $procId = [int](ConvertTo-SlowNowNumber $svc.ProcessId)
        if ($procId -le 0) { continue }
        if (-not $map.ContainsKey($procId)) { $map[$procId] = [System.Collections.Generic.List[object]]::new() }
        $map[$procId].Add([pscustomobject]@{ Name = [string]$svc.Name; DisplayName = [string]$svc.DisplayName })
    }
    return $map
}

# Names the services inside each svchost row: "svchost (Windows Update, ...)"
function Add-ProcessServices {
    param($Activity, $Map)
    if ($null -eq $Map) { return }
    foreach ($g in @($Activity)) {
        if ($null -eq $g -or $g.Name -ne 'svchost') { continue }
        $names = @(); $display = @()
        foreach ($procId in @($g.Pids)) {
            if (-not $Map.ContainsKey($procId)) { continue }
            foreach ($svc in @($Map[$procId])) {
                $names += [string]$svc.Name
                if ($svc.DisplayName) { $display += [string]$svc.DisplayName } else { $display += [string]$svc.Name }
            }
        }
        $g.ServiceNames = $names
        $g.Services = $display
        if ($display.Count -gt 0) {
            $shown = (@($display | Select-Object -First 3)) -join ', '
            if ($display.Count -gt 3) { $shown += ", +$($display.Count - 3) more" }
            $g.Label = "svchost ($shown)"
        }
        $g.Explain = Get-ProcessExplanation 'svchost' ([string[]]($names + $display))
    }
}

# Measures every program for $Seconds seconds. Callers should wrap the result in @().
function Get-ProcessActivity {
    param([int]$Seconds = 3)
    if ($Seconds -lt 1) { $Seconds = 1 }
    $before = @(Get-ProcessSnapshot)
    if ($before.Count -eq 0) { return @() }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    Start-Sleep -Seconds $Seconds
    $after = @(Get-ProcessSnapshot)
    $sw.Stop()
    if ($after.Count -eq 0) { return @() }
    $act = @(ConvertTo-ProcessActivity $before $after $sw.Elapsed.TotalMilliseconds ([Environment]::ProcessorCount))
    try { Add-ProcessServices $act (Get-ServiceProcessMap) } catch { Write-Log "SlowNow: couldn't read services: $($_.Exception.Message)" }
    return $act
}

# Things besides busy programs that slow a PC down: full RAM, Power saver,
# battery, an almost full Windows drive. Returns @{ RamPct; Reasons }
function Get-SlowNowState {
    $reasons = New-Object System.Collections.Generic.List[string]
    $ramPct = $null
    $os = Get-CimSafe 'Win32_OperatingSystem' | Select-Object -First 1
    if ($os -and (ConvertTo-SlowNowNumber $os.TotalVisibleMemorySize) -gt 0) {
        $total = ConvertTo-SlowNowNumber $os.TotalVisibleMemorySize
        $free  = ConvertTo-SlowNowNumber $os.FreePhysicalMemory
        $ramPct = [int][math]::Round(100 * ($total - $free) / $total, 0)
        if ($ramPct -gt 90) { $reasons.Add("RAM is nearly full ($ramPct% used) - this is the main reason. Close apps you aren't using ([C] below).") }
    }
    $scheme = $null
    try { $scheme = Get-ActivePowerScheme } catch {}
    if ($scheme -and [string]$scheme.Guid -eq $Script:SlowNowPowerSaver) {
        $reasons.Add("The 'Power saver' power plan is on - it slows the processor down on purpose. Pick Balanced or High performance.")
    }
    $onBattery = @(Get-CimSafe 'Win32_Battery' | Where-Object { $_ -and [int](ConvertTo-SlowNowNumber $_.BatteryStatus) -eq 1 })
    if ($onBattery.Count -gt 0) {
        $reasons.Add('Running on battery - Windows slows the processor down to save power. Plug in for full speed.')
    }
    if ($Script:Sys -and $null -ne $Script:Sys.DiskFreePct -and [double]$Script:Sys.DiskFreePct -lt 5) {
        $reasons.Add("Your Windows drive is almost full ($($Script:Sys.DiskFreePct)% free) - Windows gets slow. See 'Where did my disk space go?' in the PC check-up.")
    }
    return @{ RamPct = $ramPct; Reasons = $reasons.ToArray() }
}

function Write-SlowNowRow {
    param([string]$Value, $G)
    $name = [string]$G.Label
    if ($G.Instances -gt 1) { $name += " (x$($G.Instances))" }
    Write-Host ("   {0,10}  {1,8}  " -f $Value, ("{0:N0} MB" -f $G.MemMB)) -ForegroundColor Cyan -NoNewline
    Write-Host (Get-Short $name 70)
}

# May this row be offered in "close apps"? Not Windows itself, not protected
# processes, not antivirus / anti-cheat / drivers ("Keep" in the startup list), not us.
function Test-SlowNowClosable {
    param($G)
    if ($null -eq $G -or -not $G.Path) { return $false }
    $win = $env:windir
    if (-not $win) { $win = 'C:\Windows' }
    if ([string]$G.Path -like "$win\*") { return $false }
    if ($Script:ProtectedProcs -contains [string]$G.Name) { return $false }
    if (@($G.Pids) -contains $PID) { return $false }
    $text = "$($G.Name) $($G.Path)"
    if ($text -match $Script:SlowNowNeverClose) { return $false }
    foreach ($k in $Script:KnownApps) {
        if ($k.R -eq 'Keep' -and $text -match $k.P) { return $false }
    }
    return $true
}

# Lets the user close one busy app at a time (by number)
function Invoke-SlowNowClose {
    param($Activity)
    $cands = @(@($Activity) | Where-Object { Test-SlowNowClosable $_ } |
        Sort-Object -Property @{ Expression = 'CPU'; Descending = $true }, @{ Expression = 'MemMB'; Descending = $true } |
        Select-Object -First 10)
    if ($cands.Count -eq 0) { Info "No apps to offer - only Windows, security and driver programs are busy."; return }
    Write-Host ""
    Write-Host ("   {0,3}  {1,7}  {2,8}  {3}" -f '#', 'CPU', 'MEMORY', 'APP') -ForegroundColor DarkGray
    for ($i = 0; $i -lt $cands.Count; $i++) {
        $g = $cands[$i]
        $name = [string]$g.Label
        if ($g.Instances -gt 1) { $name += " (x$($g.Instances))" }
        Write-Host ("   {0,3}  {1,7}  {2,8}  " -f ($i + 1), ("{0:N1}%" -f $g.CPU), ("{0:N0} MB" -f $g.MemMB)) -ForegroundColor Cyan -NoNewline
        Write-Host (Get-Short $name 60)
    }
    Info "Windows, antivirus, anti-cheat and driver programs aren't listed."
    $valid = @('0')
    for ($i = 1; $i -le $cands.Count; $i++) { $valid += [string]$i }
    $c = Read-Choice 'Number of the app to close, or [0] cancel:' $valid
    if ($c -eq '0') { return }
    $g = $cands[[int]$c - 1]
    $name = [string]$g.Name
    if (-not (Ask "Close ${name}?" 'CAUTION' 'Unsaved work in it will be lost.')) { Skip "Closing $name"; return }
    if ($Script:Preview) { Add-PreviewLine 'would close' "$name ($($g.Instances) process(es))"; return }
    $closed = 0
    $want = ($name -replace '\.exe$', '').ToLower()
    foreach ($procId in @($g.Pids)) {
        # The PIDs were saved when measuring; Windows may have given one to another program since
        $now = $null
        try { $now = [string](Get-Process -Id $procId -ErrorAction SilentlyContinue).ProcessName } catch {}
        if (-not $now -or ($now -replace '\.exe$', '').ToLower() -ne $want) {
            Info "Skipped PID $procId - it is no longer $name (it closed already or is another program now)"
            continue
        }
        try { Stop-Process -Id $procId -Force -ErrorAction Stop; $closed++ }
        catch { Write-Log "SlowNow: couldn't close $name (PID ${procId}): $($_.Exception.Message)" }
    }
    if ($closed -gt 0) { Done "Closed $name" }
    else { Warn "Couldn't close $name - it may have closed already, or Windows refused." }
}

# PC check-up: "Why is my PC slow right now?"
function Show-SlowNow {
    param([int]$Seconds = 3)
    while ($true) {
        Section "Why is my PC slow right now?"
        Write-Host "  Measuring for $Seconds seconds..." -ForegroundColor Gray
        $act = @()
        try { $act = @(Get-ProcessActivity -Seconds $Seconds) }
        catch { Write-Log "SlowNow: measuring failed: $($_.Exception.Message)" }
        if ($act.Count -eq 0) {
            Warn "Couldn't measure the running programs (Windows' process list (WMI) didn't answer)."
            return
        }
        $total = [double]0
        foreach ($g in $act) { $total += [double]$g.CPU }
        if ($total -gt 100) { $total = [double]100 }
        $state = Get-SlowNowState

        Write-Host ""
        Write-Host ("   Processor busy: {0:N0}%" -f $total) -ForegroundColor White -NoNewline
        if ($null -ne $state.RamPct) { Write-Host ("      RAM in use: {0}%" -f $state.RamPct) -ForegroundColor White }
        else { Write-Host "" }

        $topCpu = @($act | Where-Object { $_.CPU -ge 0.1 } | Sort-Object -Property CPU -Descending | Select-Object -First 8)
        Write-Host ""
        Pink "   Using the processor (CPU) the most:"
        if ($topCpu.Count -eq 0) { Info "Nothing - your processor is idle." }
        else {
            Write-Host ("   {0,10}  {1,8}  {2}" -f 'CPU', 'MEMORY', 'PROGRAM') -ForegroundColor DarkGray
            foreach ($g in $topCpu) { Write-SlowNowRow ("{0:N1}%" -f $g.CPU) $g }
        }

        $topIo = @($act | Where-Object { $_.IOMBs -ge 0.1 } | Sort-Object -Property IOMBs -Descending | Select-Object -First 5)
        Write-Host ""
        Pink "   Most disk/network activity:"
        if ($topIo.Count -eq 0) { Info "Hardly any disk/network activity right now." }
        else {
            Write-Host ("   {0,10}  {1,8}  {2}" -f 'MB/s', 'MEMORY', 'PROGRAM') -ForegroundColor DarkGray
            foreach ($g in $topIo) { Write-SlowNowRow ("{0:N1} MB/s" -f $g.IOMBs) $g }
            Info "MB/s counts everything a program reads and writes: files, network and devices."
        }

        # What this means: system-wide reasons, then the busy programs we recognise
        $lines = New-Object System.Collections.Generic.List[string]
        foreach ($r in @($state.Reasons)) { if ($r) { $lines.Add([string]$r) } }
        if ($total -ge 85) { $lines.Add(("Your processor is almost fully busy ({0:N0}%) - the programs at the top of the list are why." -f $total)) }
        try { foreach ($x in @(Get-SlowNowExtraLines -Activity $act -CpuPct $total)) { if ($x) { $lines.Add([string]$x) } } } catch { Write-Log "SlowNow: extra checks failed: $($_.Exception.Message)" }
        $seen = @{}
        foreach ($g in @($topCpu + $topIo)) {
            if (-not $g.Explain) { continue }
            if ($g.CPU -lt 5 -and $g.IOMBs -lt 1) { continue }
            if ($seen.ContainsKey($g.Explain)) { continue }
            $seen[$g.Explain] = $true
            $lines.Add("$($g.Label): $($g.Explain)")
        }
        Write-Host ""
        Pink "   What this means:"
        if ($lines.Count -eq 0) {
            Done "Nothing is overloading your PC right now. If it feels slow at certain moments, run this again while it's happening."
        } else {
            foreach ($l in $lines) { Write-Host "   - $l" -ForegroundColor Yellow }
        }

        $c = Read-Choice '[C] close apps, [R] measure again, [0] back:' @('C', 'R', '0')
        if ($c -eq '0') { return }
        if ($c -eq 'C') { Invoke-SlowNowClose $act }
    }
}

# Self-test (read-only). Returns the number of failures.
function Test-SlowNow {
    $fails = 0
    $check = {
        param([string]$Name, [scriptblock]$Block)
        $ok = $false
        try { $ok = [bool](& $Block) } catch { $Name = "$Name ($($_.Exception.Message))" }
        Write-TestResult $ok "Slow PC check: $Name"
        if ($ok) { return 0 } else { return 1 }
    }
    $mk = {
        param([int]$Id, [string]$Name, [double]$K, [double]$U, [double]$R, [double]$W)
        [pscustomobject]@{ ProcessId = $Id; Name = $Name; ExecutablePath = "D:\Apps\$Name"; KernelModeTime = $K; UserModeTime = $U
                           ReadTransferCount = $R; WriteTransferCount = $W; WorkingSetSize = [double]100MB }
    }
    $before = @(
        (& $mk 0  'System Idle Process' 0 0 0 0)
        (& $mk 10 'app.exe' 0 0 0 0)
        (& $mk 11 'app.exe' 1000 1000 0 0)
        (& $mk 12 'down.exe' 5000000 0 0 0)
        (& $mk 13 'gone.exe' 0 0 0 0)
        (& $mk 14 'old.exe' 0 0 0 0)
        (& $mk 20 'svchost.exe' 0 0 0 0)
        (& $mk 21 'svchost.exe' 0 0 0 0)
    )
    $after = @(
        (& $mk 0  'System Idle Process' 20000000 0 0 0)
        (& $mk 10 'app.exe' 5000000 5000000 1048576 1048576)
        (& $mk 11 'app.exe' 1000 1000 0 0)
        (& $mk 12 'down.exe' 0 0 0 0)
        (& $mk 14 'new.exe' 9000000 0 0 0)
        (& $mk 15 'fresh.exe' 9000000 0 0 0)
        (& $mk 20 'svchost.exe' 2000000 0 0 0)
        (& $mk 21 'svchost.exe' 0 0 0 0)
    )
    $r = @(ConvertTo-ProcessActivity $before $after 1000 2)

    $fails += & $check '2 cores, 1000 ms, 10,000,000 units = 50% CPU' {
        $app = @($r | Where-Object { $_.Name -eq 'app' })
        ($app.Count -eq 1) -and ([math]::Abs($app[0].CPU - 50) -lt 0.01) -and ($app[0].Instances -eq 2)
    }
    $fails += & $check '2 MB in 1 second = 2 MB/s' {
        $app = @($r | Where-Object { $_.Name -eq 'app' })
        ($app.Count -eq 1) -and ([math]::Abs($app[0].IOMBs - 2) -lt 0.01)
    }
    $fails += & $check 'Idle, exited, new and reused-PID processes are left out' {
        $names = @($r | ForEach-Object { $_.Name })
        $bad = @($names | Where-Object { @('System Idle Process', 'gone', 'old', 'new', 'fresh') -contains $_ })
        ($bad.Count -eq 0) -and ($names -contains 'down')
    }
    $fails += & $check 'a counter that went down counts as 0, not negative' {
        $d = @($r | Where-Object { $_.Name -eq 'down' })
        ($d.Count -eq 1) -and ($d[0].CPU -eq 0) -and ($d[0].IOMBs -eq 0)
    }
    $fails += & $check 'each svchost gets its own row, named after its services' {
        $svc = @($r | Where-Object { $_.Name -eq 'svchost' })
        if ($svc.Count -ne 2) { throw "$($svc.Count) svchost rows" }
        $map = @{ 20 = @([pscustomobject]@{ Name = 'wuauserv'; DisplayName = 'Windows Update' }) }
        Add-ProcessServices $r $map
        $wu = @($svc | Where-Object { @($_.Pids) -contains 20 })
        ($wu.Count -eq 1) -and ($wu[0].Label -eq 'svchost (Windows Update)') -and ($wu[0].Explain -match 'Windows Update') -and ([math]::Abs($wu[0].CPU - 10) -lt 0.01)
    }
    $fails += & $check "TiWorker is explained as Windows Update"      { (Get-ProcessExplanation 'TiWorker') -match 'Windows Update' }
    $fails += & $check "MsMpEng.exe is explained as Defender"         { (Get-ProcessExplanation 'MsMpEng.exe') -match 'Defender' }
    $fails += & $check "svchost with wuauserv is Windows Update"      { (Get-ProcessExplanation 'svchost' @('wuauserv')) -match 'Windows Update' }
    $fails += & $check "svchost with other services isn't explained"  { (Get-ProcessExplanation 'svchost' @('Dnscache')) -eq '' }
    $fails += & $check "an unknown program isn't explained"           { (Get-ProcessExplanation 'notepad') -eq '' }
    $fails += & $check "'System' doesn't match 'SystemSettings'"      { (Get-ProcessExplanation 'SystemSettings') -eq '' }
    $fails += & $check 'close list skips Windows, protected and anti-cheat programs' {
        $mkg = { param([string]$N, [string]$P) [pscustomobject]@{ Name = $N; Path = $P; Pids = @(999999) } }
        $win = $env:windir
        if (-not $win) { $win = 'C:\Windows' }
        (-not (Test-SlowNowClosable (& $mkg 'notepad' "$win\System32\notepad.exe"))) -and
        (-not (Test-SlowNowClosable (& $mkg 'MsMpEng' 'C:\ProgramData\Microsoft\Windows Defender\Platform\MsMpEng.exe'))) -and
        (-not (Test-SlowNowClosable (& $mkg 'vgc' 'C:\Program Files\Riot Vanguard\vgc.exe'))) -and
        (-not (Test-SlowNowClosable (& $mkg 'nopath' ''))) -and
        (Test-SlowNowClosable (& $mkg 'Spotify' 'D:\Apps\Spotify\Spotify.exe'))
    }
    $fails += & $check 'close list skips anti-cheat and GPU driver helpers' {
        $mkg = { param([string]$N, [string]$P) [pscustomobject]@{ Name = $N; Path = $P; Pids = @(999999) } }
        (-not (Test-SlowNowClosable (& $mkg 'EasyAntiCheat' 'C:\Program Files (x86)\EasyAntiCheat\EasyAntiCheat.exe'))) -and
        (-not (Test-SlowNowClosable (& $mkg 'BEService' 'C:\Program Files (x86)\Common Files\BattlEye\BEService.exe'))) -and
        (-not (Test-SlowNowClosable (& $mkg 'faceit' 'C:\Program Files\FACEIT AC\faceit.exe'))) -and
        (-not (Test-SlowNowClosable (& $mkg 'nvcontainer' 'C:\Program Files\NVIDIA Corporation\NvContainer\nvcontainer.exe'))) -and
        (Test-SlowNowClosable (& $mkg 'Discord' 'C:\Program Files\Discord\Discord.exe'))
    }
    $fails += & $check 'Get-ProcessActivity -Seconds 1 measures this PC' {
        $live = @(Get-ProcessActivity -Seconds 1)
        if ($live.Count -eq 0) { throw 'no processes measured' }
        foreach ($g in $live) {
            if ($g.CPU -isnot [double] -or $g.CPU -lt 0) { throw "bad CPU for $($g.Name): $($g.CPU)" }
            if ($g.IOMBs -isnot [double] -or $g.IOMBs -lt 0) { throw "bad MB/s for $($g.Name): $($g.IOMBs)" }
        }
        $top = @($live | Sort-Object -Property CPU -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Label) $($_.CPU)%" })
        Write-Host ("         {0} program(s) measured, busiest: {1}" -f $live.Count, ($top -join ', '))
        $true
    }
    $fails += & $check 'Get-SlowNowState runs' {
        $st = Get-SlowNowState
        if ($null -eq $st) { throw 'returned nothing' }
        if ($null -ne $st.RamPct -and ($st.RamPct -lt 0 -or $st.RamPct -gt 100)) { throw "RAM $($st.RamPct)%" }
        foreach ($x in @($st.Reasons)) { if (-not ($x -is [string])) { throw 'a reason is not text' } }
        $true
    }
    $fails += & $check 'Show-SlowNow returns in non-interactive mode' {
        $wasNI = $Script:NonInteractive
        $Script:NonInteractive = $true
        try { Show-SlowNow -Seconds 1 | Out-Null } finally { $Script:NonInteractive = $wasNI }
        $true
    }
    return [int]$fails
}

# ============================================================
# "WHY AM I LAGGING?" NETWORK CHECK (read-only)
# Looks for real causes of lag instead of placebo TCP tweaks:
# Wi-Fi vs cable, weak signal, 2.4 GHz, a cable that only links at
# 100 Mbps, a VPN, Windows Update downloading in the background,
# and packet loss at the router vs on the internet.
# Nothing on the PC is changed. Pings only run if you say yes.
# ============================================================
$Script:NetVpnPattern = 'WireGuard|Wintun|TAP-Windows|OpenVPN|NordLynx|AnyConnect|PANGP|Fortinet|ZeroTier|Tailscale|Hamachi|Mullvad|ProtonVPN|Surfshark|ExpressVPN'
$Script:NetInternetHost = '1.1.1.1'

# $true when an adapter name/description looks like a VPN adapter
function Test-NetworkVpnName {
    param([string]$Text)
    if (-not $Text) { return $false }
    return [bool]($Text -match $Script:NetVpnPattern)
}

# "100 Mbps" / "1 Gbps" from bits per second
function Format-LinkSpeed {
    param([double]$BitsPerSecond)
    if ($BitsPerSecond -ge [double]1000000000) { return ("{0:0.#} Gbps" -f ($BitsPerSecond / [double]1000000000)) }
    return ("{0:0} Mbps" -f ($BitsPerSecond / [double]1000000))
}

# Adapter details (Name, Description, Medium, LinkSpeed) for an interface index, or $null
function Get-NetworkAdapterInfo {
    param([int]$InterfaceIndex)
    $ad = $null
    if (Get-Command Get-NetAdapter -ErrorAction SilentlyContinue) {
        try { $ad = Get-NetAdapter -InterfaceIndex $InterfaceIndex -ErrorAction Stop | Select-Object -First 1 } catch { $ad = $null }
        if (-not $ad) {
            try { $ad = Get-NetAdapter -InterfaceIndex $InterfaceIndex -IncludeHidden -ErrorAction Stop | Select-Object -First 1 } catch { $ad = $null }
        }
    }
    if ($ad) {
        $medium = $null
        try { if ($null -ne $ad.NdisPhysicalMedium) { $medium = [int]$ad.NdisPhysicalMedium } } catch {}
        $speed = $null
        try { if ($ad.ReceiveLinkSpeed) { $speed = [double]$ad.ReceiveLinkSpeed } } catch {}
        return [pscustomobject]@{ Name = [string]$ad.Name; Description = [string]$ad.InterfaceDescription; Medium = $medium; LinkSpeed = $speed }
    }
    # Fallback without the NetAdapter module
    $wa = $null
    try { $wa = @(Get-CimSafe -Class Win32_NetworkAdapter -Filter "InterfaceIndex=$InterfaceIndex") | Where-Object { $_ } | Select-Object -First 1 } catch { $wa = $null }
    if ($wa) {
        $speed = $null
        try { if ($wa.Speed) { $speed = [double]$wa.Speed } } catch {}
        $name = [string]$wa.NetConnectionID
        if (-not $name) { $name = [string]$wa.Name }
        return [pscustomobject]@{ Name = $name; Description = [string]$wa.Name; Medium = $null; LinkSpeed = $speed }
    }
    return $null
}

# The connection Windows uses for the internet: the default route with the
# lowest route + interface metric. Never throws.
function Get-NetworkConnection {
    $conn = [pscustomobject]@{
        Found = $false; InterfaceIndex = $null; Gateway = ''; Name = ''; Description = ''
        Medium = $null; LinkSpeed = $null; IsWifi = $false; IsEthernet = $false; IsMobile = $false; IsVirtual = $false
    }
    $cands = [System.Collections.Generic.List[object]]::new()
    if (Get-Command Get-NetRoute -ErrorAction SilentlyContinue) {
        try {
            $ifInfo = @{}
            if (Get-Command Get-NetIPInterface -ErrorAction SilentlyContinue) {
                try {
                    foreach ($ipIf in @(Get-NetIPInterface -AddressFamily IPv4 -ErrorAction Stop)) {
                        if ($ipIf) { $ifInfo[[int]$ipIf.InterfaceIndex] = $ipIf }
                    }
                } catch {}
            }
            foreach ($r in @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop)) {
                if (-not $r) { continue }
                $idx = [int]$r.InterfaceIndex
                $ifMetric = 0
                if ($ifInfo.ContainsKey($idx)) {
                    if ([string]$ifInfo[$idx].ConnectionState -eq 'Disconnected') { continue }
                    try { $ifMetric = [int]$ifInfo[$idx].InterfaceMetric } catch { $ifMetric = 0 }
                }
                $rm = 0
                try { $rm = [int]$r.RouteMetric } catch { $rm = 0 }
                $cands.Add([pscustomobject]@{ Index = $idx; NextHop = [string]$r.NextHop; Metric = ($rm + $ifMetric) })
            }
        } catch { Write-Log "NETCHECK Get-NetRoute: $($_.Exception.Message)" }
    }
    if ($cands.Count -eq 0) {
        # Fallback when the NetTCPIP module is missing (or found nothing)
        try {
            foreach ($r in @(Get-CimSafe -Class Win32_IP4RouteTable -Filter "Destination='0.0.0.0' AND Mask='0.0.0.0'")) {
                if (-not $r) { continue }
                $m = 0
                try { $m = [int]$r.Metric1 } catch { $m = 0 }
                $cands.Add([pscustomobject]@{ Index = [int]$r.InterfaceIndex; NextHop = [string]$r.NextHop; Metric = $m })
            }
        } catch { Write-Log "NETCHECK Win32_IP4RouteTable: $($_.Exception.Message)" }
    }
    if ($cands.Count -eq 0) { return $conn }

    $best = @($cands | Sort-Object -Property Metric)[0]
    $conn.Found = $true
    $conn.InterfaceIndex = $best.Index
    $conn.Gateway = $best.NextHop
    $ad = $null
    try { $ad = Get-NetworkAdapterInfo -InterfaceIndex $best.Index } catch { $ad = $null }
    if ($ad) {
        $conn.Name = $ad.Name
        $conn.Description = $ad.Description
        $conn.Medium = $ad.Medium
        $conn.LinkSpeed = $ad.LinkSpeed
    }
    $label = "$($conn.Description) $($conn.Name)"
    # NdisPhysicalMedium: 1 = wireless LAN, 8 = mobile broadband, 9 = Wi-Fi (native 802.11), 14 = Ethernet (802.3)
    if ($null -ne $conn.Medium) {
        $conn.IsWifi     = ($conn.Medium -eq 9 -or $conn.Medium -eq 1)
        $conn.IsEthernet = ($conn.Medium -eq 14)
        $conn.IsMobile   = ($conn.Medium -eq 8)
    } else {
        $conn.IsWifi     = [bool]($label -match 'Wi-?Fi|Wireless|WLAN|802\.11')
        $conn.IsEthernet = (-not $conn.IsWifi) -and [bool]($label -match 'Ethernet|GbE|Gigabit')
    }
    $conn.IsVirtual = [bool]($label -match 'Hyper-V|Virtual|VMware|VirtualBox|vEthernet|Loopback')
    return $conn
}

# Names of VPN adapters that carry internet traffic: the default-route adapter,
# plus adapters of the 0.0.0.0/1 + 128.0.0.0/1 routes some VPNs use instead.
function Get-NetworkVpnAdapters {
    param($Conn)
    $names = New-Object System.Collections.Generic.List[string]
    if ($Conn -and $Conn.Found) {
        $label = "$($Conn.Description) $($Conn.Name)"
        if (Test-NetworkVpnName $label) {
            $n = $Conn.Description
            if (-not $n) { $n = $Conn.Name }
            $names.Add([string]$n)
        }
    }
    if (Get-Command Get-NetRoute -ErrorAction SilentlyContinue) {
        foreach ($prefix in @('0.0.0.0/1', '128.0.0.0/1')) {
            $routes = @()
            try { $routes = @(Get-NetRoute -DestinationPrefix $prefix -ErrorAction Stop) } catch { $routes = @() }
            foreach ($r in $routes) {
                if (-not $r) { continue }
                $ad = $null
                try { $ad = Get-NetworkAdapterInfo -InterfaceIndex ([int]$r.InterfaceIndex) } catch { $ad = $null }
                if (-not $ad) { continue }
                if (Test-NetworkVpnName "$($ad.Description) $($ad.Name)") {
                    $n = $ad.Description
                    if (-not $n) { $n = $ad.Name }
                    if (-not $names.Contains([string]$n)) { $names.Add([string]$n) }
                }
            }
        }
    }
    return $names.ToArray()
}

# Reads "netsh wlan show interfaces" output. The labels are translated, so
# values are found by their shape: "74%" / "74 %" (signal), "802.11ax"
# (radio type), "5 GHz" (band, Windows 11 only). Channel is a fallback for
# the band on Windows 10 and only understood for a few languages.
function Get-WlanInfoFromText {
    param([string[]]$Lines)
    $info = [pscustomobject]@{ Signal = $null; Radio = $null; BandGHz = $null; Channel = $null }
    if ($null -eq $Lines) { return $info }
    # The SSID label is not translated; a network named "75%" must not be read as the signal
    $ssid = $null
    foreach ($raw in $Lines) {
        if ([string]$raw -match '^\s*SSID\s*:\s*(.*?)\s*$') { $ssid = [string]$Matches[1]; break }
    }
    foreach ($raw in $Lines) {
        $line = [string]$raw
        $isNameLine = ($line -match '^\s*SSID\s*:')
        if (-not $isNameLine -and $null -ne $ssid -and $ssid -ne '' -and $line -match ':\s*(.*?)\s*$') {
            $isNameLine = ([string]$Matches[1] -eq $ssid)
        }
        if ($null -eq $info.Signal -and -not $isNameLine) {
            if ($line -match ':\s*(\d{1,3})\s*%\s*$') {
                $n = [int]$Matches[1]
                if ($n -le 100) { $info.Signal = $n }
            } elseif ($line -match ':\s*%\s*(\d{1,3})\s*$') {
                $n = [int]$Matches[1]
                if ($n -le 100) { $info.Signal = $n }
            }
        }
        if (-not $info.Radio -and -not $isNameLine -and $line -match ':\s*(802\.11[a-z0-9]+)\s*$') {
            $info.Radio = ([string]$Matches[1]).ToLower()
        }
        if ($null -eq $info.BandGHz -and -not $isNameLine -and $line -match ':\s*(\d+([.,]\d+)?)\s*GHz\s*$') {
            $num = ([string]$Matches[1]) -replace ',', '.'
            $val = 0.0
            if ([double]::TryParse($num, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$val)) {
                $info.BandGHz = $val
            }
        }
        if ($null -eq $info.Channel -and $line -match '^\s*(Channel|Kanal|Canal|Canale|Kanaal|Kana\u0142)\s*:\s*(\d{1,3})\s*$') {
            $info.Channel = [int]$Matches[2]
        }
    }
    return $info
}

# Advice texts for the Wi-Fi details (empty when everything is fine)
function Get-WlanAdvice {
    param($Info, [int]$Build = 0)
    $out = New-Object System.Collections.Generic.List[string]
    if (-not $Info -or $null -eq $Info.Signal) { return $out.ToArray() }
    if ($Build -le 0) {
        if ($Script:Sys -and $Script:Sys.Build) { $Build = [int]$Script:Sys.Build } elseif ($OSBuild) { $Build = [int]$OSBuild }
    }
    if ($Info.Signal -lt 60) {
        $out.Add("Weak Wi-Fi signal ($($Info.Signal)%) - move closer to the router or use a cable")
    }
    $is24 = $false
    if ($null -ne $Info.BandGHz) {
        $is24 = ($Info.BandGHz -lt 3)
    } elseif ($null -ne $Info.Channel -and $Info.Channel -ge 1 -and $Info.Channel -le 14) {
        # Channels 1-14 are 2.4 GHz. Only Windows 11 can use 6 GHz (Wi-Fi 6E/7 reuses
        # low channel numbers there); Windows 10 has no 6 GHz and prints no Band line.
        $is24 = $true
        if ($Build -ge 22000 -and [string]$Info.Radio -match '802\.11(ax|be)') { $is24 = $false }
    }
    if ($is24) {
        if ([string]$Info.Radio -match '802\.11(ac|ax|be)') {
            $out.Add("You're on 2.4 GHz Wi-Fi (slower and busier) - connect to your router's 5 GHz network")
        } else {
            $out.Add("You're on 2.4 GHz Wi-Fi (slower and busier) - if your router has a 5 GHz network (often the same name with '5G'), connect to it")
        }
    }
    return $out.ToArray()
}

# Average, jitter (mean difference between consecutive replies) and loss %
function Get-PingStats {
    param([int[]]$Rtts, [int]$Sent)
    $vals = @()
    if ($null -ne $Rtts) { $vals = @($Rtts) }
    $recv = $vals.Count
    if ($Sent -lt $recv) { $Sent = $recv }
    $avg = $null; $jit = $null; $max = $null
    if ($recv -gt 0) {
        $sum = 0.0
        $max = $vals[0]
        foreach ($v in $vals) {
            $sum += $v
            if ($v -gt $max) { $max = $v }
        }
        $avg = [math]::Round($sum / $recv, 1)
        $jit = 0.0
        if ($recv -gt 1) {
            $d = 0.0
            for ($i = 1; $i -lt $recv; $i++) { $d += [math]::Abs([double]$vals[$i] - [double]$vals[$i - 1]) }
            $jit = [math]::Round($d / ($recv - 1), 1)
        }
    }
    $loss = 0.0
    if ($Sent -gt 0) { $loss = [math]::Round(100.0 * ($Sent - $recv) / $Sent, 1) }
    return [pscustomobject]@{ Sent = $Sent; Received = $recv; AvgMs = $avg; JitterMs = $jit; MaxMs = $max; LossPct = $loss }
}

# Pings one address $Count times (one every $IntervalMs) and returns Get-PingStats.
# Shows a progress bar when -Label is given.
function Measure-PingTarget {
    param([string]$Address, [int]$Count = 20, [int]$IntervalMs = 250, [int]$TimeoutMs = 1000, [string]$Label = '')
    $rtts = New-Object System.Collections.Generic.List[int]
    $sent = 0
    $pinger = $null
    try {
        $pinger = New-Object System.Net.NetworkInformation.Ping
        for ($i = 1; $i -le $Count; $i++) {
            $sw = [System.Diagnostics.Stopwatch]::StartNew()
            $sent++
            try {
                $reply = $pinger.Send($Address, $TimeoutMs)
                if ($reply -and $reply.Status -eq [System.Net.NetworkInformation.IPStatus]::Success) { $rtts.Add([int]$reply.RoundtripTime) }
            } catch { Write-Log "NETCHECK ping $Address failed: $($_.Exception.Message)" }
            if ($Label) {
                try { Write-Progress -Activity 'Measuring your connection' -Status "$Label - ping $i of $Count" -PercentComplete ([int](100 * $i / $Count)) } catch {}
            }
            $sw.Stop()
            $wait = $IntervalMs - [int]$sw.ElapsedMilliseconds
            if ($i -lt $Count -and $wait -gt 0) { Start-Sleep -Milliseconds $wait }
        }
    } catch {
        Write-Log "NETCHECK ping setup failed: $($_.Exception.Message)"
    } finally {
        if ($Label) { try { Write-Progress -Activity 'Measuring your connection' -Completed } catch {} }
        if ($pinger) { try { $pinger.Dispose() } catch {} }
    }
    return (Get-PingStats -Rtts $rtts.ToArray() -Sent $sent)
}

function Format-PingStats {
    param($Stats)
    if (-not $Stats -or $Stats.Sent -le 0) { return 'not measured' }
    if ($Stats.Received -eq 0) { return "no replies ($($Stats.Sent) sent)" }
    return ("{0:0.#} ms average, {1:0.#} ms jitter, {2:0.#}% lost ({3} of {4} replies)" -f $Stats.AvgMs, $Stats.JitterMs, $Stats.LossPct, $Stats.Received, $Stats.Sent)
}

# Turns router + internet ping results into advice items (Level OK/INFO/WARN, Text).
# $Gateway can be $null (no router address to ping).
function Get-PingAdvice {
    param($Gateway, $Internet, [bool]$IsWifi)
    $out = [System.Collections.Generic.List[object]]::new()
    $gwKnown = [bool]($Gateway -and $Gateway.Sent -gt 0)
    $gwNoReply = $gwKnown -and $Gateway.Received -eq 0
    $gwBad = $gwKnown -and $Gateway.Received -gt 0 -and ($Gateway.AvgMs -gt 15 -or $Gateway.JitterMs -gt 10 -or $Gateway.LossPct -ge 2)
    $gwFine = $gwKnown -and $Gateway.Received -gt 0 -and -not $gwBad
    $netKnown = [bool]($Internet -and $Internet.Sent -gt 0)
    $netNoReply = $netKnown -and $Internet.Received -eq 0
    $netBad = $netKnown -and $Internet.Received -gt 0 -and ($Internet.LossPct -ge 2 -or $Internet.JitterMs -gt 25)
    $netFine = $netKnown -and $Internet.Received -gt 0 -and -not $netBad

    if ($gwBad) {
        $where = 'cable, network card or router'
        if ($IsWifi) { $where = 'Wi-Fi' }
        $out.Add([pscustomobject]@{ Level = 'WARN'; Text = "The problem is between this PC and your router ($where): router ping $(Format-PingStats $Gateway)" })
    } elseif ($gwNoReply -and $netNoReply) {
        $out.Add([pscustomobject]@{ Level = 'WARN'; Text = 'Nothing answered the pings - you may be offline, or a firewall blocks pings' })
    } elseif ($netNoReply) {
        $out.Add([pscustomobject]@{ Level = 'WARN'; Text = "$($Script:NetInternetHost) didn't answer at all - your internet may be down, or this network blocks it" })
    } elseif ($netBad) {
        if ($gwFine) {
            $out.Add([pscustomobject]@{ Level = 'WARN'; Text = "Lag spikes come from your internet connection or other devices on your network (someone streaming or downloading): internet ping $(Format-PingStats $Internet)" })
        } else {
            $out.Add([pscustomobject]@{ Level = 'WARN'; Text = "Lag spikes on the way to the internet: $(Format-PingStats $Internet) (the router couldn't be tested, so it may be your Wi-Fi/cable or your internet)" })
        }
    }
    if ($gwNoReply -and $netFine) {
        $out.Add([pscustomobject]@{ Level = 'INFO'; Text = "Your router doesn't answer pings (normal - many routers ignore them)" })
    }
    if ($netFine -and -not $gwBad) {
        if ($Internet.AvgMs -gt 100) {
            $out.Add([pscustomobject]@{ Level = 'INFO'; Text = "Stable, but the internet ping is high ($($Internet.AvgMs) ms) - normal for mobile, satellite or rural internet" })
        } else {
            $out.Add([pscustomobject]@{ Level = 'OK'; Text = "Your connection looks stable (internet $($Internet.AvgMs) ms, $($Internet.LossPct)% lost)" })
        }
    }
    return $out.ToArray()
}

# Big downloads running in the background (Windows Update / Store via Delivery
# Optimization, and BITS jobs). Never throws.
function Get-BackgroundDownloads {
    $res = [pscustomobject]@{ DoCount = 0; DoBytes = [double]0; BitsCount = 0; BitsBytes = [double]0; BitsNames = @() }
    if (Get-Command Get-DeliveryOptimizationStatus -ErrorAction SilentlyContinue) {
        try {
            foreach ($d in @(Get-DeliveryOptimizationStatus -ErrorAction Stop -WarningAction SilentlyContinue)) {
                if (-not $d) { continue }
                if ([string]$d.Status -eq 'Downloading') {
                    $res.DoCount = $res.DoCount + 1
                    try { if ($d.FileSize) { $res.DoBytes += [double]$d.FileSize } } catch {}
                }
            }
        } catch { Write-Log "NETCHECK Get-DeliveryOptimizationStatus: $($_.Exception.Message)" }
    }
    if (Get-Command Get-BitsTransfer -ErrorAction SilentlyContinue) {
        try {
            $names = New-Object System.Collections.Generic.List[string]
            foreach ($j in @(Get-BitsTransfer -AllUsers -ErrorAction Stop -WarningAction SilentlyContinue)) {
                if (-not $j) { continue }
                if ([string]$j.JobState -eq 'Transferring') {
                    $res.BitsCount = $res.BitsCount + 1
                    try {
                        $total = [double]$j.BytesTotal
                        # An unknown size is reported as UInt64.MaxValue
                        if ($total -gt 0 -and $total -lt [double]1e15) {
                            $left = $total - [double]$j.BytesTransferred
                            if ($left -gt 0) { $res.BitsBytes += $left }
                        }
                    } catch {}
                    $dn = [string]$j.DisplayName
                    if ($dn -and -not $names.Contains($dn)) { $names.Add($dn) }
                }
            }
            $res.BitsNames = $names.ToArray()
        } catch { Write-Log "NETCHECK Get-BitsTransfer: $($_.Exception.Message)" }
    }
    return $res
}

# PC check-up menu: "Why am I lagging? (network check)"
function Invoke-NetworkCheck {
    Section "Why am I lagging? (network check)"
    Info "Looks for real causes of lag. Read-only: nothing on your PC is changed."
    $summary = New-Object System.Collections.Generic.List[string]
    $pinged = $false
    try {
        # ---- Active connection ----
        $conn = $null
        try { $conn = Get-NetworkConnection } catch { $conn = $null; Write-Log "NETCHECK connection: $($_.Exception.Message)" }
        $isWifi = $false
        $gw = ''
        Write-Host ""
        Write-Host "   Your connection" -ForegroundColor White
        if (-not $conn -or -not $conn.Found) {
            Warn "No active network connection found (no default gateway) - are you connected?"
            $summary.Add('No active network connection was found')
        } else {
            $isWifi = [bool]$conn.IsWifi
            $adName = $conn.Description
            if (-not $adName) { $adName = $conn.Name }
            if (-not $adName) { $adName = "interface $($conn.InterfaceIndex)" }
            $kind = 'network adapter'
            if ($conn.IsWifi) { $kind = 'Wi-Fi' }
            elseif ($conn.IsMobile) { $kind = 'mobile data' }
            elseif ($conn.IsEthernet) { $kind = 'cable (Ethernet)' }
            $speedText = ''
            if ($conn.LinkSpeed -and $conn.LinkSpeed -gt 0) { $speedText = " at $(Format-LinkSpeed $conn.LinkSpeed)" }
            Info "Connected by $kind$speedText - $adName"
            $ipTmp = $null
            if ($conn.Gateway -and $conn.Gateway -ne '0.0.0.0' -and [System.Net.IPAddress]::TryParse([string]$conn.Gateway, [ref]$ipTmp)) {
                $gw = [string]$conn.Gateway
                Info "Router (gateway): $gw"
            }

            if ($conn.IsMobile) {
                Info "Mobile (4G/5G) connections have higher, changing ping - use Wi-Fi or a cable for gaming if you can."
                $summary.Add('You are on mobile data, which has higher and less stable ping')
            }
            if ($conn.IsEthernet -and -not $conn.IsVirtual -and $conn.LinkSpeed -and $conn.LinkSpeed -gt 0 -and $conn.LinkSpeed -lt [double]1000000000) {
                $sp = Format-LinkSpeed $conn.LinkSpeed
                Info "Your cable link is only $sp - usually a damaged/old cable or port; try another cable or router port."
                $summary.Add("Cable link is only $sp (try another cable or port)")
            }

            # ---- VPN ----
            $vpns = @()
            try { $vpns = @(Get-NetworkVpnAdapters $conn) } catch { $vpns = @() }
            if ($vpns.Count -gt 0) {
                Info "VPN in use ($($vpns -join ', ')): a VPN adds latency - turn it off for gaming unless you need it."
                $summary.Add('A VPN is on (adds latency)')
            }

            # ---- Wi-Fi details ----
            if ($isWifi) {
                $isServer = $false
                try {
                    if ($Script:Sys) { $isServer = [bool]$Script:Sys.IsServer }
                    else {
                        $os = @(Get-CimSafe -Class Win32_OperatingSystem) | Where-Object { $_ } | Select-Object -First 1
                        if ($os -and [int]$os.ProductType -gt 1) { $isServer = $true }
                    }
                } catch {}
                $wlanRunning = $false
                try {
                    $svc = Get-Service -Name 'WlanSvc' -ErrorAction SilentlyContinue
                    if ($svc -and [string]$svc.Status -eq 'Running') { $wlanRunning = $true }
                } catch {}
                if ($isServer) {
                    Info "Wi-Fi details unavailable on Windows Server."
                } elseif (-not $wlanRunning -or -not (Get-Command netsh.exe -ErrorAction SilentlyContinue)) {
                    Info "Wi-Fi details unavailable (the WLAN AutoConfig service isn't running)."
                } else {
                    $wl = @()
                    try { $wl = @(& netsh.exe wlan show interfaces 2>$null | ForEach-Object { [string]$_ }) } catch { $wl = @() }
                    $wi = Get-WlanInfoFromText -Lines $wl
                    if ($null -eq $wi.Signal) {
                        Info "Wi-Fi details unavailable (Windows 11 hides them when Location is off)."
                    } else {
                        $parts = @("signal $($wi.Signal)%")
                        if ($wi.Radio) { $parts += $wi.Radio }
                        if ($null -ne $wi.BandGHz) { $parts += ("{0:0.#} GHz" -f $wi.BandGHz) }
                        elseif ($null -ne $wi.Channel) { $parts += "channel $($wi.Channel)" }
                        Info "Wi-Fi: $($parts -join ', ')"
                        $wAdv = @(Get-WlanAdvice $wi)
                        foreach ($t in $wAdv) {
                            Warn $t
                            $summary.Add($t)
                        }
                        if ($wAdv.Count -eq 0) { Done "Wi-Fi signal and band look fine" }
                    }
                }
            }
        }

        # ---- Background downloads ----
        Write-Host ""
        Write-Host "   Background downloads" -ForegroundColor White
        $dl = $null
        try { $dl = Get-BackgroundDownloads } catch { $dl = $null }
        $anyDl = $false
        if ($dl -and $dl.DoCount -gt 0) {
            $anyDl = $true
            $t = 'Windows Update (or the Microsoft Store) is downloading right now - this can cause lag'
            if ($dl.DoBytes -gt 0) { $t = "Windows Update (or the Microsoft Store) is downloading $(Format-Size $dl.DoBytes) right now - this can cause lag" }
            Warn $t
            $summary.Add($t)
        }
        if ($dl -and $dl.BitsCount -gt 0) {
            $anyDl = $true
            $who = ''
            if (@($dl.BitsNames).Count -gt 0) { $who = " ($(Get-Short (@($dl.BitsNames) -join ', ') 60))" }
            $left = ''
            if ($dl.BitsBytes -gt 0) { $left = ", $(Format-Size $dl.BitsBytes) left" }
            $t = "$($dl.BitsCount) background download(s) running$who$left - this can cause lag"
            Warn $t
            $summary.Add($t)
        }
        if ($anyDl) {
            Info "Let them finish, or pause updates in Settings > Windows Update while you play."
        } else {
            Done "Nothing big is downloading in the background"
        }

        # ---- Latency / packet loss ----
        if (Ask "Measure your connection? It pings your router and Cloudflare's public DNS ($($Script:NetInternetHost)) - nothing about you is sent." 'CHOICE' 'Takes about 10 seconds. Pause downloads and streams for a fair result.') {
            $pinged = $true
            Write-Host ""
            Write-Host "   Ping test" -ForegroundColor White
            $gwStats = $null
            if ($gw) {
                $gwStats = Measure-PingTarget -Address $gw -Label "Your router ($gw)"
                Info "Router   ($gw): $(Format-PingStats $gwStats)"
            } else {
                Info "No router address found - only the internet is tested."
            }
            $netStats = Measure-PingTarget -Address $Script:NetInternetHost -Label "Internet ($($Script:NetInternetHost))"
            Info "Internet ($($Script:NetInternetHost)): $(Format-PingStats $netStats)"
            foreach ($a in @(Get-PingAdvice -Gateway $gwStats -Internet $netStats -IsWifi $isWifi)) {
                if (-not $a) { continue }
                switch ($a.Level) {
                    'WARN'  { Warn $a.Text; $summary.Add($a.Text) }
                    'OK'    { Done $a.Text }
                    default { Info $a.Text }
                }
            }
        } else {
            Skip "Ping test"
        }
    } catch {
        Warn "The network check stopped early: $($_.Exception.Message)"
        Write-Log "NETCHECK failed: $($_.Exception.Message)"
    }

    # ---- Summary ----
    Write-Host ""
    Write-Host "   Summary" -ForegroundColor White
    if ($summary.Count -eq 0) {
        if ($pinged) { Done "No obvious cause of lag found on this PC or your network." }
        else { Done "No obvious cause of lag found (the ping test was skipped)." }
        Info "If a game still lags, its server may be far away or busy - pick a closer server or region."
    } else {
        foreach ($s in $summary) { Write-Host "   - $s" -ForegroundColor Yellow }
        if ($isWifi) { Info "Tip: a network cable is always more stable than Wi-Fi for gaming." }
    }
    Write-Log "NETCHECK summary: $($summary.Count) finding(s): $($summary -join ' | ')"
}

# Self-test for the network check (read-only). Returns the number of failures.
function Test-NetworkCheck {
    $fails = 0

    # Ping statistics on made-up numbers
    $st = $null
    try { $st = Get-PingStats -Rtts @(10, 20, 10, 20) -Sent 5 } catch { $st = $null }
    $ok = [bool]($st -and $st.AvgMs -eq 15 -and $st.JitterMs -eq 10 -and $st.LossPct -eq 20 -and $st.Received -eq 4 -and $st.MaxMs -eq 20)
    Write-TestResult $ok "Network check: ping stats for 10,20,10,20 (5 sent) = avg $($st.AvgMs), jitter $($st.JitterMs), loss $($st.LossPct)% (want 15, 10, 20)"
    if (-not $ok) { $fails++ }
    $st = $null
    try { $st = Get-PingStats -Rtts @() -Sent 4 } catch { $st = $null }
    $ok = [bool]($st -and $st.Received -eq 0 -and $st.LossPct -eq 100 -and $null -eq $st.AvgMs)
    Write-TestResult $ok "Network check: no replies = 100% loss"
    if (-not $ok) { $fails++ }

    # Ping advice: which side the problem is on
    $good = Get-PingStats -Rtts @(2, 3, 2, 3, 2) -Sent 5
    $badGw = Get-PingStats -Rtts @(5, 60, 8, 90, 4) -Sent 5
    $lossy = Get-PingStats -Rtts @(20, 21, 20, 22) -Sent 5
    $none = Get-PingStats -Rtts @() -Sent 5
    $netOk = Get-PingStats -Rtts @(20, 21, 20, 22, 21) -Sent 5
    $a1 = @(Get-PingAdvice -Gateway $badGw -Internet $lossy -IsWifi $true)
    $a2 = @(Get-PingAdvice -Gateway $good -Internet $lossy -IsWifi $true)
    $a3 = @(Get-PingAdvice -Gateway $none -Internet $netOk -IsWifi $false)
    $ok = ($a1.Count -ge 1 -and $a1[0].Level -eq 'WARN' -and $a1[0].Text -match 'router \(Wi-Fi\)') -and
          ($a2.Count -ge 1 -and $a2[0].Level -eq 'WARN' -and $a2[0].Text -match 'internet connection') -and
          (@($a3 | Where-Object { $_.Level -eq 'INFO' -and $_.Text -match "doesn't answer pings" }).Count -eq 1) -and
          (@($a3 | Where-Object { $_.Level -eq 'WARN' }).Count -eq 0)
    Write-TestResult $ok "Network check: ping advice blames Wi-Fi, internet or nobody correctly"
    if (-not $ok) { $fails++ }

    # netsh output in English (Windows 11) and German
    $en = @(
        'There is 1 interface on the system:'
        ''
        '    Name                   : Wi-Fi'
        '    Description            : Realtek RTL8822BE 802.11ac PCIe Adapter'
        '    State                  : connected'
        '    SSID                   : HomeNet'
        '    Radio type             : 802.11ac'
        '    Authentication         : WPA2-Personal'
        '    Band                   : 2.4 GHz'
        '    Channel                : 6'
        '    Receive rate (Mbps)    : 144.4'
        '    Transmit rate (Mbps)   : 144.4'
        '    Signal                 : 52%'
        '    Profile                : HomeNet'
    )
    $de = @(
        'Es ist 1 Schnittstelle auf dem System vorhanden:'
        ''
        '    Name                   : WLAN'
        '    Beschreibung           : Intel(R) Wi-Fi 6 AX201 160MHz'
        '    Status                 : Verbunden'
        '    SSID                   : Heimnetz'
        '    Funktyp                : 802.11ax'
        '    Band                   : 5 GHz'
        '    Kanal                  : 36'
        '    Empfangsrate (MBit/s)  : 1201'
        '    Signal                 : 74 %'
    )
    $wEn = $null; $wDe = $null; $wNone = $null
    try {
        $wEn = Get-WlanInfoFromText -Lines $en
        $wDe = Get-WlanInfoFromText -Lines $de
        $wNone = Get-WlanInfoFromText -Lines @('Network shell commands need location permission to access WLAN information.')
    } catch {}
    $ok = [bool]($wEn -and $wEn.Signal -eq 52 -and $wEn.Radio -eq '802.11ac' -and $wEn.BandGHz -eq 2.4 -and $wEn.Channel -eq 6)
    Write-TestResult $ok "Network check: English netsh output read (signal $($wEn.Signal), $($wEn.Radio), $($wEn.BandGHz) GHz)"
    if (-not $ok) { $fails++ }
    $ok = [bool]($wDe -and $wDe.Signal -eq 74 -and $wDe.Radio -eq '802.11ax' -and $wDe.BandGHz -eq 5 -and $wDe.Channel -eq 36)
    Write-TestResult $ok "Network check: German netsh output read (signal $($wDe.Signal), $($wDe.Radio), $($wDe.BandGHz) GHz)"
    if (-not $ok) { $fails++ }
    $ok = [bool]($wNone -and $null -eq $wNone.Signal)
    Write-TestResult $ok "Network check: netsh output without Wi-Fi details gives no signal"
    if (-not $ok) { $fails++ }
    $advEn = @(Get-WlanAdvice $wEn)
    $advDe = @(Get-WlanAdvice $wDe)
    $ok = ($advEn.Count -eq 2 -and $advEn[0] -match 'Weak' -and $advEn[1] -match '5 GHz network$' -and $advDe.Count -eq 0)
    Write-TestResult $ok "Network check: Wi-Fi advice (weak signal + 2.4 GHz found, nothing for a good 5 GHz link)"
    if (-not $ok) { $fails++ }
    # A network named "75%" is not the signal (BSSID line present too)
    $wPct = $null
    try {
        $wPct = Get-WlanInfoFromText -Lines @(
            '    SSID                   : 75%'
            '    BSSID                  : aa:bb:cc:dd:ee:ff'
            '    Radio type             : 802.11n'
            '    Signal                 : 52%'
            '    Profile                : 75%'
        )
    } catch {}
    $ok = [bool]($wPct -and $wPct.Signal -eq 52)
    Write-TestResult $ok "Network check: SSID '75%' is not read as the signal (got $($wPct.Signal), want 52)"
    if (-not $ok) { $fails++ }
    # Windows 10 prints no Band line: Wi-Fi 6 on channel 6 is 2.4 GHz
    $w10 = [pscustomobject]@{ Signal = 80; Radio = '802.11ax'; BandGHz = $null; Channel = 6 }
    $adv10 = @(Get-WlanAdvice $w10 -Build 19045)
    $ok = ($adv10.Count -eq 1 -and $adv10[0] -match '2\.4 GHz' -and $adv10[0] -match '5 GHz network$')
    Write-TestResult $ok "Network check: Windows 10, 802.11ax on channel 6 with no band gives 2.4 GHz advice"
    if (-not $ok) { $fails++ }

    # VPN names
    $ok = (Test-NetworkVpnName 'WireGuard Tunnel') -and (Test-NetworkVpnName 'TAP-Windows Adapter V9') -and
          -not (Test-NetworkVpnName 'Intel(R) Ethernet Connection (7) I219-V') -and -not (Test-NetworkVpnName '')
    Write-TestResult $ok "Network check: VPN adapters recognised by name"
    if (-not $ok) { $fails++ }

    # A real ping to this PC
    $lo = $null
    try { $lo = Measure-PingTarget -Address '127.0.0.1' -Count 3 -IntervalMs 0 -TimeoutMs 1000 } catch { $lo = $null }
    $ok = [bool]($lo -and $lo.Sent -eq 3 -and $lo.Received -ge 1)
    Write-TestResult $ok "Network check: ping to 127.0.0.1 replies ($(Format-PingStats $lo))"
    if (-not $ok) { $fails++ }

    # The connection lookup never throws
    $c = $null
    $threw = $false
    try { $c = Get-NetworkConnection } catch { $threw = $true }
    $desc = 'none found'
    if ($c -and $c.Found) { $desc = "interface $($c.InterfaceIndex) '$($c.Description)', gateway $($c.Gateway)" }
    Write-TestResult (-not $threw) "Network check: active connection lookup works ($desc)"
    if ($threw) { $fails++ }

    # The whole check in non-interactive mode (no pings, since Ask says No)
    $oldNI = $Script:NonInteractive
    try {
        $Script:NonInteractive = $true
        Invoke-NetworkCheck | Out-Null
        Write-TestResult $true 'Network check: runs without errors in non-interactive mode'
    } catch {
        Write-TestResult $false "Network check threw: $($_.Exception.Message)"
        $fails++
    } finally {
        $Script:NonInteractive = $oldNI
    }
    return [int]$fails
}

# ============================================================
# CPU SLOWED DOWN + OVERLAYS (read-only)
# ============================================================
# "CPU slowed down by heat or power limits": while the processor is busy,
# Windows' Processor Information counters say how fast it really runs
# (% Processor Performance, 100 = its rated speed, more with turbo).
# Busy but well below 100 = heat or a power limit. Kernel-Processor-Power
# event 37 = "speed limited by system firmware".
# "Overlays and recorders running": Discord / Steam / NVIDIA / RTSS / OBS /
# Game Bar / Medal / Overwolf. Advice only - nothing is ever closed.
$Script:ThrottleEventDays = 7
$Script:ThrottleEventCap  = 200    # most event 37 records read in one query
$Script:ThrottleIsVM      = $null  # cached Test-ThrottleVirtualMachine answer

# Process names (without .exe) of in-game overlays and recorders
$Script:OverlayApps = @(
    @{ Names = @('DiscordHookHelper', 'DiscordHookHelper64');            Label = 'Discord overlay' },
    @{ Names = @('gameoverlayui', 'gameoverlayui64');                    Label = 'Steam overlay' },
    @{ Names = @('nvsphelper64', 'nvsphelper', 'NVIDIA Share', 'NVIDIA Overlay'); Label = 'NVIDIA overlay / Instant Replay' },
    @{ Names = @('RTSS');                                                Label = 'RivaTuner (MSI Afterburner overlay)' },
    @{ Names = @('obs64', 'obs32');                                      Label = 'OBS' },
    @{ Names = @('XboxGameBarWidgets', 'GameBar', 'GameBarFTServer');    Label = 'Xbox Game Bar' },
    @{ Names = @('Medal');                                               Label = 'Medal' },
    @{ Names = @('Overwolf');                                            Label = 'Overwolf' }
)

# Samples the processor counters $Count times, $IntervalMs apart.
# Returns @{ Performance; Utility; Time; Samples } (averages) or $null when
# the counter class is missing or never answered. Performance can be above
# 100 (turbo). The first read of a formatted counter can be all zeros, so
# samples with Performance 0 are left out.
function Get-CpuThrottleSample {
    param([int]$Count = 3, [int]$IntervalMs = 1000)
    if ($Count -lt 1) { $Count = 1 }
    $perf = New-Object System.Collections.Generic.List[double]
    $util = New-Object System.Collections.Generic.List[double]
    $time = New-Object System.Collections.Generic.List[double]
    for ($i = 0; $i -lt $Count; $i++) {
        if ($i -gt 0) { Start-Sleep -Milliseconds $IntervalMs }
        $row = $null
        try {
            $row = Get-CimSafe 'Win32_PerfFormattedData_Counters_ProcessorInformation' "Name='_Total'" |
                Where-Object { $_ } | Select-Object -First 1
        } catch { $row = $null }
        if (-not $row) {
            if ($i -eq 0) { break }   # class missing: don't wait for nothing
            continue
        }
        $p = ConvertTo-SlowNowNumber $row.PercentProcessorPerformance
        if ($p -le 0) { continue }
        $perf.Add($p)
        $util.Add((ConvertTo-SlowNowNumber $row.PercentProcessorUtility))
        if ($null -ne $row.PercentProcessorTime) { $time.Add((ConvertTo-SlowNowNumber $row.PercentProcessorTime)) }
    }
    if ($perf.Count -eq 0) { return $null }
    $avg = {
        param($List)
        if ($List.Count -eq 0) { return $null }
        $sum = [double]0
        foreach ($v in $List) { $sum += [double]$v }
        return [math]::Round($sum / $List.Count, 1)
    }
    return [pscustomobject]@{
        Performance = (& $avg $perf)
        Utility     = (& $avg $util)
        Time        = (& $avg $time)
        Samples     = $perf.Count
    }
}

# Pure: one sample -> WARN (busy but slowed down), OK (busy at full speed) or
# $null (idle, on battery, Power saver, or no sample - nothing to say).
# Busy = % Processor Time > 60. % Processor Utility is used when Time is
# missing; it already includes the speed (Time x Performance / 100), so a
# badly slowed processor can show a low Utility even when fully busy.
function Get-CpuThrottleAdvice {
    param($Sample, [bool]$OnBattery = $false, [bool]$PowerSaver = $false)
    if ($null -eq $Sample) { return $null }
    if ($OnBattery -or $PowerSaver) { return $null }   # reported already by the slow-PC check
    $perf = ConvertTo-SlowNowNumber $Sample.Performance
    if ($perf -le 0) { return $null }
    if ($null -ne $Sample.Time) { $busy = ConvertTo-SlowNowNumber $Sample.Time }
    else { $busy = ConvertTo-SlowNowNumber $Sample.Utility }
    if ($busy -le 60) { return $null }
    $n = [int][math]::Round($perf, 0)
    if ($perf -lt 70) {
        return [pscustomobject]@{ Status = 'WARN'; Text = "Your processor ran at $n% of its full speed while busy - likely heat or a power limit. Clean the fans/vents, check the laptop's power mode, or the BIOS power limits." }
    }
    return [pscustomobject]@{ Status = 'OK'; Text = "Processor ran at $n% of its rated speed while busy - not slowed down by heat or power limits" }
}

# On how many DIFFERENT days (today and the $Days - 1 days before) was
# Kernel-Processor-Power event 37 ("speed limited by system firmware")
# logged? Windows writes it once per logical processor and repeats it about
# hourly while the limit lasts, so raw counts mean little; days do.
# 0 when none, $null if the log couldn't be read. Reads at most
# $Script:ThrottleEventCap records (Get-WinEvent formats each one); when the
# cap is hit, each older day is checked with a 1-record query instead.
function Get-CpuFirmwareLimitCount {
    param([int]$Days = $Script:ThrottleEventDays)
    if ($Days -lt 1) { $Days = 1 }
    $first = (Get-Date).Date.AddDays(-($Days - 1))
    $base = @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37 }
    $seen = @{}
    try {
        $filter = $base.Clone(); $filter.StartTime = $first
        $ev = @(Get-WinEvent -FilterHashtable $filter -MaxEvents $Script:ThrottleEventCap -ErrorAction Stop)
        $oldest = $null
        foreach ($e in $ev) {
            if (-not $e -or -not ($e.TimeCreated -is [datetime])) { continue }
            $d = $e.TimeCreated.Date
            $seen[$d.ToString('yyyy-MM-dd')] = $true
            if ($null -eq $oldest -or $d -lt $oldest) { $oldest = $d }
        }
        if ($ev.Count -ge $Script:ThrottleEventCap -and $null -ne $oldest) {
            # Cap hit: the days before the oldest record read are still unknown
            $day = $oldest.AddDays(-1)
            while ($day -ge $first) {
                try {
                    $f = $base.Clone(); $f.StartTime = $day; $f.EndTime = $day.AddDays(1)
                    $one = @(Get-WinEvent -FilterHashtable $f -MaxEvents 1 -ErrorAction Stop)
                    if ($one.Count -gt 0) { $seen[$day.ToString('yyyy-MM-dd')] = $true }
                } catch {
                    if (-not ([string]$_.FullyQualifiedErrorId -match 'NoMatchingEventsFound')) { throw }
                }
                $day = $day.AddDays(-1)
            }
        }
        return [int]$seen.Count
    } catch {
        if ([string]$_.FullyQualifiedErrorId -match 'NoMatchingEventsFound') { return [int]$seen.Count }
        Write-Log "THROTTLE event 37 query failed: $($_.Exception.Message)"
        return $null
    }
}

# Pure: number of days with event 37 -> INFO from 2 days up, else $null
# (one entry, often at startup, is normal; unknown says nothing)
function Get-CpuFirmwareLimitAdvice {
    param($Count)
    if ($null -eq $Count) { return $null }
    $n = 0
    try { $n = [int]$Count } catch { return $null }
    if ($n -lt 2) { return $null }
    return [pscustomobject]@{ Status = 'INFO'; Text = "Windows noted the processor being slowed by the PC's firmware on $n of the last $($Script:ThrottleEventDays) days - this can mean heat or a power limit (clean the fans/vents, check the power mode). A single entry at startup is normal." }
}

# Is this Windows running in a virtual machine? There the processor counters
# show the host's scheduling, not heat or power limits. Uses $Script:Sys.IsVM
# when a scan set it, else Win32_ComputerSystem (cached). $false if unknown.
function Test-ThrottleVirtualMachine {
    if ($Script:Sys -is [hashtable] -and $Script:Sys.ContainsKey('IsVM')) { return [bool]$Script:Sys.IsVM }
    if ($null -ne $Script:ThrottleIsVM) { return [bool]$Script:ThrottleIsVM }
    $vm = $false
    try {
        $cs = Get-CimSafe 'Win32_ComputerSystem' | Where-Object { $_ } | Select-Object -First 1
        if ($cs) {
            $id = "$([string]$cs.Manufacturer) | $([string]$cs.Model)"
            $vm = [bool]($id -match 'Virtual Machine|VMware|VirtualBox|innotek|QEMU|\bKVM\b|^Xen\b|HVM domU|Parallels|Bochs|Amazon EC2|Google Compute')
        }
    } catch { $vm = $false }
    $Script:ThrottleIsVM = $vm
    return [bool]$vm
}

# On battery / Power saver right now? (both slow the processor on purpose)
function Get-ThrottlePowerState {
    $bat = $false; $saver = $false
    try { $bat = [bool](Test-OnBattery) } catch {}
    try {
        $scheme = Get-ActivePowerScheme
        if ($scheme -and [string]$scheme.Guid -eq $Script:SlowNowPowerSaver) { $saver = $true }
    } catch {}
    return @{ OnBattery = $bat; PowerSaver = $saver }
}

# Health check items ([pscustomobject]@{ Status; Text }) for the PC report.
# The CPU is usually idle there, so only a WARN when the samples happen to be
# busy, plus the event 37 INFO. Nothing at all when there's nothing to say.
# -Sample / -OnBattery / -PowerSaver / -FirmwareEvents replace the real reads (self-test).
function Get-ThrottleHealthChecks {
    param($Sample, $OnBattery, $PowerSaver, $FirmwareEvents)
    $items = [System.Collections.Generic.List[object]]::new()
    try {
        $bat = $false; $saver = $false
        if (-not ($PSBoundParameters.ContainsKey('OnBattery') -and $PSBoundParameters.ContainsKey('PowerSaver'))) {
            $pw = Get-ThrottlePowerState
            $bat = [bool]$pw.OnBattery; $saver = [bool]$pw.PowerSaver
        }
        if ($PSBoundParameters.ContainsKey('OnBattery'))  { $bat = [bool]$OnBattery }
        if ($PSBoundParameters.ContainsKey('PowerSaver')) { $saver = [bool]$PowerSaver }
        if (-not $bat -and -not $saver) {
            if ($PSBoundParameters.ContainsKey('Sample')) { $s = $Sample }
            elseif (Test-ThrottleVirtualMachine) { $s = $null }   # VM: counters say nothing about heat
            else { $s = Get-CpuThrottleSample }
            $a = Get-CpuThrottleAdvice -Sample $s -OnBattery $bat -PowerSaver $saver
            if ($a -and [string]$a.Status -eq 'WARN') { $items.Add($a) | Out-Null }
        }
        if ($PSBoundParameters.ContainsKey('FirmwareEvents')) { $ev = $FirmwareEvents } else { $ev = Get-CpuFirmwareLimitCount }
        $info = Get-CpuFirmwareLimitAdvice -Count $ev
        if ($info) { $items.Add($info) | Out-Null }
    } catch {
        Write-Log "THROTTLE health check failed: $($_.Exception.Message)"
    }
    return $items.ToArray()
}

# Pure: process names (with or without .exe, any case) -> labels of the
# overlays / recorders among them, each once, in $Script:OverlayApps order.
function Get-OverlayApps {
    param([string[]]$Names)
    $have = @{}
    foreach ($n in @($Names)) {
        if (-not $n) { continue }
        $k = (([string]$n).Trim() -replace '\.exe$', '').ToLower()
        if ($k) { $have[$k] = $true }
    }
    $found = New-Object System.Collections.Generic.List[string]
    foreach ($app in $Script:OverlayApps) {
        foreach ($p in @($app.Names)) {
            if ($have.ContainsKey(([string]$p).ToLower())) { $found.Add([string]$app.Label); break }
        }
    }
    return $found.ToArray()
}

# Pure: overlay labels -> one advice line, or '' when fewer than 2 run
function Get-OverlayAdviceLine {
    param([string[]]$Labels)
    $list = @(@($Labels) | Where-Object { $_ })
    if ($list.Count -lt 2) { return '' }
    return "$($list.Count) overlays/recorders running: $($list -join ', ') - turn off the ones you don't use (each can cause stutter in games)."
}

# Extra "What this means" lines for Show-SlowNow: processor slowed down by
# heat / power limits (only sampled when the processor is busy) and overlays.
function Get-SlowNowExtraLines {
    param($Activity, [double]$CpuPct = 100)
    $out = New-Object System.Collections.Generic.List[string]
    try {
        # A WARN needs more than 60% busy, so don't sample below 55%; skip VMs
        if ($CpuPct -ge 55 -and -not (Test-ThrottleVirtualMachine)) {
            $pw = Get-ThrottlePowerState
            if (-not $pw.OnBattery -and -not $pw.PowerSaver) {
                $a = Get-CpuThrottleAdvice -Sample (Get-CpuThrottleSample) -OnBattery $false -PowerSaver $false
                if ($a -and [string]$a.Status -eq 'WARN') { $out.Add([string]$a.Text) }
            }
        }
    } catch { Write-Log "SlowNow: throttle check failed: $($_.Exception.Message)" }
    try {
        $names = @(@($Activity) | Where-Object { $_ } | ForEach-Object { [string]$_.Name })
        if ($names.Count -eq 0) { $names = @(Get-Process -ErrorAction SilentlyContinue | ForEach-Object { [string]$_.ProcessName }) }
        $line = Get-OverlayAdviceLine -Labels @(Get-OverlayApps -Names $names)
        if ($line) { $out.Add($line) }
    } catch { Write-Log "SlowNow: overlay check failed: $($_.Exception.Message)" }
    return $out.ToArray()
}

# Self-test (read-only). Returns the number of failures.
function Test-ThrottleCheck {
    $fails = 0
    $isGood = {
        param($x)
        return [bool]($null -ne $x -and -not ($x -is [array]) -and @('OK', 'INFO', 'WARN') -contains [string]$x.Status -and [string]$x.Text)
    }
    $mk = {
        param($Perf, $Util, $Time)
        [pscustomobject]@{ Performance = $Perf; Utility = $Util; Time = $Time; Samples = 3 }
    }

    # Advice rules on made-up samples
    $cases = @(
        @{ Name = 'busy + slowed down -> WARN';                Sample = (& $mk 45 43 95);   Bat = $false; Saver = $false; Want = 'WARN' },
        @{ Name = 'busy + slowed down, no Time (Utility) -> WARN'; Sample = (& $mk 65 62 $null); Bat = $false; Saver = $false; Want = 'WARN' },
        @{ Name = 'busy + full speed -> OK';                   Sample = (& $mk 105 95 90);  Bat = $false; Saver = $false; Want = 'OK' },
        @{ Name = 'busy + turbo above 100% -> OK';             Sample = (& $mk 135 120 88); Bat = $false; Saver = $false; Want = 'OK' },
        @{ Name = 'idle + slow -> nothing';                    Sample = (& $mk 40 4 10);    Bat = $false; Saver = $false; Want = '' },
        @{ Name = 'exactly 60% busy -> nothing';               Sample = (& $mk 40 24 60);   Bat = $false; Saver = $false; Want = '' },
        @{ Name = 'busy + slow on battery -> nothing';         Sample = (& $mk 45 43 95);   Bat = $true;  Saver = $false; Want = '' },
        @{ Name = 'busy + slow on Power saver -> nothing';     Sample = (& $mk 45 43 95);   Bat = $false; Saver = $true;  Want = '' },
        @{ Name = 'missing counter class -> nothing';          Sample = $null;              Bat = $false; Saver = $false; Want = '' }
    )
    foreach ($c in $cases) {
        $got = ''
        try {
            $r = Get-CpuThrottleAdvice -Sample $c.Sample -OnBattery $c.Bat -PowerSaver $c.Saver
            if ($r) { $got = [string]$r.Status }
        } catch { $got = "threw: $($_.Exception.Message)" }
        $ok = ($got -eq $c.Want)
        Write-TestResult $ok "Throttle check: $($c.Name) (got '$got')"
        if (-not $ok) { $fails++ }
    }
    $ok = $false
    try {
        $r = Get-CpuThrottleAdvice -Sample (& $mk 45 43 95)
        $ok = [bool]($r -and [string]$r.Text -match 'ran at 45% of its full speed' -and [string]$r.Text -match 'BIOS')
    } catch {}
    Write-TestResult $ok 'Throttle check: warning names the speed (45%) and the fixes'
    if (-not $ok) { $fails++ }

    # Event 37 advice (Count = days with the event)
    $evCases = @(
        @{ Name = 'unknown -> nothing'; Days = $null; Want = '' },
        @{ Name = '0 days -> nothing';  Days = 0;     Want = '' },
        @{ Name = '1 day -> nothing';   Days = 1;     Want = '' },
        @{ Name = '2 days -> INFO';     Days = 2;     Want = 'INFO' },
        @{ Name = '7 days -> INFO';     Days = 7;     Want = 'INFO' }
    )
    foreach ($c in $evCases) {
        $got = ''; $ok = $false
        try {
            $r = Get-CpuFirmwareLimitAdvice -Count $c.Days
            if ($r) { $got = [string]$r.Status }
            if ($c.Want) {
                $ok = ($got -eq $c.Want -and (& $isGood $r) -and
                       [string]$r.Text -match ("on $($c.Days) of the last $($Script:ThrottleEventDays) days") -and
                       [string]$r.Text -match 'single entry at startup is normal')
            } else { $ok = ($null -eq $r) }
        } catch { $got = "threw: $($_.Exception.Message)" }
        Write-TestResult $ok "Throttle check: firmware limit days: $($c.Name) (got '$got')"
        if (-not $ok) { $fails++ }
    }

    # Overlay matching
    $ovCases = @(
        @{ Name = 'Discord + Steam (.exe, any case)'; In = @('Discord', 'DiscordHookHelper.exe', 'GAMEOVERLAYUI', 'notepad'); Want = 'Discord overlay|Steam overlay' },
        @{ Name = 'obs64 + OBS32.EXE counted once';   In = @('obs64', 'OBS32.EXE', 'rtss.exe');                             Want = 'RivaTuner (MSI Afterburner overlay)|OBS' },
        @{ Name = 'Game Bar, Medal, Overwolf, NVIDIA'; In = @('GameBarFTServer', 'XboxGameBarWidgets', 'medal', 'Overwolf.exe', 'NVIDIA Share'); Want = 'NVIDIA overlay / Instant Replay|Xbox Game Bar|Medal|Overwolf' },
        @{ Name = 'look-alike names do not match';     In = @('obs64extra', 'Discord', 'steam', 'nvcontainer');           Want = '' },
        @{ Name = 'no names';                          In = @();                                                         Want = '' }
    )
    foreach ($c in $ovCases) {
        $got = ''
        try { $got = (@(Get-OverlayApps -Names $c.In)) -join '|' } catch { $got = "threw: $($_.Exception.Message)" }
        $ok = ($got -eq $c.Want)
        Write-TestResult $ok "Throttle check: overlays: $($c.Name) (got '$got')"
        if (-not $ok) { $fails++ }
    }
    $ok = $false
    try {
        $two = Get-OverlayAdviceLine -Labels @('Discord overlay', 'Steam overlay')
        $one = Get-OverlayAdviceLine -Labels @('OBS')
        $ok = ([string]$two -match '^2 overlays/recorders running: Discord overlay, Steam overlay - turn off the ones you') -and ([string]$one -eq '')
    } catch {}
    Write-TestResult $ok 'Throttle check: overlay advice only from 2 overlays up'
    if (-not $ok) { $fails++ }

    # Health items on made-up data: one proper object each, never an array
    $hcCases = @(
        @{ Name = 'busy+slow, events on 2 days -> WARN + INFO'; Sample = (& $mk 45 43 95);  Bat = $false; Ev = 2;     Want = 'WARN|INFO' },
        @{ Name = 'busy+slow on battery -> INFO only';     Sample = (& $mk 45 43 95);  Bat = $true;  Ev = 2;     Want = 'INFO' },
        @{ Name = 'busy at full speed, no events -> none';  Sample = (& $mk 100 95 95); Bat = $false; Ev = 0;     Want = '' },
        @{ Name = 'busy+slow, event on 1 day -> WARN only'; Sample = (& $mk 45 43 95);  Bat = $false; Ev = 1;     Want = 'WARN' },
        @{ Name = 'no counters, log unreadable -> none';    Sample = $null;             Bat = $false; Ev = $null; Want = '' }
    )
    foreach ($c in $hcCases) {
        $got = ''; $ok = $false
        try {
            $items = @(Get-ThrottleHealthChecks -Sample $c.Sample -OnBattery $c.Bat -PowerSaver $false -FirmwareEvents $c.Ev)
            $got = (@($items | ForEach-Object { [string]$_.Status })) -join '|'
            $bad = @($items | Where-Object { -not (& $isGood $_) })
            $ok = ($got -eq $c.Want -and $bad.Count -eq 0)
        } catch { $got = "threw: $($_.Exception.Message)" }
        Write-TestResult $ok "Throttle check: health items: $($c.Name) (got '$got')"
        if (-not $ok) { $fails++ }
    }

    # Live reads: must not throw; only check the shape
    $ok = $false; $desc = ''
    try {
        $s = Get-CpuThrottleSample -Count 2 -IntervalMs 500
        if ($null -eq $s) { $ok = $true; $desc = 'counters not available' }
        else {
            $ok = ($s.Performance -is [double] -and $s.Performance -gt 0 -and
                   $s.Utility -is [double] -and $s.Utility -ge 0 -and
                   ($null -eq $s.Time -or ($s.Time -is [double] -and $s.Time -ge 0)) -and [int]$s.Samples -ge 1)
            $desc = "performance $($s.Performance)%, utility $($s.Utility)%, busy $($s.Time)%, $($s.Samples) sample(s)"
        }
    } catch { $desc = "threw: $($_.Exception.Message)" }
    Write-TestResult $ok "Throttle check: live processor sample ($desc)"
    if (-not $ok) { $fails++ }

    $ok = $false; $desc = ''
    try {
        $n = Get-CpuFirmwareLimitCount
        $ok = ($null -eq $n -or ($n -is [int] -and $n -ge 0 -and $n -le $Script:ThrottleEventDays))
        $desc = "$n day(s)"
        if ($null -eq $n) { $desc = 'log not readable' }
    } catch { $desc = "threw: $($_.Exception.Message)" }
    Write-TestResult $ok "Throttle check: live firmware limit event count ($desc)"
    if (-not $ok) { $fails++ }

    $ok = $false; $desc = ''
    try {
        $items = @(Get-ThrottleHealthChecks)
        $bad = @($items | Where-Object { -not (& $isGood $_) })
        $ok = ($bad.Count -eq 0 -and $items.Count -le 2)
        $desc = "$($items.Count) item(s)"
    } catch { $desc = "threw: $($_.Exception.Message)" }
    Write-TestResult $ok "Throttle check: live health items are well-formed ($desc)"
    if (-not $ok) { $fails++ }

    # Virtual machine: no processor sample is taken, so no WARN (forced answer)
    $ok = $false; $desc = ''
    $savedVM = $Script:ThrottleIsVM
    try {
        $Script:ThrottleIsVM = $true
        if ($Script:Sys -is [hashtable] -and $Script:Sys.ContainsKey('IsVM')) { $ok = $true; $desc = 'skipped, scan sets IsVM' }
        else {
            $items = @(Get-ThrottleHealthChecks -OnBattery $false -PowerSaver $false -FirmwareEvents 0)
            $ok = ($items.Count -eq 0)
            $desc = "$($items.Count) item(s)"
        }
    } catch { $desc = "threw: $($_.Exception.Message)" }
    finally { $Script:ThrottleIsVM = $savedVM }
    Write-TestResult $ok "Throttle check: virtual machine -> no processor sample ($desc)"
    if (-not $ok) { $fails++ }

    $ok = $false; $desc = ''
    try {
        $lines = @(Get-SlowNowExtraLines -Activity @() -CpuPct 0)
        $bad = @($lines | Where-Object { -not ($_ -is [string]) -or -not $_ })
        $ok = ($bad.Count -eq 0)
        $desc = "$($lines.Count) line(s)"
    } catch { $desc = "threw: $($_.Exception.Message)" }
    Write-TestResult $ok "Throttle check: slow-PC extra lines are text ($desc)"
    if (-not $ok) { $fails++ }

    return [int]$fails
}

# ============================================================
# WI-FI + USB POWER SAVING (plugged in)
# ============================================================
# Windows can power down the Wi-Fi adapter and USB ports to save energy. On a plugged-in
# PC that causes lag spikes and devices dropping out. This sets only the plugged-in (AC)
# values of the active power plan; battery (DC) values are never touched.

# The plugged-in power values this tweak sets: subgroup, setting, wanted AC value
function Get-PowerSavingTargets {
    return @(
        # Wireless Adapter Settings > Power Saving Mode: 0 = Maximum Performance
        @{ Sub = '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1'; Setting = '12bbebe6-58d6-4636-95bb-3217ef867c1a'; Label = 'Wi-Fi power saving'; Value = 0 }
        # USB settings > USB selective suspend: 0 = Disabled
        @{ Sub = '2a737441-1930-4402-8d77-b2bebba308a3'; Setting = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'; Label = 'USB selective suspend'; Value = 0 }
    )
}

# Subgroup of a PowerValue journal entry. Entries from older versions have none:
# back then the only power values were the Sleep timeouts.
function Get-PowerValueSub {
    param($Change)
    if ($Change -and $Change.Sub) { return [string]$Change.Sub }
    return 'SUB_SLEEP'
}

# Plain name of a power setting, for the preview, Undo and drift lines
function Get-PowerValueLabel {
    param([string]$Setting)
    switch ($Setting) {
        'STANDBYIDLE'   { return 'Sleep after' }
        'HIBERNATEIDLE' { return 'Hibernate after' }
    }
    foreach ($t in @(Get-PowerSavingTargets)) {
        if ($t.Setting -eq $Setting) { return [string]$t.Label }
    }
    return $Setting
}

# A power value as text: timeouts as "never" / "30 min", the Wi-Fi and USB values by name
function Format-PowerValue {
    param([string]$Setting, $Value)
    if ($null -eq $Value) { return 'unknown' }
    $names = $null
    switch ($Setting) {
        'STANDBYIDLE'   { return (Format-Timeout $Value) }
        'HIBERNATEIDLE' { return (Format-Timeout $Value) }
        '12bbebe6-58d6-4636-95bb-3217ef867c1a' { $names = @('Maximum Performance', 'Low Power Saving', 'Medium Power Saving', 'Maximum Power Saving') }
        '48e6b7a6-50f5-4782-a5d4-53bb8f07e226' { $names = @('Disabled', 'Enabled') }
    }
    $n = [int64]$Value
    if ($names -and $n -ge 0 -and $n -lt $names.Count) { return [string]$names[[int]$n] }
    return [string]$n
}

# The journal entry for a plugged-in power value, or $null when there was no old value
# (the setting is missing or hidden here: nothing was changed, nothing to undo)
function New-PowerValueRecord {
    param([string]$Scheme, [string]$Sub, [string]$Setting, $OldAC, $NewAC)
    if (-not $Scheme -or -not $Sub -or -not $Setting -or $null -eq $OldAC -or $null -eq $NewAC) { return $null }
    return @{ Kind = 'PowerValue'; Scheme = $Scheme; Sub = $Sub; Setting = $Setting; OldAC = [int64]$OldAC; NewAC = [int64]$NewAC }
}

# Sets the plugged-in (AC) value of one power setting on the active plan.
# $Sub / $Setting: a powercfg alias (SUB_SLEEP, STANDBYIDLE) or a GUID.
# Returns $true if the setting exists here (changed, already set, or blocked), $false if it
# is missing/hidden (then nothing is changed and nothing is journaled).
function Set-PowerValueAC {
    param([string]$Sub, [string]$Setting, [string]$Label, [int64]$Value)
    if (-not $Label) { $Label = Get-PowerValueLabel $Setting }
    $scheme = Get-ActivePowerScheme
    if (-not $scheme) { return $false }
    $old = Get-PowerValueAC $scheme.Guid $Sub $Setting
    # Hidden or unsupported here (e.g. Hibernate after without hibernation, no Wi-Fi adapter): leave it alone
    if ($null -eq $old) {
        if ($Script:Preview) { Add-PreviewLine 'no change' "$Label isn't available on this PC" }
        else { Write-Log "POWER $Setting isn't available on this PC, left unchanged" }
        return $false
    }
    $same = ([int64]$old -eq $Value)
    if ($Script:Preview) {
        if ($same) { Add-PreviewLine 'no change' "$Label (plugged in) is already $(Format-PowerValue $Setting $Value)" }
        else       { Add-PreviewLine 'would set' "$Label (plugged in) = $(Format-PowerValue $Setting $Value)   (now: $(Format-PowerValue $Setting $old))" }
        return $true
    }
    if ($same) { return $true }
    powercfg /setacvalueindex $scheme.Guid $Sub $Setting $Value | Out-Null
    if ($LASTEXITCODE -ne 0) {
        $Script:ChangeErrors++
        Write-Log "POWER FAILED $Setting AC = $Value : powercfg exited with $LASTEXITCODE"
        return $true
    }
    # Re-applying the active plan makes the new value take effect now
    powercfg /setactive $scheme.Guid | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Log "POWER $Setting AC was saved but re-applying the plan exited with $LASTEXITCODE" }
    Save-JournalChange (New-PowerValueRecord $scheme.Guid $Sub $Setting $old $Value)
    Write-Log "POWER $Setting AC = $Value (was: $old)"
    return $true
}

# Does the active power plan have the Wi-Fi or the USB power saving setting?
function Test-PowerSavingAvailable {
    $scheme = Get-ActivePowerScheme
    if (-not $scheme) { return $false }
    foreach ($t in @(Get-PowerSavingTargets)) {
        if ($null -ne (Get-PowerValueAC $scheme.Guid $t.Sub $t.Setting)) { return $true }
    }
    return $false
}

# The tweak: works on whatever plan is active (a built-in plan or one of our copies);
# Undo puts each value back on that same plan.
function Invoke-PowerSavingTweak {
    $found = 0
    foreach ($t in @(Get-PowerSavingTargets)) {
        $ok = @(Set-PowerValueAC $t.Sub $t.Setting $t.Label $t.Value)
        if ($ok.Count -and [bool]$ok[-1]) { $found++ }
    }
    if ($found -eq 0) {
        throw (New-Object System.NotSupportedException "This PC's power plan has no Wi-Fi or USB power saving setting.")
    }
}

function Test-PowerSavingTweak {
    $fail = 0
    $check = {
        param([bool]$Ok, [string]$Text)
        Write-TestResult $Ok $Text
        if ($Ok) { return 0 } else { return 1 }
    }
    $wifiSub = '19cbb8fa-5279-450e-9fac-8a3d5fedd0c1'
    $wifiSet = '12bbebe6-58d6-4636-95bb-3217ef867c1a'
    $usbSet  = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'

    # --- 1) old journal entries (no subgroup) still undo in the Sleep subgroup ---
    try {
        $oldStyle = [pscustomobject]@{ Kind = 'PowerValue'; Scheme = $Script:BalancedScheme; Setting = 'STANDBYIDLE'; OldAC = 1800 }
        $fromJson = '{"Kind":"PowerValue","Scheme":"381b4222-f694-41f0-9685-ff5bb260df2e","Setting":"HIBERNATEIDLE","OldAC":0}' | ConvertFrom-Json
        $newStyle = [pscustomobject]@{ Kind = 'PowerValue'; Scheme = $Script:BalancedScheme; Sub = $wifiSub; Setting = $wifiSet; OldAC = 2 }
        $ok = ((Get-PowerValueSub $oldStyle) -eq 'SUB_SLEEP') -and ((Get-PowerValueSub $fromJson) -eq 'SUB_SLEEP')
        $fail += & $check $ok 'Power saving: an old journal entry without a subgroup undoes as SUB_SLEEP'
        $ok = ((Get-PowerValueSub $newStyle) -eq $wifiSub) -and ((Get-PowerValueSub @{ Kind = 'PowerValue'; Sub = 'SUB_SLEEP' }) -eq 'SUB_SLEEP')
        $fail += & $check $ok 'Power saving: a journal entry with a subgroup keeps it'
        foreach ($fn in @('Undo-Change', 'Test-ChangeRestored', 'Test-ChangeStillApplied', 'Get-DriftText')) {
            $src = (Get-Command $fn -ErrorAction Stop).ScriptBlock.ToString()
            $ok = ($src -match 'Get-PowerValueSub \$Change') -and ($src -notmatch '\$Change\.Sub\b')
            $fail += & $check $ok "Power saving: $fn takes the subgroup from the journal entry (SUB_SLEEP if missing)"
        }
        $d1 = Get-ChangeDescription $oldStyle
        $d2 = Get-ChangeDescription $newStyle
        $ok = ($d1 -eq 'set Sleep after (plugged in) back to 30 min') -and ($d2 -eq 'set Wi-Fi power saving (plugged in) back to Medium Power Saving')
        $fail += & $check $ok "Power saving: Undo describes old and new entries in plain words ($d1 / $d2)"
    } catch {
        $fail += & $check $false "Power saving: journal entry checks crashed: $($_.Exception.Message)"
    }

    # --- 2) the Sleep / Hibernate timeouts still write the same values ---
    try {
        $r = New-PowerValueRecord $Script:BalancedScheme 'SUB_SLEEP' 'STANDBYIDLE' ([int64]1800) 0
        $ok = ($null -ne $r) -and ($r.Count -eq 6) -and ($r.Kind -eq 'PowerValue') -and ($r.Scheme -eq $Script:BalancedScheme) -and
              ($r.Sub -eq 'SUB_SLEEP') -and ($r.Setting -eq 'STANDBYIDLE') -and ([int64]$r.OldAC -eq 1800) -and ([int64]$r.NewAC -eq 0)
        $fail += & $check $ok 'Power saving: a Sleep timeout journal entry has the same fields as before'
        $fail += & $check ($null -eq (New-PowerValueRecord $Script:BalancedScheme $wifiSub $wifiSet $null 0)) 'Power saving: a missing setting gives no journal entry'
        $src = (Get-Command Set-PowerTimeoutAC -ErrorAction Stop).ScriptBlock.ToString()
        $fail += & $check ($src -match "Set-PowerValueAC 'SUB_SLEEP' \`$Setting \`$Label \`$Seconds") 'Power saving: Set-PowerTimeoutAC passes SUB_SLEEP, its setting, label and seconds on unchanged'
        $vs = @((Get-Command Set-PowerTimeoutAC).Parameters['Setting'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] } | ForEach-Object { $_.ValidValues })
        $fail += & $check (($vs -contains 'STANDBYIDLE') -and ($vs -contains 'HIBERNATEIDLE') -and $vs.Count -eq 2) 'Power saving: Set-PowerTimeoutAC still only takes STANDBYIDLE / HIBERNATEIDLE'
        $ok = ((Format-PowerValue 'STANDBYIDLE' 0) -eq 'never') -and ((Format-PowerValue 'HIBERNATEIDLE' 1800) -eq '30 min') -and
              ((Format-PowerValue $wifiSet 0) -eq 'Maximum Performance') -and ((Format-PowerValue $usbSet 1) -eq 'Enabled') -and
              ((Format-PowerValue $usbSet $null) -eq 'unknown') -and ((Format-PowerValue $wifiSet 9) -eq '9')
        $fail += & $check $ok 'Power saving: timeouts, Wi-Fi and USB values are shown in plain words'
        foreach ($fn in @('Set-PowerValueAC', 'Invoke-PowerSavingTweak', 'Set-PowerTimeoutAC')) {
            $src = (Get-Command $fn -ErrorAction Stop).ScriptBlock.ToString()
            $fail += & $check ($src -notmatch 'setdcvalueindex') "Power saving: $fn never touches battery (DC) values"
        }
    } catch {
        $fail += & $check $false "Power saving: timeout checks crashed: $($_.Exception.Message)"
    }

    # --- 3) a setting that doesn't exist: skipped, no journal entry, no error (only reads) ---
    $realJournal = $Script:JournalFile
    $realRecord  = $Script:CurrentRecord
    $realPreview = $Script:Preview
    $realErrors  = $Script:ChangeErrors
    $fake = Join-Path $Script:DataDir ("powersavetest_{0}.json" -f [guid]::NewGuid().ToString('N'))
    try {
        $Script:JournalFile = $fake
        $Script:Preview = $false
        $Script:CurrentRecord = [pscustomobject]@{ Title = 'Power saving test'; Date = 'x'; Explorer = $false; Changes = @(); Build = $null }
        $res = @(Set-PowerValueAC ([guid]::NewGuid().ToString()) ([guid]::NewGuid().ToString()) 'Test setting' 0)
        $ok = ($res.Count -ge 1) -and ($res[-1] -eq $false) -and (@($Script:CurrentRecord.Changes | Where-Object { $_ }).Count -eq 0) -and
              (-not (Test-Path -LiteralPath $fake)) -and ($Script:ChangeErrors -eq $realErrors)
        $fail += & $check $ok 'Power saving: a missing power setting is skipped without an error or a journal entry'
    } catch {
        $fail += & $check $false "Power saving: missing setting check crashed: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"
    } finally {
        $Script:JournalFile   = $realJournal
        $Script:CurrentRecord = $realRecord
        $Script:Preview       = $realPreview
        $Script:ChangeErrors  = $realErrors
        Remove-Item -LiteralPath $fake -Force -ErrorAction SilentlyContinue
    }

    # --- 4) the tweak itself ---
    try {
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        if (-not $Script:Tweaks) { Initialize-Tweaks | Out-Null }
        $tw = @($Script:Tweaks | Where-Object { $_.Title -eq 'Stop Windows powering down Wi-Fi and USB while plugged in' }) | Select-Object -First 1
        $fail += & $check ($null -ne $tw) 'Power saving: the tweak exists'
        if ($tw) {
            $ok = ($tw.Cat -eq 'Gaming') -and ($tw.Rec -eq $true) -and ($tw.Show -is [bool]) -and -not $tw.Interactive -and
                  ([string]$tw.Action -match 'Invoke-PowerSavingTweak') -and ([string]$tw.Note -match 'battery')
            $fail += & $check $ok 'Power saving: tweak is in Gaming, recommended, non-interactive, and says battery is unchanged'
        }
        $targets = @(Get-PowerSavingTargets)
        $ok = ($targets.Count -eq 2) -and (@($targets | Where-Object { [int64]$_.Value -ne 0 }).Count -eq 0) -and
              ($targets[0].Setting -eq $wifiSet) -and ($targets[1].Setting -eq $usbSet)
        $fail += & $check $ok 'Power saving: sets Wi-Fi to Maximum Performance and USB selective suspend to Disabled'
        $scheme = Get-ActivePowerScheme
        $have = @()
        if ($scheme) {
            foreach ($t in $targets) {
                $v = Get-PowerValueAC $scheme.Guid $t.Sub $t.Setting
                if ($null -ne $v) { $have += "$($t.Label) = $(Format-PowerValue $t.Setting $v)" } else { $have += "$($t.Label) missing" }
            }
        }
        $avail = [bool](Test-PowerSavingAvailable)
        $ok = ($null -eq $tw) -or ([bool]$tw.Show -eq $avail)
        $fail += & $check $ok "Power saving: shown only when the active plan has a setting (shown: $avail; $($have -join ', '))"
    } catch {
        $fail += & $check $false "Power saving: tweak checks crashed: $($_.Exception.Message)"
    }
    return [int]$fail
}

# ============================================================
# GAMES ON A HARD DISK + BROWSER BACKGROUND APPS
# ============================================================
# Health check: game libraries (Steam, Epic, Xbox) that sit on a hard
# disk (HDD) while the PC has an SSD. Read-only and fast: no folder
# size scans, one storage lookup per drive letter.
# Tweak helper: is Chrome / Brave installed?

# Is this browser installed? Name is 'chrome' or 'brave'. Read-only.
# Looks at App Paths (machine and per-user installs), then the usual install folders.
function Test-BrowserInstalled {
    param([string]$Name)
    $n = ([string]$Name).Trim().ToLowerInvariant()
    $folder = switch ($n) {
        'chrome' { 'Google\Chrome\Application' }
        'brave'  { 'BraveSoftware\Brave-Browser\Application' }
        default  { '' }
    }
    if (-not $folder) { return $false }
    $exe = "$n.exe"
    foreach ($root in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths',
                        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths',
                        'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths')) {
        try {
            $p = ([string](Get-RegValue "$root\$exe" '')).Trim().Trim('"')
            if ($p -and (Test-FileExists $p)) { return $true }
        } catch {}
    }
    foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
        if (-not $base) { continue }
        try { if (Test-FileExists (Join-Path (Join-Path $base $folder) $exe)) { return $true } } catch {}
    }
    return $false
}

# InstallLocation from the text of one Epic Games Launcher .item manifest (JSON), or ''
# (pure function, unit-tested)
function Get-EpicInstallLocation {
    param([string]$JsonText)
    if (-not $JsonText) { return '' }
    try {
        $o = $JsonText | ConvertFrom-Json -ErrorAction Stop
        if ($o -and $o.InstallLocation) {
            $p = ([string]$o.InstallLocation).Trim().Replace('/', '\')
            if ($p.Length -gt 3) { $p = $p.TrimEnd('\') }
            return $p
        }
    } catch {}
    return ''
}

# Drive letter of a path ('D:'), or '' for UNC / relative paths (pure function)
function Get-PathDriveLetter {
    param([string]$Path)
    if (([string]$Path) -match '^([A-Za-z]):') { return ($Matches[1].ToUpperInvariant() + ':') }
    return ''
}

# 'HDD', 'SSD', 'USB' or 'Unknown' from a disk's media type and bus type.
# Accepts the names Get-PhysicalDisk shows or the raw numbers (pure function, unit-tested).
function ConvertTo-GameDriveMediaType {
    param($MediaType, $BusType, $PhysicalBusType)
    $buses = @(([string]$BusType).Trim(), ([string]$PhysicalBusType).Trim())
    foreach ($b in $buses) {
        if ($b -eq 'USB' -or $b -eq '7' -or $b -eq 'SD' -or $b -eq '12' -or $b -eq 'MMC' -or $b -eq '13') { return 'USB' }
        # Storage Spaces, virtual disks (VHD) and iSCSI: the media type says nothing useful
        if ($b -eq 'Spaces' -or $b -eq '16' -or $b -eq 'File Backed Virtual' -or $b -eq '15' -or
            $b -eq 'Virtual' -or $b -eq '14' -or $b -eq 'iSCSI' -or $b -eq '9') { return 'Unknown' }
    }
    $m = ([string]$MediaType).Trim()
    if ($m -eq 'HDD' -or $m -eq '3') { return 'HDD' }
    if ($m -eq 'SSD' -or $m -eq '4' -or $m -eq 'SCM' -or $m -eq '5') { return 'SSD' }
    foreach ($b in $buses) { if ($b -eq 'NVMe' -or $b -eq '17') { return 'SSD' } }
    return 'Unknown'
}

# Media type and free space of one drive letter. $Cache (a hashtable) keeps the
# answer per letter and the Get-PhysicalDisk list, so each is looked up once.
function Get-GameDriveInfo {
    param([string]$Letter, [hashtable]$Cache)
    $L = ([string]$Letter).Trim().TrimEnd('\').TrimEnd(':').ToUpperInvariant()
    if ($L -notmatch '^[A-Z]$') { return $null }
    if ($null -ne $Cache -and $Cache.ContainsKey($L)) { return $Cache[$L] }
    $info = [pscustomobject]@{ Drive = "$($L):"; MediaType = 'Unknown'; FreeGB = 0 }
    try {
        $di = New-Object System.IO.DriveInfo -ArgumentList "$($L):\"
        if ($di.DriveType -eq [System.IO.DriveType]::Fixed -and $di.IsReady) {
            $info.FreeGB = [int][math]::Floor([double]$di.AvailableFreeSpace / 1GB)
            if ($Script:Has.Storage -and (Get-Command Get-Partition -ErrorAction SilentlyContinue) -and (Get-Command Get-Disk -ErrorAction SilentlyContinue)) {
                $disk = Get-Partition -DriveLetter $L -ErrorAction Stop | Get-Disk -ErrorAction Stop | Select-Object -First 1
                if ($disk) {
                    $pds = @()
                    if ($null -ne $Cache -and $Cache.ContainsKey('*pd')) { $pds = @($Cache['*pd']) }
                    else {
                        $pds = @(Get-PhysicalDisk -ErrorAction Stop)
                        if ($null -ne $Cache) { $Cache['*pd'] = $pds }
                    }
                    $pd = @($pds | Where-Object { [string]$_.DeviceId -eq [string]$disk.Number }) | Select-Object -First 1
                    if ($pd) { $info.MediaType = ConvertTo-GameDriveMediaType $pd.MediaType $disk.BusType $pd.BusType }
                    elseif ([string]$disk.BusType -eq 'USB') { $info.MediaType = 'USB' }
                }
            }
        }
    } catch { Write-Log "GAMEDRIVE drive $L lookup failed: $($_.Exception.Message)" }
    if ($null -ne $Cache) { $Cache[$L] = $info }
    return $info
}

# Game library folders on this PC: Steam libraries, Epic games, Xbox app games.
# Each: Source, Path, Drive ('D:'). Only folders that exist (and, for Steam and
# Xbox, hold at least one game folder). Fast: no size scans.
function Get-GameLibraryFolders {
    $list = [System.Collections.Generic.List[object]]::new()
    $seen = @{}
    $cands = [System.Collections.Generic.List[object]]::new()

    # Steam (the same libraries the disk-space scan uses)
    try {
        foreach ($common in @(Get-SteamGameFolders)) {
            $hasGames = $false
            try { $hasGames = @([System.IO.Directory]::GetDirectories($common)).Count -gt 0 } catch {}
            if (-not $hasGames) { continue }
            $root = ([string]$common) -replace '\\steamapps\\common\\?$', ''
            if (-not $root) { $root = $common }
            $cands.Add([pscustomobject]@{ Source = 'Steam'; Path = $root })
        }
    } catch { Write-Log "GAMEDRIVE Steam libraries failed: $($_.Exception.Message)" }

    # Epic Games Launcher: one .item manifest (JSON) per installed game
    try {
        if ($env:ProgramData) {
            $dir = Join-Path $env:ProgramData 'Epic\EpicGamesLauncher\Data\Manifests'
            if ([System.IO.Directory]::Exists($dir)) {
                foreach ($f in @(Get-ChildItem -LiteralPath $dir -Filter '*.item' -File -Force -ErrorAction SilentlyContinue)) {
                    try {
                        $loc = Get-EpicInstallLocation ([System.IO.File]::ReadAllText($f.FullName))
                        if ($loc -and [System.IO.Directory]::Exists($loc)) { $cands.Add([pscustomobject]@{ Source = 'Epic'; Path = $loc }) }
                    } catch {}
                }
            }
        }
    } catch { Write-Log "GAMEDRIVE Epic manifests failed: $($_.Exception.Message)" }

    # Xbox app / Game Pass: X:\XboxGames on any fixed drive
    try {
        foreach ($d in @([System.IO.DriveInfo]::GetDrives())) {
            try {
                if ($d.DriveType -ne [System.IO.DriveType]::Fixed -or -not $d.IsReady) { continue }
                $x = Join-Path $d.Name 'XboxGames'
                if ([System.IO.Directory]::Exists($x) -and @([System.IO.Directory]::GetDirectories($x)).Count -gt 0) {
                    $cands.Add([pscustomobject]@{ Source = 'Xbox'; Path = $x })
                }
            } catch {}
        }
    } catch { Write-Log "GAMEDRIVE Xbox folders failed: $($_.Exception.Message)" }

    foreach ($c in $cands) {
        $drive = Get-PathDriveLetter $c.Path
        if (-not $drive) { continue }
        $key = ([string]$c.Path).TrimEnd('\').ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }
        $seen[$key] = $true
        $list.Add([pscustomobject]@{ Source = $c.Source; Path = $c.Path; Drive = $drive })
    }
    return $list.ToArray()
}

# Advice for game folders on hard disks (pure function, unit-tested).
#   $Libraries : objects with Drive ('D:'), MediaType ('HDD' / 'SSD' / ...), Path, Source
#   $SsdDrives : objects with Drive and FreeGB, one per SSD drive
# One item per hard disk that holds games. WARN only when an SSD has 100 GB or
# more free (so the user can act on it now), otherwise INFO. Nothing for SSDs,
# USB / network / unknown drives, or when there are no game folders.
function Get-GameDriveAdvice {
    param($Libraries, $SsdDrives)
    $items = [System.Collections.Generic.List[object]]::new()
    $order = New-Object System.Collections.Generic.List[string]
    $byDrive = @{}
    foreach ($lib in @($Libraries)) {
        if (-not $lib) { continue }
        if ([string]$lib.MediaType -ne 'HDD') { continue }
        $d = ([string]$lib.Drive).Trim().ToUpperInvariant()
        if ($d -match '^[A-Z]$') { $d = "$($d):" }
        if ($d -notmatch '^[A-Z]:$') { continue }
        if (-not $byDrive.ContainsKey($d)) {
            $byDrive[$d] = [System.Collections.Generic.List[object]]::new()
            $order.Add($d)
        }
        $byDrive[$d].Add($lib)
    }
    if ($order.Count -eq 0) { return $items.ToArray() }

    $best = $null
    foreach ($ssd in @($SsdDrives)) {
        if (-not $ssd -or -not $ssd.Drive) { continue }
        if ($byDrive.ContainsKey(([string]$ssd.Drive).ToUpperInvariant())) { continue }
        if ($null -eq $best -or [double]$ssd.FreeGB -gt [double]$best.FreeGB) { $best = $ssd }
    }

    foreach ($d in $order) {
        $libs = $byDrive[$d].ToArray()
        $paths = New-Object System.Collections.Generic.List[string]
        $sources = @{}
        foreach ($l in $libs) {
            $p = [string]$l.Path
            if ($p -and -not ($paths -contains $p)) { $paths.Add($p) }
            if ($l.Source) { $sources[[string]$l.Source] = $true }
        }
        $shown = @($paths | Select-Object -First 2)
        $pathText = $shown -join ', '
        if ($paths.Count -gt 2) { $pathText += " and $($paths.Count - 2) more" }
        $where = if ($pathText) { "Games on $d ($pathText)" } else { "Games on $d" }

        $hints = New-Object System.Collections.Generic.List[string]
        if ($sources.ContainsKey('Steam')) { $hints.Add('Steam > Settings > Storage > Move') }
        if ($sources.ContainsKey('Xbox'))  { $hints.Add('Xbox app > the game > Manage > Files > Move') }
        if ($sources.ContainsKey('Epic'))  { $hints.Add('Epic: uninstall, then install again on the SSD') }
        if ($hints.Count -eq 0) { $hints.Add('most launchers can move a game to another drive') }

        $text = "$where are on a hard disk. Moving them to an SSD makes them load much faster ($($hints -join '; '))."
        $status = 'INFO'
        if ($best) {
            $free = [int][math]::Floor([double]$best.FreeGB)
            if ($free -ge 100) {
                $status = 'WARN'
                $text += " $($best.Drive) is an SSD with $free GB free."
            } else {
                $text += " $($best.Drive) is an SSD but has only $free GB free."
            }
        }
        $items.Add([pscustomobject]@{ Status = $status; Text = $text })
    }
    return $items.ToArray()
}

# Health items (Status / Text) for games on a hard disk. Read-only, never throws.
# -Libraries lets the self-test pass its own list (Source, Path, Drive).
function Get-GameDriveHealthChecks {
    param($Libraries)
    $items = [System.Collections.Generic.List[object]]::new()
    try {
        if ($PSBoundParameters.ContainsKey('Libraries')) { $libs = @($Libraries | Where-Object { $_ }) }
        else { $libs = @(Get-GameLibraryFolders) }
        if ($libs.Count -eq 0) { return $items.ToArray() }

        $cache = @{}
        $rows = [System.Collections.Generic.List[object]]::new()
        foreach ($lib in $libs) {
            $info = Get-GameDriveInfo ([string]$lib.Drive) $cache
            if (-not $info) { continue }
            $rows.Add([pscustomobject]@{ Source = $lib.Source; Path = $lib.Path; Drive = $info.Drive; MediaType = $info.MediaType })
        }
        if (@($rows | Where-Object { $_.MediaType -eq 'HDD' }).Count -eq 0) { return $items.ToArray() }

        # Only when games are on a hard disk: which fixed drives are SSDs, and how full
        $ssds = [System.Collections.Generic.List[object]]::new()
        foreach ($d in @([System.IO.DriveInfo]::GetDrives())) {
            try {
                if ($d.DriveType -ne [System.IO.DriveType]::Fixed) { continue }
                $info = Get-GameDriveInfo ([string]$d.Name) $cache
                if ($info -and $info.MediaType -eq 'SSD') { $ssds.Add($info) }
            } catch {}
        }
        foreach ($r in @(Get-GameDriveAdvice $rows.ToArray() $ssds.ToArray())) { if ($r) { $items.Add($r) } }
    } catch {
        Write-Log "GAMEDRIVE health check failed: $($_.Exception.Message)"
    }
    return $items.ToArray()
}

# Self-test: advice rules on made-up drives, Epic manifest parsing, the live
# check, and the Chrome / Brave background tweak. Returns the failure count.
function Test-GameDriveCheck {
    $fail = 0
    $check = {
        param([bool]$Ok, [string]$Text)
        Write-TestResult $Ok $Text
        if ($Ok) { return 0 } else { return 1 }
    }
    $mkLib = { param($Drive, $Type, $Path, $Source) [pscustomobject]@{ Drive = $Drive; MediaType = $Type; Path = $Path; Source = $Source } }
    $mkSsd = { param($Drive, $Free) [pscustomobject]@{ Drive = $Drive; MediaType = 'SSD'; FreeGB = $Free } }

    # ---- Advice rules ----
    try {
        $hdd = @(& $mkLib 'D:' 'HDD' 'D:\SteamLibrary' 'Steam')
        $roomy = @(& $mkSsd 'C:' 300)
        $r = @(Get-GameDriveAdvice $hdd $roomy)
        $t = if ($r.Count) { [string]$r[0].Text } else { '' }
        $fail += & $check ($r.Count -eq 1 -and $r[0].Status -eq 'WARN' -and $t -match 'D:\\SteamLibrary' -and $t -match 'C: is an SSD with 300 GB free' -and $t -match 'Steam > Settings > Storage > Move') "Game drive: HDD games + SSD with 300 GB free -> one WARN naming D: and C: ($t)"

        $r = @(Get-GameDriveAdvice $hdd @())
        $fail += & $check ($r.Count -eq 1 -and $r[0].Status -eq 'INFO' -and [string]$r[0].Text -match 'hard disk') 'Game drive: HDD games, no SSD -> one INFO'

        $r = @(Get-GameDriveAdvice $hdd @(& $mkSsd 'C:' 40))
        $fail += & $check ($r.Count -eq 1 -and $r[0].Status -eq 'INFO' -and [string]$r[0].Text -match 'only 40 GB free') 'Game drive: HDD games, SSD with 40 GB free -> INFO'

        $two = @((& $mkLib 'D:' 'HDD' 'D:\SteamLibrary' 'Steam'), (& $mkLib 'D:' 'HDD' 'D:\Epic Games\Fortnite' 'Epic'), (& $mkLib 'E:' 'HDD' 'E:\XboxGames' 'Xbox'))
        $r = @(Get-GameDriveAdvice $two $roomy)
        $fail += & $check ($r.Count -eq 2 -and @($r | Where-Object { $_.Status -eq 'WARN' }).Count -eq 2 -and [string]$r[0].Text -match 'Fortnite' -and [string]$r[1].Text -match 'E:\\XboxGames') 'Game drive: two hard disks -> one item each'

        $r = @(Get-GameDriveAdvice @(& $mkLib 'C:' 'SSD' 'C:\Program Files (x86)\Steam' 'Steam') $roomy)
        $fail += & $check ($r.Count -eq 0) 'Game drive: games on an SSD -> nothing'

        $r = @(Get-GameDriveAdvice @((& $mkLib 'D:' 'Unspecified' 'D:\SteamLibrary' 'Steam'), (& $mkLib 'F:' 'Unknown' 'F:\Games' 'Epic'), (& $mkLib 'G:' 'USB' 'G:\SteamLibrary' 'Steam')) $roomy)
        $fail += & $check ($r.Count -eq 0) 'Game drive: Unspecified / Unknown / USB drives -> nothing'

        $r = @(Get-GameDriveAdvice @() @())
        $fail += & $check ($r.Count -eq 0) 'Game drive: no game folders -> nothing'
        $r = @(Get-GameDriveAdvice $null $null)
        $fail += & $check ($r.Count -eq 0) 'Game drive: $null input -> nothing'
    } catch {
        Write-TestResult $false "Game drive: advice rules threw: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))"
        $fail++
    }

    # ---- Media type mapping ----
    try {
        $mt = @(
            @('HDD', 'SATA', '', 'HDD'), @('SSD', 'NVMe', '', 'SSD'), @('3', '11', '', 'HDD'), @('4', '11', '', 'SSD'),
            @('Unspecified', 'NVMe', '', 'SSD'), @('Unspecified', 'SATA', '', 'Unknown'), @('HDD', 'USB', '', 'USB'),
            @('HDD', 'SATA', 'USB', 'USB'), @('SSD', 'Spaces', '', 'Unknown'), @('0', '8', '', 'Unknown'), @('', '', '', 'Unknown')
        )
        $ok = $true
        foreach ($c in $mt) {
            $got = ConvertTo-GameDriveMediaType $c[0] $c[1] $c[2]
            if ($got -ne $c[3]) { $ok = $false; Write-Host "         media '$($c[0])' bus '$($c[1])'/'$($c[2])' -> '$got' (expected '$($c[3])')" }
        }
        $fail += & $check $ok 'Game drive: media / bus type mapping'
        $ok = ((Get-PathDriveLetter 'd:\Games') -eq 'D:') -and ((Get-PathDriveLetter '\\server\share\Games') -eq '') -and ((Get-PathDriveLetter '') -eq '')
        $fail += & $check $ok 'Game drive: drive letter of a path'
    } catch {
        Write-TestResult $false "Game drive: media type mapping threw: $($_.Exception.Message)"
        $fail++
    }

    # ---- Epic manifest parsing ----
    try {
        $json = '{ "FormatVersion": 0, "DisplayName": "Fortnite", "InstallLocation": "D:\\Epic Games\\Fortnite", "LaunchExecutable": "FortniteGame/Binaries/Win64/FortniteLauncher.exe" }'
        $got = Get-EpicInstallLocation $json
        $fail += & $check ($got -eq 'D:\Epic Games\Fortnite') "Game drive: Epic manifest InstallLocation parsed ('$got')"
        $got = Get-EpicInstallLocation '{ "InstallLocation": "E:/Games/Rocket League/" }'
        $fail += & $check ($got -eq 'E:\Games\Rocket League') "Game drive: Epic forward slashes and trailing slash ('$got')"
        $ok = ((Get-EpicInstallLocation 'not json {') -eq '') -and ((Get-EpicInstallLocation '') -eq '') -and ((Get-EpicInstallLocation '{ "DisplayName": "x" }') -eq '')
        $fail += & $check $ok 'Game drive: broken / empty Epic manifests give no folder'
    } catch {
        Write-TestResult $false "Game drive: Epic parsing threw: $($_.Exception.Message)"
        $fail++
    }

    # ---- Live check: well-formed and fast ----
    try {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $libs = @(Get-GameLibraryFolders)
        $live = @(Get-GameDriveHealthChecks)
        $sw.Stop()
        $ok = $true
        foreach ($l in $libs) { if (-not $l -or -not ([string]$l.Drive -match '^[A-Z]:$') -or -not $l.Path -or -not $l.Source) { $ok = $false } }
        foreach ($h in $live) {
            if (-not $h -or -not (@('OK', 'WARN', 'INFO') -contains [string]$h.Status) -or -not ([string]$h.Text)) { $ok = $false }
        }
        $fail += & $check $ok "Game drive: live check well-formed ($($libs.Count) game folder(s), $($live.Count) item(s))"
        $fail += & $check ($sw.Elapsed.TotalSeconds -lt 15) ("Game drive: live check is fast ({0:N1} s)" -f $sw.Elapsed.TotalSeconds)
        foreach ($h in $live) { Write-Host "         [$($h.Status)] $($h.Text)" }
        $r = @(Get-GameDriveHealthChecks -Libraries @())
        $fail += & $check ($r.Count -eq 0) 'Game drive: empty library list -> nothing'
        $r = @(Get-GameDriveHealthChecks -Libraries @([pscustomobject]@{ Source = 'Steam'; Path = '\\server\games'; Drive = '' }))
        $fail += & $check ($r.Count -eq 0) 'Game drive: network folder -> nothing'
    } catch {
        Write-TestResult $false "Game drive: live check threw: $($_.Exception.Message)"
        $fail++
    }

    # ---- Chrome / Brave background tweak ----
    $title = 'Stop Chrome and Brave running in the background'
    try {
        if (-not $Script:Sys) { $Script:Sys = Get-SystemProfile }
        Initialize-Tweaks | Out-Null
        $all = @($Script:Tweaks)
        $idx = -1; $edgeIdx = -1
        for ($i = 0; $i -lt $all.Count; $i++) {
            if ($all[$i].Title -eq $title) { $idx = $i }
            if ($all[$i].Title -eq 'Stop Edge running in the background') { $edgeIdx = $i }
        }
        $fail += & $check ($idx -ge 0) 'Browser background: tweak is in the tweak list'
        if ($idx -ge 0) {
            $t = $all[$idx]
            $fail += & $check ($edgeIdx -ge 0 -and $idx -eq $edgeIdx + 1 -and $t.Cat -eq $all[$edgeIdx].Cat) 'Browser background: right after the Edge tweak, same category'
            $expected = [bool]((Test-BrowserInstalled 'chrome') -or (Test-BrowserInstalled 'brave'))
            $fail += & $check ($t.Show -is [bool] -and $t.Show -eq $expected) "Browser background: shown only when Chrome or Brave is installed (Show=$($t.Show))"
            $fail += & $check ($t.Rec -eq $false -and -not $t.Interactive -and $t.Action -is [scriptblock]) 'Browser background: not recommended, not interactive'
            $note = [string]$t.Note
            $fail += & $check ($note -match 'Managed by your organization' -and $note -match 'Undo') 'Browser background: note explains the policy message and Undo'
            $act = [string]$t.Action.ToString()
            $ok = ($act -match [regex]::Escape("'HKLM:\SOFTWARE\Policies\Google\Chrome' 'BackgroundModeEnabled' 0")) -and
                  ($act -match [regex]::Escape("'HKLM:\SOFTWARE\Policies\BraveSoftware\Brave' 'BackgroundModeEnabled' 0")) -and
                  ($act -match "Test-BrowserInstalled 'chrome'") -and ($act -match "Test-BrowserInstalled 'brave'") -and
                  ($act -notmatch 'Discord')
            $fail += & $check $ok 'Browser background: sets BackgroundModeEnabled = 0 for Chrome and Brave only'

            # Preview must not throw or write the journal
            $journalBefore = Test-Path -LiteralPath $Script:JournalFile
            $wasPreview = $Script:Preview
            $ok = $true
            try {
                $Script:Preview = $true
                & $t.Action | Out-Null
            } catch { $ok = $false; Write-Host "         preview threw: $($_.Exception.Message)" }
            finally { $Script:Preview = $wasPreview }
            if ((Test-Path -LiteralPath $Script:JournalFile) -ne $journalBefore) { $ok = $false }
            $fail += & $check $ok 'Browser background: preview runs and changes nothing'
        }
        $fail += & $check (-not (Test-BrowserInstalled 'firefox') -and -not (Test-BrowserInstalled '')) 'Browser background: unknown browser names are never "installed"'
    } catch {
        Write-TestResult $false "Browser background: tweak check threw: $($_.Exception.Message)"
        $fail++
    }

    return [int]$fail
}

# ============================================================
# WHY WON'T MY PC SLEEP? (read-only, except devices you pick)
# Shows what keeps the PC awake right now (powercfg /requests), what
# woke it up lately (Power-Troubleshooter events, powercfg /lastwake),
# the wake timers and the devices allowed to wake the PC. powercfg
# output is translated, so it is read by its shape, not its words.
# The only change offered: stop ONE device from waking the PC, through
# the change engine (change Kind 'WakeDevice', undoable, Preview-aware).
# ============================================================

# Request types in the order powercfg /requests always lists them
$Script:PowerRequestTypes = @('DISPLAY', 'SYSTEM', 'AWAYMODE', 'EXECUTION', 'PERFBOOST', 'ACTIVELOCKSCREEN')

# "NONE" in powercfg /devicequery output (it can be translated)
$Script:WakeNoneWords = @('none', 'keine', 'keines', 'aucun', 'aucune', 'ninguno', 'nessuno', 'nenhum', 'geen', 'brak', 'inga', 'ingen', 'yok')

# Runs powercfg with these arguments. Never throws.
# Returns Ok (ran and exited with 0), Exit, Lines, Missing (no powercfg on this PC)
function Invoke-PowerCfgText {
    param([string[]]$Arguments)
    $res = [pscustomobject]@{ Ok = $false; Exit = $null; Lines = @(); Missing = $false }
    if (-not (Get-Command 'powercfg.exe' -CommandType Application -ErrorAction SilentlyContinue)) {
        $res.Missing = $true
        Write-Log "SLEEP powercfg is not on this PC"
        return $res
    }
    $ErrorActionPreference = 'Continue'
    try {
        $out = @(& powercfg.exe @Arguments 2>&1)
        $res.Exit = $LASTEXITCODE
        $lines = New-Object System.Collections.Generic.List[string]
        foreach ($o in $out) {
            $t = ''
            if ($o -is [System.Management.Automation.ErrorRecord]) { $t = [string]$o.Exception.Message } else { $t = [string]$o }
            $lines.Add(($t -replace '[\u200E\u200F]', '').TrimEnd())
        }
        $res.Lines = $lines.ToArray()
        $res.Ok = ($res.Exit -eq 0)
    } catch {
        $res.Lines = @([string]$_.Exception.Message)
    }
    Write-Log ("SLEEP powercfg {0} -> exit {1}" -f (@($Arguments) -join ' '), $res.Exit)
    return $res
}

# A short reason why powercfg gave no answer (its first line, or the exit code)
function Get-PowerCfgErrorText {
    param($Result)
    if ($null -eq $Result) { return 'no answer' }
    if ($Result.Missing) { return 'powercfg is not on this PC' }
    $first = @(@($Result.Lines) | Where-Object { ([string]$_).Trim() } | Select-Object -First 1)
    if ($first.Count -gt 0) {
        $line = ([string]$first[0]).Trim()
        return (Get-Short $line 90)
    }
    if ($null -ne $Result.Exit) { return "powercfg exit code $($Result.Exit)" }
    return 'no answer'
}

# Pure: the program / service / driver name in a powercfg entry.
# "\Device\HarddiskVolume3\...\chrome.exe" -> chrome, "...\svchost.exe (wuauserv)" -> wuauserv,
# "Realtek High Definition Audio (HDAUDIO\FUNC_01&...)" -> Realtek High Definition Audio
function Get-PowerOwnerName {
    param([string]$Kind, [string]$Text)
    $t = ([string]$Text).Trim()
    if (-not $t) { return '' }
    if ($Kind -eq 'Service') {
        if ($t -match '\.exe\s*\(([^()\\]+)\)') { return ([string]$Matches[1]).Trim() }
        if ($t -match '\(([^()\\]+)\)\s*$') { return ([string]$Matches[1]).Trim() }
    }
    if ($t -match '([^\\/]+?)\.exe\b') { return ([string]$Matches[1]).Trim() }
    if ($Kind -eq 'Driver') {
        $d = ($t -replace '\s*\([^()]*\\[^()]*\)\s*$', '').Trim()
        if ($d -match '\\([^\\]+)$') { $d = [string]$Matches[1] }
        if ($d) { return $d.Trim() }
    }
    if ($t -match '\\([^\\]+)$') { return ([string]$Matches[1]).Trim() }
    return $t
}

# Pure: "PROCESS" -> Process, "DRIVER" -> Driver, "SERVICE" -> Service, anything else as is
function ConvertTo-PowerOwnerKind {
    param([string]$Tag)
    $t = ([string]$Tag).Trim()
    if ($t -match '^PROCESS$') { return 'Process' }
    if ($t -match '^DRIVER$')  { return 'Driver' }
    if ($t -match '^SERVICE$') { return 'Service' }
    return $t
}

# Pure: is this line a section header of "powercfg /requests" ("DISPLAY:", "ANZEIGE:"...)?
function Test-PowerRequestHeader {
    param([string]$Line)
    $t = ([string]$Line).Trim()
    return [bool]($t -match '^[^\[\]\\/:.]{1,40}:$')
}

# Pure: did powercfg /requests answer with its sections (and not an error message)?
function Test-PowerRequestsOutput {
    param([string[]]$Lines)
    foreach ($l in @($Lines)) { if (Test-PowerRequestHeader ([string]$l)) { return $true } }
    return $false
}

# Pure: reads "powercfg /requests" output. The headers are translated, so a section is
# any "WORD:" line followed by entries until a blank line; the type comes from the English
# name or else from the position (the order never changes). A line that isn't an entry
# and doesn't belong to one ("None.", "Keine.") means nothing. Returns objects:
# Kind (Process/Driver/Service), Name, Reason, Section (header as shown), Type, Path.
# Callers should wrap the result in @().
function Get-PowerRequestsFromText {
    param([string[]]$Lines)
    $result = [System.Collections.Generic.List[object]]::new()
    $section = $null
    $prev = $null
    $index = -1
    $last = $null
    foreach ($raw in @($Lines)) {
        $t = ([string]$raw).Trim()
        if (-not $t) { $section = $null; $last = $null; continue }
        if ($t -match '^\[([^\]]+)\]\s*(.*)$') {
            $kind = ConvertTo-PowerOwnerKind ([string]$Matches[1])
            $rest = ([string]$Matches[2]).Trim()
            if ($null -eq $section -and $null -ne $prev) { $section = $prev }
            $secName = ''
            $type = ''
            if ($null -ne $section) { $secName = [string]$section.Name; $type = [string]$section.Type }
            $last = [pscustomobject]@{ Kind = $kind; Name = (Get-PowerOwnerName $kind $rest); Reason = ''; Section = $secName; Type = $type; Path = $rest }
            $result.Add($last)
            continue
        }
        $isHeader = (Test-PowerRequestHeader $t) -and
                    ($null -eq $section -or $null -eq $last -or [bool]$last.Reason -or ($t -cmatch '^[\p{Lu}\p{Lo}0-9 _-]+:$'))
        if ($isHeader) {
            $index++
            $name = $t.TrimEnd(':').Trim()
            $type = ''
            $known = @($Script:PowerRequestTypes | Where-Object { $_ -eq $name.ToUpper() })
            if ($known.Count -gt 0) { $type = [string]$known[0] }
            elseif ($index -lt $Script:PowerRequestTypes.Count) { $type = [string]$Script:PowerRequestTypes[$index] }
            $section = [pscustomobject]@{ Name = $name; Type = $type }
            $prev = $section
            $last = $null
            continue
        }
        if ($null -ne $last) {
            if ($last.Reason) { $last.Reason = [string]$last.Reason + ' ' + $t } else { $last.Reason = $t }
        }
        # else: "None." (in any language) or text outside a section - nothing to keep
    }
    return $result.ToArray()
}

# Pure: what a request type means, in plain words
function Get-PowerRequestTypeText {
    param([string]$Type)
    switch ([string]$Type) {
        'DISPLAY'          { return 'keeps the screen on' }
        'SYSTEM'           { return 'keeps the PC from going to sleep' }
        'AWAYMODE'         { return 'keeps the PC in away mode (looks off, keeps working)' }
        'EXECUTION'        { return 'keeps an app running (this also stops sleep)' }
        'PERFBOOST'        { return 'asks for full speed (does not stop sleep)' }
        'ACTIVELOCKSCREEN' { return 'keeps the lock screen showing' }
    }
    return 'asks Windows to stay awake'
}

function Get-PowerKindWord {
    param([string]$Kind)
    switch ([string]$Kind) {
        'Process' { return 'app' }
        'Service' { return 'Windows service' }
        'Driver'  { return 'driver' }
    }
    return ([string]$Kind).ToLower()
}

# Pure: plain-English meaning of one request, or '' if we don't know it
function Get-PowerRequestAdvice {
    param($Request)
    if ($null -eq $Request) { return '' }
    $name = [string]$Request.Name
    $text = "$name $($Request.Path) $($Request.Reason)"
    if ($text -match 'Legacy Kernel Caller') { return 'A driver asked to stay awake - often a TV tuner, capture card or game controller driver. A restart usually clears it.' }
    if ($text -match '\\FileSystem\\srv|srvnet') { return 'Another PC on your network has one of your shared files or folders open.' }
    if ($text -match 'TermService|Remote Desktop|rdpclip|mstsc|AnyDesk|TeamViewer|Parsec') { return 'Someone is connected remotely (Remote Desktop or a remote help app).' }
    if ($text -match 'audio|sound') { return 'Sound is playing (or an app keeps the sound open). A real reason: the PC sleeps when it stops or the app is closed.' }
    if ($text -match 'video') { return 'A video is playing. A real reason: the PC sleeps when it stops.' }
    if ($text -match 'download|BITS|wuauserv|UsoSvc|MoUsoCoreWorker|TiWorker|TrustedInstaller|Windows ?Update|DoSvc') { return 'Something is downloading or installing (often Windows Update). A real reason: the PC sleeps when it is done.' }
    if ($text -match 'steam|EpicGamesLauncher|Battle\.net|EADesktop|GalaxyClient') { return 'A game launcher is downloading or updating a game. A real reason: the PC sleeps when it is done.' }
    if ($name -match '^(chrome|msedge|firefox|opera|brave|vivaldi)$') { return 'A browser tab is playing media or downloading. A real reason: close the tab to let the PC sleep.' }
    if ($text -match 'Spotify|vlc|wmplayer|Music|foobar|iTunes|Kodi|Plex') { return 'A media player is playing. A real reason: pause it to let the PC sleep.' }
    if ($text -match 'Discord|Teams|Zoom|Skype|Slack') { return 'A call or chat app keeps the PC awake (often an open call or its sound).' }
    return ''
}

# Pure: a wake timer / wake source that Windows sets for updates or maintenance (normal)
function Test-WakeTimerNormal {
    param([string]$Text)
    return [bool]([string]$Text -match 'UpdateOrchestrator|Orchestrator|Windows ?Update|wuauserv|UsoSvc|MoUsoCoreWorker|Maintenance|Wartung')
}

# Pure: reads "powercfg /waketimers" output. Each timer starts with a line holding
# "[SERVICE] / [PROCESS] / [DRIVER] ..." and the lines below it are its reason.
# "There are no active wake timers" (in any language) gives nothing.
# Returns objects: Kind, Owner, Text, Reason, Normal. Callers should wrap the result in @().
function Get-WakeTimersFromText {
    param([string[]]$Lines)
    $result = [System.Collections.Generic.List[object]]::new()
    $last = $null
    foreach ($raw in @($Lines)) {
        $t = ([string]$raw).Trim()
        if (-not $t) { $last = $null; continue }
        if ($t -match '\[([A-Za-z]+)\]\s*(.+)$') {
            $kind = ConvertTo-PowerOwnerKind ([string]$Matches[1])
            $rest = ([string]$Matches[2]).Trim()
            $last = [pscustomobject]@{ Kind = $kind; Owner = (Get-PowerOwnerName $kind $rest); Text = $t; Reason = ''; Normal = $false }
            $result.Add($last)
            continue
        }
        if ($null -ne $last) {
            if ($last.Reason) { $last.Reason = [string]$last.Reason + ' ' + $t } else { $last.Reason = $t }
        }
    }
    foreach ($w in $result) { $w.Normal = Test-WakeTimerNormal ("{0} {1} {2}" -f $w.Owner, $w.Text, $w.Reason) }
    return $result.ToArray()
}

# Pure: device names from "powercfg /devicequery ..." (one per line, "NONE" when empty).
# Duplicates are listed once. Callers should wrap the result in @().
function Get-WakeDevicesFromText {
    param([string[]]$Lines)
    $list = New-Object System.Collections.Generic.List[string]
    $raw = @(@($Lines) | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ })
    foreach ($t in $raw) {
        $low = $t.ToLower().TrimEnd('.')
        if ($Script:WakeNoneWords -contains $low) { continue }
        # A lone upper-case word is "NONE" in another language
        if ($raw.Count -eq 1 -and $t -cmatch '^\p{Lu}{2,12}\.?$') { continue }
        if (-not $list.Contains($t)) { $list.Add($t) }
    }
    return $list.ToArray()
}

# The devices in one powercfg device list ('wake_armed' = allowed to wake the PC now,
# 'wake_programmable' = could be allowed). Never throws. Ok = powercfg answered.
function Get-WakeDeviceList {
    param([string]$Query = 'wake_armed')
    $r = Invoke-PowerCfgText @('/devicequery', $Query)
    $names = @()
    if ($r.Ok) { $names = @(Get-WakeDevicesFromText $r.Lines) }
    return [pscustomobject]@{ Ok = [bool]$r.Ok; Names = $names; Lines = @($r.Lines); Missing = [bool]$r.Missing; Result = $r }
}

# Pure: what a wake device is, in plain words ('' if we can't tell)
function Get-WakeDeviceHint {
    param([string]$Name)
    $n = [string]$Name
    if ($n -match 'Keyboard|Tastatur') { return 'keyboard - a key press wakes the PC (handy, usually keep it)' }
    if ($n -match 'Mouse|Maus|Touchpad|Trackpad|Pointing') { return 'mouse - a small bump or a shaking desk can wake the PC' }
    if ($n -match 'Bluetooth') { return 'Bluetooth - a Bluetooth mouse, keyboard or headset can wake the PC' }
    if ($n -match 'Ethernet|Network|Netzwerk|Wi-?Fi|WLAN|Wireless|\bLAN\b|GbE|Killer') { return 'network adapter - network traffic or Wake-on-LAN can wake the PC' }
    if ($n -match 'USB|xHCI|Hub') { return 'USB controller or hub - any device plugged into it can wake the PC' }
    if ($n -match 'HID') { return 'input device (keyboard, mouse, game controller or headset buttons)' }
    return ''
}

# Pure: devices worth a [Caution] before they stop waking the PC (keyboard, network adapter)
function Test-WakeDeviceImportant {
    param([string]$Name)
    return [bool]([string]$Name -match 'Keyboard|Tastatur|Ethernet|Network|Netzwerk|Wi-?Fi|WLAN|Wireless|\bLAN\b|GbE|Killer')
}

# Pure: the wake source of a Power-Troubleshooter event (ID 1). Reads the event data
# (WakeSourceText) from its XML; if that's missing, the last line of the message after
# its ':' (the message is translated, but "Wake Source: ..." is always the last line).
function Get-WakeSourceFromEvent {
    param([string]$Xml, [string]$Message)
    $src = ''
    $owner = ''
    if ($Xml) {
        try {
            $doc = [xml]$Xml
            foreach ($d in @($doc.GetElementsByTagName('Data'))) {
                $n = [string]$d.GetAttribute('Name')
                $v = ([string]$d.InnerText).Trim()
                if ($n -eq 'WakeSourceText' -and $v) { $src = $v }
                elseif ($n -eq 'WakeTimerOwner' -and $v) { $owner = $v }
            }
        } catch {}
    }
    if (-not $src -and $Message) {
        $lines = @(([string]$Message -replace '[\u200E\u200F]', '') -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if ($lines.Count -gt 1) {
            $lastLine = [string]$lines[$lines.Count - 1]
            $i = $lastLine.IndexOf(':')
            if ($i -ge 0) { $src = $lastLine.Substring($i + 1).Trim() }
        }
    }
    if (-not $src -and $owner) { $src = "Timer - $owner" }
    return ([string]$src -replace '[\u200E\u200F]', '').Trim()
}

# Pure: what a wake source means, in plain words ('' if we can't tell)
function Get-WakeSourceAdvice {
    param([string]$Source)
    $s = [string]$Source
    if (-not $s.Trim() -or $s -match '^\s*(Unknown|Unbekannt|Inconnu|Desconocido|Sconosciuto)\s*$') {
        return "Windows doesn't know what woke it - often the lid, a BIOS/UEFI timer or a USB device."
    }
    if ($s -match 'Power Button|Netzschalter|Ein/Aus') { return 'The power button was pressed.' }
    if ($s -match '\bLid\b|Deckel') { return 'The laptop lid was opened.' }
    if (Test-WakeTimerNormal $s) { return 'A Windows Update / maintenance timer - normal. Windows wakes the PC to install updates.' }
    if ($s -match 'Timer|Zeitgeber') { return 'A wake timer set by an app or a scheduled task (see the wake timers below).' }
    if ($s -match 'Keyboard|Tastatur') { return 'The keyboard - a key was pressed.' }
    if ($s -match 'Mouse|Maus|Touchpad|Trackpad|Pointing') { return 'The mouse - even a small bump of the desk can wake the PC.' }
    if ($s -match 'Bluetooth') { return 'A Bluetooth device (mouse, keyboard, headset or controller).' }
    if ($s -match 'Ethernet|Network|Netzwerk|Wi-?Fi|WLAN|Wireless|\bLAN\b|GbE|Killer') { return 'The network adapter - network traffic or Wake-on-LAN.' }
    if ($s -match 'USB|HID|xHCI') { return 'A USB device or hub - usually the mouse or keyboard plugged into it.' }
    if ($s -match 'Fixed Feature|ACPI') { return 'The power button or the lid (Windows reports this as a system event).' }
    return ''
}

# The last wake-ups (newest first) from the System log. Never throws.
# Callers should wrap the result in @().
function Get-RecentWakeEvents {
    param([int]$Days = 7, [int]$Max = 5)
    $list = [System.Collections.Generic.List[object]]::new()
    $events = @()
    try {
        $filter = @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Power-Troubleshooter'; Id = 1; StartTime = (Get-Date).AddDays(-$Days) }
        $events = @(Get-WinEvent -FilterHashtable $filter -MaxEvents $Max -ErrorAction Stop)
    } catch {
        if ([string]$_.FullyQualifiedErrorId -notmatch 'NoMatchingEventsFound') { Write-Log "SLEEP wake events: $($_.Exception.Message)" }
        $events = @()
    }
    foreach ($e in $events) {
        if ($null -eq $e) { continue }
        $xml = ''
        $msg = ''
        try { $xml = [string]$e.ToXml() } catch {}
        try { $msg = [string]$e.Message } catch {}
        $src = ''
        try { $src = Get-WakeSourceFromEvent -Xml $xml -Message $msg } catch {}
        $list.Add([pscustomobject]@{ Time = $e.TimeCreated; Source = $src })
    }
    return $list.ToArray()
}

# ---------------- change engine: Kind 'WakeDevice' ----------------
# Stops one device from waking the PC (powercfg /devicedisablewake). Saved to the undo
# journal as @{ Kind = 'WakeDevice'; Name; OldArmed = $true; NewArmed = $false }.
# Returns 'Changed', 'Unchanged', 'Failed' or 'Preview'.
function Disable-WakeDevice {
    param([string]$Name)
    if (-not $Name) { return 'Unchanged' }
    $armed = Get-WakeDeviceList 'wake_armed'
    $isArmed = $armed.Ok -and (@($armed.Names) -contains $Name)
    if ($Script:Preview) {
        if ($armed.Ok -and -not $isArmed) { Add-PreviewLine 'no change' "$Name already can't wake the PC" }
        else { Add-PreviewLine 'would stop' "$Name from waking the PC" }
        return 'Preview'
    }
    if ($armed.Ok -and -not $isArmed) { Write-Log "WAKE unchanged: $Name is not allowed to wake the PC"; return 'Unchanged' }
    $r = Invoke-PowerCfgText @('/devicedisablewake', $Name)
    if (-not $r.Ok) {
        $Script:ChangeErrors++
        Write-Log ("WAKE FAILED {0} : powercfg exited with {1} {2}" -f $Name, $r.Exit, (@($r.Lines) -join ' '))
        return 'Failed'
    }
    Save-JournalChange @{ Kind = 'WakeDevice'; Name = $Name; OldArmed = $true; NewArmed = $false }
    Write-Log "WAKE $Name can no longer wake the PC"
    return 'Changed'
}

# Undo-Change for 'WakeDevice': lets the device wake the PC again.
# Nothing to do when it already can, or when the device isn't on this PC anymore.
function Undo-WakeDeviceChange {
    param($Change)
    $name = [string]$Change.Name
    if (-not $name -or -not [bool]$Change.OldArmed) { return }
    $armed = Get-WakeDeviceList 'wake_armed'
    if ($armed.Ok -and (@($armed.Names) -contains $name)) { return }
    $prog = Get-WakeDeviceList 'wake_programmable'
    if ($prog.Ok -and -not (@($prog.Names) -contains $name)) {
        Write-Log "UNDO wake device $name is not on this PC anymore (or can't wake it), nothing to restore"
        return
    }
    $r = Invoke-PowerCfgText @('/deviceenablewake', $name)
    if (-not $r.Ok) { throw ("powercfg exited with {0}: {1}" -f $r.Exit, (Get-PowerCfgErrorText $r)) }
}

# Test-ChangeRestored for 'WakeDevice': the device is allowed to wake the PC again
# (or it is gone, so there is nothing to restore)
function Test-WakeDeviceRestored {
    param($Change)
    $name = [string]$Change.Name
    if (-not [bool]$Change.OldArmed) { return $true }
    $armed = Get-WakeDeviceList 'wake_armed'
    if ($armed.Ok -and (@($armed.Names) -contains $name)) { return $true }
    $prog = Get-WakeDeviceList 'wake_programmable'
    if ($prog.Ok -and -not (@($prog.Names) -contains $name)) { return $true }
    return $false
}

# Get-DriftText for 'WakeDevice'
function Get-WakeDeviceDriftText {
    param($Change, [bool]$Back)
    if ($Back) { return "$($Change.Name) can wake the PC again" }
    return "$($Change.Name) still can't wake the PC"
}

# Lets the user pick ONE wake-armed device and stop it from waking the PC (undoable).
# Never asks or changes anything in non-interactive mode.
function Invoke-WakeDeviceFix {
    param([string[]]$Names)
    $list = @(@($Names) | Where-Object { $_ })
    if ($list.Count -eq 0 -or $Script:NonInteractive) { return }
    $valid = @('0')
    for ($i = 1; $i -le $list.Count; $i++) { $valid += [string]$i }
    $c = Read-Choice 'Number of a device that should stop waking the PC, or [0] keep them all:' $valid
    if ($c -eq '0') { return }
    $name = [string]$list[[int]$c - 1]
    $tag = 'CHOICE'
    $note = "The power button still wakes the PC. Undo / restore (main menu) lets it wake the PC again."
    if (Test-WakeDeviceImportant $name) {
        $tag = 'CAUTION'
        $note = "Keyboards and network adapters are often allowed on purpose (wake with a key press, Wake-on-LAN, remote access).`n" + $note
    }
    if ($Script:Preview) { $note += "`nPreview mode: this only shows what would change." }
    if (-not (Ask "Stop '$name' from waking the PC?" $tag $note)) { Skip "Stopping $name from waking the PC"; return }

    $title = "Stop $name from waking the PC"
    if ($Script:Preview) {
        $Script:PreviewLog.Add('')
        $Script:PreviewLog.Add("== $title ==")
    }
    Start-TweakRecord $title $false
    try {
        $res = Disable-WakeDevice $name
        if ($Script:Preview) { Save-PreviewReport; return }
        switch ($res) {
            'Changed' {
                $Script:Applied.Add($title)
                $after = Get-WakeDeviceList 'wake_armed'
                if ($after.Ok -and (@($after.Names) -contains $name)) {
                    Warn "Windows still lists $name - there may be a second device with the same name, or its driver allows waking again."
                } else {
                    Done "$name can no longer wake your PC. Undo / restore lets it wake the PC again."
                }
            }
            'Unchanged' { Info "$name already can't wake the PC - nothing to change." }
            default {
                Warn "Windows didn't accept the change for $name (see the log). Device Manager > the device > Power Management can do it by hand."
                $Script:Failed.Add($title)
            }
        }
    } catch {
        Warn "Couldn't stop $name from waking the PC: $($_.Exception.Message)"
        $Script:Failed.Add($title)
    } finally {
        $Script:CurrentRecord = $null
    }
}

# PC check-up: "Why won't my PC sleep / why did it wake up?"
function Invoke-SleepCheck {
    Section "Why won't my PC sleep / why did it wake up?"
    Info "Reads what Windows knows. Nothing is changed unless you pick a device at the end."

    # ---- 1. What keeps the PC awake right now ----
    Write-Host ""
    Write-Host "   What keeps your PC awake right now" -ForegroundColor White
    $req = Invoke-PowerCfgText @('/requests')
    if ($req.Missing) {
        Info "powercfg isn't available on this PC, so Windows can't be asked."
    } elseif (-not $req.Ok -or -not (Test-PowerRequestsOutput $req.Lines)) {
        Info ("Windows didn't answer this here ({0})." -f (Get-PowerCfgErrorText $req))
    } else {
        $items = @(Get-PowerRequestsFromText $req.Lines)
        $blocking = @($items | Where-Object { $_.Type -ne 'PERFBOOST' })
        if ($blocking.Count -eq 0) {
            Done "Nothing is keeping your PC awake right now - it can sleep normally."
        }
        foreach ($it in $items) {
            $who = [string]$it.Name
            if (-not $who) { $who = [string]$it.Path }
            Write-Host ("   - {0} ({1}) {2}" -f $who, (Get-PowerKindWord $it.Kind), (Get-PowerRequestTypeText $it.Type)) -ForegroundColor Cyan
            if ($it.Reason) { Info "     Windows says: $(Get-Short ([string]$it.Reason) 90)" }
            $adv = Get-PowerRequestAdvice $it
            if ($adv) { Info "     $adv" }
        }
        if ($blocking.Count -gt 0) {
            Info "Music, videos, downloads, calls and updates are real reasons - the PC sleeps again when they stop."
        }
    }

    # ---- 2. What woke the PC up ----
    Write-Host ""
    Write-Host "   What woke your PC up (last 7 days)" -ForegroundColor White
    $wakes = @(Get-RecentWakeEvents -Days 7 -Max 5)
    if ($wakes.Count -gt 0) {
        foreach ($w in $wakes) {
            $when = ''
            try { $when = ([datetime]$w.Time).ToString('yyyy-MM-dd HH:mm') } catch {}
            $src = [string]$w.Source
            if (-not $src) { $src = 'not recorded' }
            Write-Host ("   - {0}  {1}" -f $when, (Get-Short $src 90)) -ForegroundColor Cyan
            $adv = Get-WakeSourceAdvice ([string]$w.Source)
            if ($adv) { Info "     $adv" }
        }
    } else {
        $lw = Invoke-PowerCfgText @('/lastwake')
        $shown = @()
        if ($lw.Ok) { $shown = @(@($lw.Lines) | Where-Object { ([string]$_).Trim() } | Select-Object -First 10) }
        if ($shown.Count -gt 0) {
            Info "No wake-ups were logged in the last 7 days. What Windows remembers about the last one:"
            foreach ($l in $shown) { Write-Host "     $(([string]$l).Trim())" -ForegroundColor Gray }
        } else {
            Info "No wake-ups were logged in the last 7 days."
        }
    }

    # ---- 3. Wake timers ----
    Write-Host ""
    Write-Host "   Wake timers (programs that asked to wake the PC later)" -ForegroundColor White
    $wt = Invoke-PowerCfgText @('/waketimers')
    if ($wt.Missing) {
        Info "powercfg isn't available on this PC."
    } elseif (-not $wt.Ok) {
        Info ("Windows didn't list its wake timers here ({0})." -f (Get-PowerCfgErrorText $wt))
    } else {
        $timers = @(Get-WakeTimersFromText $wt.Lines)
        if ($timers.Count -eq 0) {
            Done "No wake timers are set."
        } else {
            foreach ($tm in $timers) {
                $owner = [string]$tm.Owner
                if (-not $owner) { $owner = Get-PowerKindWord $tm.Kind }
                $label = ''
                if ($tm.Normal) { $label = '  (Windows Update / maintenance - normal)' }
                Write-Host ("   - {0}{1}" -f $owner, $label) -ForegroundColor Cyan
                if ($tm.Reason) { Info "     $(Get-Short ([string]$tm.Reason) 100)" }
            }
            if (@($timers | Where-Object { -not $_.Normal }).Count -gt 0) {
                Info "To stop wake timers: Control Panel > Power Options > Change plan settings > Change advanced power settings > Sleep > Allow wake timers."
            }
        }
    }

    # ---- 4. Devices allowed to wake the PC ----
    Write-Host ""
    Write-Host "   Devices allowed to wake your PC" -ForegroundColor White
    $armed = Get-WakeDeviceList 'wake_armed'
    if ($armed.Missing) {
        Info "powercfg isn't available on this PC."
    } elseif (-not $armed.Ok) {
        Info ("Windows didn't list them here ({0})." -f (Get-PowerCfgErrorText $armed.Result))
    } else {
        $names = @($armed.Names)
        if ($names.Count -eq 0) {
            Done "No device is allowed to wake your PC (the power button still does)."
        } else {
            for ($i = 0; $i -lt $names.Count; $i++) {
                Write-Host ("   {0,3}. {1}" -f ($i + 1), $names[$i]) -ForegroundColor Cyan
                $hint = Get-WakeDeviceHint $names[$i]
                if ($hint) { Info "        $hint" }
            }
            Info "If your PC wakes up by itself, a mouse or network adapter on this list is the usual cause."
            Invoke-WakeDeviceFix $names
        }
    }
}

# Self-test for the sleep check (read-only). Returns the number of failures.
function Test-SleepCheck {
    $fails = 0
    $check = {
        param([string]$Name, [scriptblock]$Block)
        $ok = $false
        try { $ok = [bool](& $Block) } catch { $Name = "$Name ($($_.Exception.Message))" }
        Write-TestResult $ok "Sleep check: $Name"
        if ($ok) { return 0 } else { return 1 }
    }

    # ---- powercfg /requests: English ----
    $en = @(
        'DISPLAY:'
        '[PROCESS] \Device\HarddiskVolume3\Program Files\Google\Chrome\Application\chrome.exe'
        'Video Wake Lock'
        ''
        'SYSTEM:'
        '[DRIVER] Realtek High Definition Audio (HDAUDIO\FUNC_01&VEN_10EC&DEV_0887&SUBSYS_1043872F&REV_1003\4&2b5b6c0&0&0001)'
        'An audio stream is currently in use.'
        '[PROCESS] \Device\HarddiskVolume3\Users\Sam\AppData\Roaming\Spotify\Spotify.exe'
        'Playing audio'
        ''
        'AWAYMODE:'
        'None.'
        ''
        'EXECUTION:'
        '[SERVICE] \Device\HarddiskVolume3\Windows\System32\svchost.exe (wuauserv)'
        'Windows Update is downloading'
        ''
        'PERFBOOST:'
        'None.'
        ''
        'ACTIVELOCKSCREEN:'
        'None.'
        ''
    )
    $r = @(Get-PowerRequestsFromText $en)
    $fails += & $check "English /requests gives 4 entries (got $($r.Count))" { $r.Count -eq 4 }
    $fails += & $check 'English: chrome keeps the screen on (Video Wake Lock)' {
        $r[0].Kind -eq 'Process' -and $r[0].Name -eq 'chrome' -and $r[0].Type -eq 'DISPLAY' -and $r[0].Reason -eq 'Video Wake Lock'
    }
    $fails += & $check "English: audio driver name without its device id ($($r[1].Name))" {
        $r[1].Kind -eq 'Driver' -and $r[1].Name -eq 'Realtek High Definition Audio' -and $r[1].Type -eq 'SYSTEM' -and $r[1].Reason -match 'audio stream'
    }
    $fails += & $check 'English: second entry in the same section (Spotify, Playing audio)' {
        $r[2].Name -eq 'Spotify' -and $r[2].Type -eq 'SYSTEM' -and $r[2].Reason -eq 'Playing audio'
    }
    $fails += & $check 'English: service entry gives the service name (wuauserv, EXECUTION)' {
        $r[3].Kind -eq 'Service' -and $r[3].Name -eq 'wuauserv' -and $r[3].Type -eq 'EXECUTION'
    }
    $fails += & $check 'English: plain-English advice for audio, video and Windows Update' {
        (Get-PowerRequestAdvice $r[2]) -match 'Sound' -and (Get-PowerRequestAdvice $r[0]) -match 'video' -and (Get-PowerRequestAdvice $r[3]) -match 'Windows Update'
    }

    # ---- powercfg /requests: German-like (translated headers, "Keine.") ----
    $de = @(
        'ANZEIGE:'
        'Keine.'
        ''
        'SYSTEM:'
        '[DRIVER] Legacy Kernel Caller'
        ''
        'AWAYMODE:'
        'Keine.'
        ''
        'AUSFUEHRUNG:'
        '[PROCESS] \Device\HarddiskVolume2\Program Files (x86)\Steam\steam.exe'
        'Download wird ausgefuehrt'
        ''
        'PERFBOOST:'
        'Keine.'
        ''
        'ACTIVELOCKSCREEN:'
        'Keine.'
    )
    $g = @(Get-PowerRequestsFromText $de)
    $fails += & $check "German /requests gives 2 entries (got $($g.Count))" { $g.Count -eq 2 }
    $fails += & $check 'German: driver without a reason line (Legacy Kernel Caller, SYSTEM)' {
        $g[0].Kind -eq 'Driver' -and $g[0].Name -eq 'Legacy Kernel Caller' -and $g[0].Type -eq 'SYSTEM' -and -not $g[0].Reason -and
        (Get-PowerRequestAdvice $g[0]) -match 'driver'
    }
    $fails += & $check 'German: translated header found by position (AUSFUEHRUNG = EXECUTION, steam)' {
        $g[1].Name -eq 'steam' -and $g[1].Type -eq 'EXECUTION' -and $g[1].Section -eq 'AUSFUEHRUNG' -and $g[1].Reason -eq 'Download wird ausgefuehrt'
    }
    $none = @('DISPLAY:', 'None.', '', 'SYSTEM:', 'None.', '', 'AWAYMODE:', 'None.', '', 'EXECUTION:', 'None.')
    $fails += & $check 'all "None." gives no entries but counts as an answer' {
        @(Get-PowerRequestsFromText $none).Count -eq 0 -and (Test-PowerRequestsOutput $none)
    }
    $err = @('This request is not supported.')
    $den = @('An attempt was made to perform an operation that requires administrator privileges.', 'Access is denied.')
    $fails += & $check 'error texts (not supported / access denied) give no entries and no answer' {
        @(Get-PowerRequestsFromText $err).Count -eq 0 -and -not (Test-PowerRequestsOutput $err) -and
        @(Get-PowerRequestsFromText $den).Count -eq 0 -and -not (Test-PowerRequestsOutput $den) -and
        @(Get-PowerRequestsFromText $null).Count -eq 0
    }
    $fails += & $check 'request type texts in plain words' {
        (Get-PowerRequestTypeText 'DISPLAY') -match 'screen' -and (Get-PowerRequestTypeText 'PERFBOOST') -match 'does not stop sleep' -and
        (Get-PowerRequestTypeText 'XYZ') -match 'awake'
    }

    # ---- wake timers ----
    $wtText = @(
        'Timer set by [SERVICE] \Device\HarddiskVolume3\Windows\System32\svchost.exe (SystemEventsBroker) expires at 3:45:12 AM on 12/24/2026.'
        "  Reason: Windows will execute 'NT TASK\Microsoft\Windows\UpdateOrchestrator\Universal Orchestrator Start' scheduled task that requested waking the computer."
        ''
        'Timer set by [PROCESS] \Device\HarddiskVolume3\Program Files\Backup Tool\backupagent.exe expires at 2:00:00 AM on 12/25/2026.'
        '  Reason: Nightly backup'
    )
    $tm = @(Get-WakeTimersFromText $wtText)
    $fails += & $check "wake timers: 2 found, Update Orchestrator = normal, backup app = not (got $($tm.Count))" {
        $tm.Count -eq 2 -and $tm[0].Owner -eq 'SystemEventsBroker' -and $tm[0].Normal -and
        $tm[1].Owner -eq 'backupagent' -and -not $tm[1].Normal -and $tm[1].Reason -match 'Nightly backup'
    }
    $fails += & $check 'wake timers: "no active wake timers" text gives none' {
        @(Get-WakeTimersFromText @('There are no active wake timers in the system.')).Count -eq 0 -and
        @(Get-WakeTimersFromText @('Es sind keine aktiven Zeitgeber fuer die Reaktivierung im System vorhanden.')).Count -eq 0
    }

    # ---- wake-armed device lists ----
    $dev = @(Get-WakeDevicesFromText @('HID Keyboard Device', 'HID-compliant mouse', 'HID-compliant mouse', 'Intel(R) Ethernet Connection (7) I219-V', '', '  '))
    $fails += & $check "device list: 3 unique names (got $($dev.Count))" {
        $dev.Count -eq 3 -and $dev[0] -eq 'HID Keyboard Device' -and $dev[2] -eq 'Intel(R) Ethernet Connection (7) I219-V'
    }
    $fails += & $check 'device list: NONE / KEINE / empty give no devices' {
        @(Get-WakeDevicesFromText @('NONE')).Count -eq 0 -and @(Get-WakeDevicesFromText @('KEINE')).Count -eq 0 -and
        @(Get-WakeDevicesFromText @('', '')).Count -eq 0 -and @(Get-WakeDevicesFromText $null).Count -eq 0
    }
    $fails += & $check 'device hints: keyboard, mouse, network; keyboard + network get a caution' {
        (Get-WakeDeviceHint 'HID Keyboard Device') -match 'keyboard' -and (Get-WakeDeviceHint 'HID-compliant mouse') -match 'mouse' -and
        (Get-WakeDeviceHint 'Realtek PCIe GbE Family Controller') -match 'network' -and
        (Test-WakeDeviceImportant 'HID Keyboard Device') -and (Test-WakeDeviceImportant 'Intel(R) Wi-Fi 6 AX201 160MHz') -and
        -not (Test-WakeDeviceImportant 'HID-compliant mouse')
    }

    # ---- wake source from the event ----
    $xml = '<Event xmlns="http://schemas.microsoft.com/win/2004/08/events/event"><System><EventID>1</EventID></System><EventData><Data Name="SleepTime">2026-12-22T22:10:11.1234567Z</Data><Data Name="WakeSourceType">5</Data><Data Name="WakeSourceText">HID-compliant mouse</Data></EventData></Event>'
    $msgEn = "The system has returned from a low power state.`r`n`r`nSleep Time: 2026-12-22T22:10:11Z`r`nWake Time: 2026-12-23T06:00:00Z`r`n`r`nWake Source: Device -USB Root Hub (USB 3.0)"
    $msgDe = "Das System wurde aus einem Energiesparmodus reaktiviert.`r`n`r`nReaktivierungsquelle: Netzschalter"
    $fails += & $check 'wake source read from the event data (HID-compliant mouse)' {
        (Get-WakeSourceFromEvent -Xml $xml -Message $msgEn) -eq 'HID-compliant mouse'
    }
    $fails += & $check 'wake source falls back to the last message line (English + German)' {
        (Get-WakeSourceFromEvent -Xml '' -Message $msgEn) -eq 'Device -USB Root Hub (USB 3.0)' -and
        (Get-WakeSourceFromEvent -Xml '<not xml' -Message $msgDe) -eq 'Netzschalter' -and
        (Get-WakeSourceFromEvent -Xml '' -Message '') -eq ''
    }
    $fails += & $check 'wake source advice: mouse, USB, power button, update timer, unknown' {
        (Get-WakeSourceAdvice 'HID-compliant mouse') -match 'mouse' -and (Get-WakeSourceAdvice 'Device -USB Root Hub (USB 3.0)') -match 'USB' -and
        (Get-WakeSourceAdvice 'Netzschalter') -match 'power button' -and
        (Get-WakeSourceAdvice "Timer - Windows will execute 'NT TASK\Microsoft\Windows\UpdateOrchestrator\Reboot' scheduled task") -match 'normal' -and
        (Get-WakeSourceAdvice 'Unknown') -match "doesn't know" -and (Get-WakeSourceAdvice '') -match "doesn't know"
    }
    $fails += & $check 'owner names: process, service, driver path' {
        (Get-PowerOwnerName 'Process' '\Device\HarddiskVolume3\Users\x\AppData\Local\Discord\app-1.0\Discord.exe') -eq 'Discord' -and
        (Get-PowerOwnerName 'Service' '\Device\HarddiskVolume3\Windows\System32\svchost.exe (AudioSrv)') -eq 'AudioSrv' -and
        (Get-PowerOwnerName 'Driver' '\FileSystem\srvnet') -eq 'srvnet' -and (Get-PowerOwnerName 'Process' '') -eq ''
    }

    # ---- change engine: a made-up WakeDevice record (a device that doesn't exist) ----
    $fakeName = 'Lerxna Sleep Test Device ' + [guid]::NewGuid().ToString('N')
    $fake = [pscustomobject]@{ Kind = 'WakeDevice'; Name = $fakeName; OldArmed = $true; NewArmed = $false; Id = ("WakeDevice|{0}" -f $fakeName).ToLower() }
    $fails += & $check 'WakeDevice: change id and undo description' {
        (Get-ChangeId $fake) -eq $fake.Id -and (Get-ChangeDescription $fake) -eq "let $fakeName wake the PC again"
    }
    $fails += & $check 'WakeDevice: drift texts' {
        (Get-WakeDeviceDriftText $fake $true) -match 'can wake the PC again' -and (Get-WakeDeviceDriftText $fake $false) -match "still can't" -and
        ([string](Get-DriftText $fake)) -match [regex]::Escape($fakeName)
    }
    $fails += & $check 'WakeDevice: Test-ChangeRestored on a missing device does not throw' {
        $v = Test-ChangeRestored $fake
        $v -is [bool]
    }
    # Undo-Change only when Windows can list the wake-capable devices: then the made-up device is
    # not on that list and Undo-Change returns without running powercfg /deviceenablewake.
    $prog = Get-WakeDeviceList 'wake_programmable'
    if ($prog.Ok) {
        $fails += & $check 'WakeDevice: Undo-Change on a missing device does nothing and does not throw' {
            Undo-Change $fake
            $true
        }
    } else {
        Write-TestResult $true "Sleep check: Undo-Change on a made-up device skipped (Windows didn't list wake devices: $(Get-PowerCfgErrorText $prog.Result))"
    }
    # Preview: nothing is run or saved
    $oldPreview = $Script:Preview
    $oldRecord = $Script:CurrentRecord
    $logCount = $Script:PreviewLog.Count
    $journalBefore = @(Get-TweakJournal).Count
    try {
        $Script:Preview = $true
        $Script:CurrentRecord = $null
        $res = $null
        $res = Disable-WakeDevice $fakeName
        $line = ''
        if ($Script:PreviewLog.Count -gt $logCount) { $line = [string]$Script:PreviewLog[$Script:PreviewLog.Count - 1] }
        $okPrev = ($res -eq 'Preview') -and ($line -match [regex]::Escape($fakeName)) -and ($line -match 'would stop|no change')
        $undoFails = Undo-TweakRecord ([pscustomobject]@{ Title = 'Sleep check test'; Explorer = $false; Changes = @($fake) })
        $line2 = ''
        if ($Script:PreviewLog.Count -gt $logCount) { $line2 = [string]$Script:PreviewLog[$Script:PreviewLog.Count - 1] }
        $okPrev = $okPrev -and ($undoFails -eq 0) -and ($line2 -match 'would.*let .* wake the PC again')
        $okPrev = $okPrev -and (@(Get-TweakJournal).Count -eq $journalBefore)
        Write-TestResult $okPrev "Sleep check: Preview of 'stop waking' and its undo change nothing ($line)"
        if (-not $okPrev) { $fails++ }
    } catch {
        Write-TestResult $false "Sleep check: Preview of 'stop waking' threw: $($_.Exception.Message)"
        $fails++
    } finally {
        $Script:Preview = $oldPreview
        $Script:CurrentRecord = $oldRecord
        while ($Script:PreviewLog.Count -gt $logCount) { $Script:PreviewLog.RemoveAt($Script:PreviewLog.Count - 1) }
    }

    # ---- live, read-only ----
    $fails += & $check 'live: powercfg /requests is read without throwing' {
        $q = Invoke-PowerCfgText @('/requests')
        $null = @(Get-PowerRequestsFromText $q.Lines)
        Write-Host ("         (powercfg /requests: exit {0}, {1} entr(ies))" -f $q.Exit, @(Get-PowerRequestsFromText $q.Lines).Count) -ForegroundColor DarkGray
        $true
    }
    $fails += & $check 'live: last wake-ups and wake-armed devices are read without throwing' {
        $null = @(Get-RecentWakeEvents -Days 7 -Max 5)
        $a = Get-WakeDeviceList 'wake_armed'
        Write-Host ("         (wake-armed devices: {0}, powercfg ok: {1})" -f @($a.Names).Count, $a.Ok) -ForegroundColor DarkGray
        $true
    }
    $oldNI = $Script:NonInteractive
    try {
        $Script:NonInteractive = $true
        Invoke-SleepCheck | Out-Null
        Write-TestResult $true 'Sleep check: runs without errors in non-interactive mode (asks and changes nothing)'
    } catch {
        Write-TestResult $false "Sleep check threw: $($_.Exception.Message)"
        $fails++
    } finally {
        $Script:NonInteractive = $oldNI
    }
    return [int]$fails
}

# ============================================================
# SELF-TEST (run by GitHub Actions on a real Windows machine)
#   -SelfTest              : scan + preview every tweak, change nothing
#   -SelfTest -RoundTrip   : also APPLY every tweak, UNDO it, and check
#                            that every setting is back to how it was
# Exit code 0 = passed, 1 = failed
# ============================================================
function Write-TestResult {
    param([bool]$Ok, [string]$Text)
    if ($Ok) { Write-Host "  [PASS] $Text" -ForegroundColor Green }
    else {
        Write-Host "  [FAIL] $Text" -ForegroundColor Red
        if ($env:GITHUB_ACTIONS) { Write-Host "::error::$Text" }
    }
}

function Invoke-SelfTest {
    $failures = 0
    $step = {
        param([string]$Name, [scriptblock]$Block)
        try { & $Block | Out-Null; Write-TestResult $true $Name; return 0 }
        catch {
            Write-TestResult $false ("{0}: {1} (line {2})" -f $Name, $_.Exception.Message, $_.InvocationInfo.ScriptLineNumber)
            return 1
        }
    }
    Write-Host "== Lerxna Optimizer v$($Script:Version) self-test on $([Environment]::OSVersion.VersionString), PowerShell $($PSVersionTable.PSVersion) ==" -ForegroundColor White

    $failures += & $step 'PC scan'           { $Script:Sys = Get-SystemProfile; if (-not $Script:Sys.Build) { throw 'no Windows build detected' } }
    $failures += & $step 'Startup scan'      { $Script:LastScan = @(Get-StartupItems); Write-Host "         found $($Script:LastScan.Count) startup item(s)" }
    $failures += & $step 'PC report + health'{ Show-SystemReport }
    $failures += & $step 'Startup list'      { if ($Script:LastScan.Count) { Show-StartupList $Script:LastScan } }
    $failures += & $step 'Build tweak list'  { Initialize-Tweaks; if (@($Script:Tweaks).Count -lt 30) { throw "only $(@($Script:Tweaks).Count) tweaks" } }

    $visible = @($Script:Tweaks | Where-Object { $null -eq $_.Show -or $_.Show })
    Write-Host "         $($visible.Count) of $(@($Script:Tweaks).Count) tweaks apply to this machine"

    # 1) Preview every tweak - must not throw and must not change anything
    $journalBefore = Test-Path -LiteralPath $Script:JournalFile
    $Script:Preview = $true
    foreach ($t in $visible) {
        $failures += & $step "Preview: $($t.Title)" { & $t.Action | Out-Null }
    }
    $failures += & $step 'Preview: junk cleanup' { Invoke-Cleanup }
    $Script:Preview = $false
    $failures += & $step 'Preview changed nothing' {
        if ((Test-Path -LiteralPath $Script:JournalFile) -ne $journalBefore) { throw 'the undo journal was written during preview' }
    }

    $journalAside = $true
    $hadJournal   = $false
    $moved        = $false
    if ($RoundTrip) {
        Write-Host ""
        Write-Host "== Round trip: apply every tweak, undo it, verify ==" -ForegroundColor White
        # Start with an empty journal so only this test's changes are in it.
        # If the real journal can't be moved aside, skip: the round trip would
        # undo the user's real changes and empty their journal.
        $hadJournal = Test-Path -LiteralPath $Script:JournalFile
        if ($hadJournal) {
            try { Move-Item -LiteralPath $Script:JournalFile -Destination "$($Script:JournalFile).before-selftest" -Force -ErrorAction Stop; $moved = $true }
            catch {
                $journalAside = $false
                Write-TestResult $false "Round trip: skipped: couldn't move the undo journal aside ($($_.Exception.Message))"
                $failures++
            }
        }
    }
    if ($RoundTrip -and $journalAside) {
        # Everything from here to the move-back is in try/finally, so an error in the
        # apply/undo/verify steps can never leave the real journal set aside
        try {
            # Count only what happens during this apply loop
            $Script:Failed.Clear()
            $Script:Skipped.Clear()
            $Script:ChangeErrors = 0
            foreach ($t in @($visible | Where-Object { -not $_.Interactive -and -not $_.NoRoundTrip })) {
                Invoke-Tweak $t
            }
            # Tweaks that threw, and engine writes Windows refused, used to be invisible here
            $failures += & $step 'No tweak failed to apply' {
                if ($Script:Failed.Count) { throw ($Script:Failed -join ', ') }
            }
            $failures += & $step 'No setting was blocked' {
                if ($Script:ChangeErrors -gt 0) {
                    # The engine logs every blocked write as "... FAILED ..."; show them here too
                    foreach ($line in @(Get-Content -LiteralPath $Script:LogFile -ErrorAction SilentlyContinue | Where-Object { $_ -match ' FAILED ' })) {
                        Write-Host "         $line" -ForegroundColor Yellow
                    }
                    throw "$($Script:ChangeErrors) setting(s) could not be changed - see the log: $Script:LogFile"
                }
            }
            # "Not available on this PC" is fine (e.g. a power plan this edition hides) - just report it
            if ($Script:Skipped.Count) {
                Write-Host "         skipped as not available on this machine: $($Script:Skipped -join ', ')" -ForegroundColor DarkGray
            }
            $journal = @(Get-TweakJournal)
            $changeCount = (@($journal | ForEach-Object { @($_.Changes | Where-Object { $_ }) }) | Measure-Object).Count
            Write-Host "         $($journal.Count) tweaks recorded $changeCount change(s)"
            $failures += & $step 'Tweaks recorded changes' { if ($changeCount -lt 20) { throw "only $changeCount changes were recorded" } }

            # Undo everything, newest first
            $undoFails = 0
            $list = @($journal); [array]::Reverse($list)
            foreach ($r in $list) { $undoFails += Undo-TweakRecord $r }
            $failures += & $step 'Undo ran without errors' { if ($undoFails) { throw "$undoFails change(s) failed to undo" } }
            $failures += & $step 'Undo journal emptied' { if (@(Get-TweakJournal).Count) { throw 'journal still has records' } }

            # Every setting must be back to its ORIGINAL value. When two tweaks touched
            # the same setting (e.g. High Performance then Ultimate Performance), only
            # the first change holds the original, so check that one.
            $bad = 0
            $seen = @{}
            foreach ($r in $journal) {
                foreach ($c in @($r.Changes | Where-Object { $_ })) {
                    if ($seen.ContainsKey($c.Id)) { continue }
                    $seen[$c.Id] = $true
                    if (-not (Test-ChangeRestored $c)) {
                        $bad++
                        Write-TestResult $false "Not restored after undo [$($r.Title)]: $(Get-ChangeDescription $c)"
                    }
                }
            }
            if ($bad -eq 0) { Write-TestResult $true "All $changeCount change(s) are back to their original values" }
            $failures += $bad

            # Startup manager round trip on a harmless test entry
            $failures += & $step 'Startup item turn off / on' {
                $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
                $approved = "$($Script:ApprovedHKCU)\Run"
                Write-RegData $run 'LerxnaSelfTest' "`"$env:windir\System32\notepad.exe`"" 'String'
                try {
                    $item = @(Get-StartupItems | Where-Object { $_.Type -eq 'Run' -and $_.ValueName -eq 'LerxnaSelfTest' }) | Select-Object -First 1
                    if (-not $item) { throw 'test entry not found by the scanner' }
                    if (-not $item.Enabled) { throw 'test entry should start enabled' }
                    if (-not (Disable-StartupItem $item)) { throw 'could not turn it off' }
                    if (Get-ApprovedEnabled $approved 'LerxnaSelfTest') { throw 'still enabled after turning off' }
                    if (-not (Enable-StartupItem $item)) { throw 'could not turn it back on' }
                    if (-not (Get-ApprovedEnabled $approved 'LerxnaSelfTest')) { throw 'still disabled after turning on' }
                } finally {
                    Remove-RegData $run 'LerxnaSelfTest'
                    Remove-RegData $approved 'LerxnaSelfTest'
                }
            }
        } finally {
            # Only touch the journal if the real one is safely aside (or there never was one,
            # e.g. a fresh CI machine): undo what this test left in the test journal (nothing
            # after a clean run), then put the real one back or delete the empty test journal
            $aside = "$($Script:JournalFile).before-selftest"
            if ($moved -or -not $hadJournal) {
                $left = @()
                try { $left = @(Get-TweakJournal) } catch { $left = @() }
                [array]::Reverse($left)
                foreach ($r in $left) {
                    try { Undo-TweakRecord $r | Out-Null }
                    catch { Write-Log "Self-test cleanup: undo of $($r.Title) failed: $($_.Exception.Message)" }
                }
                if ($moved) {
                    if (Test-Path -LiteralPath $aside) {
                        try { Move-Item -LiteralPath $aside -Destination $Script:JournalFile -Force -ErrorAction Stop }
                        catch {
                            Write-TestResult $false "Round trip: couldn't put the undo journal back from $aside ($($_.Exception.Message))"
                            $failures++
                        }
                    }
                } else {
                    # There was no real journal, so this one only holds test changes.
                    # Keep it if some could not be undone, so Undo can still remove them.
                    $remaining = 1
                    try { $remaining = @(Get-TweakJournal).Count } catch {}
                    if ($remaining -eq 0) {
                        Remove-Item -LiteralPath $Script:JournalFile -Force -ErrorAction SilentlyContinue
                    } else {
                        Write-TestResult $false "Round trip: $remaining test change(s) could not be undone - they stay in the undo journal"
                        $failures++
                    }
                }
            }
        }
    }

    # Tests that each feature brings with it (each returns its number of failures)
    Write-Host ""
    Write-Host "== Feature tests ==" -ForegroundColor White
    $failures += [int](Test-MemoryIntegrityTweak)
    $failures += [int](Test-SmallFixes)
    $failures += [int](Test-TweakFixes)
    $failures += [int](Test-GpuPreference -RoundTrip:$RoundTrip)
    $failures += [int](Test-HealthChecks)
    $failures += [int](Test-PerfSnapshot)
    $failures += [int](Test-CrashReport)
    $failures += [int](Test-TweakDrift -RoundTrip:$RoundTrip)
    $failures += [int](Test-AppUpdates)
    $failures += [int](Test-SpaceReport -RoundTrip:$RoundTrip)
    $failures += [int](Test-RepairCategory -RoundTrip:$RoundTrip)
    $failures += [int](Test-CheckupMenu)
    $failures += [int](Test-DeviceCheck)
    $failures += [int](Test-DisplayCheck)
    $failures += [int](Test-SupportStatus)
    $failures += [int](Test-RuntimeCheck)
    $failures += [int](Test-SlowNow)
    $failures += [int](Test-NetworkCheck)
    $failures += [int](Test-ThrottleCheck)
    $failures += [int](Test-PowerSavingTweak)
    $failures += [int](Test-GameDriveCheck)
    $failures += [int](Test-SleepCheck)

    Write-Host ""
    if ($failures -eq 0) { Write-Host "SELF-TEST PASSED" -ForegroundColor Green; return 0 }
    Write-Host "SELF-TEST FAILED ($failures problem(s)) - log: $Script:LogFile" -ForegroundColor Red
    return 1
}

# ============================================================
# MAIN
# ============================================================
# Runs a section; if anything unexpected goes wrong it shows the error
# and goes back to the menu instead of closing the window.
function Invoke-Safely {
    param([scriptblock]$Block, [string]$Name)
    try { & $Block }
    catch {
        Write-Host ""
        Warn "$Name ran into a problem: $($_.Exception.Message)"
        Info "Nothing else was changed. Details are in the log: $Script:LogFile"
        Write-Log ("ERROR in {0}: {1} (line {2})" -f $Name, $_.Exception.Message, $_.InvocationInfo.ScriptLineNumber)
    }
}

if ($SelfTest) {
    Write-Log "Lerxna Optimizer v$($Script:Version) self-test started"
    $code = @(Invoke-SelfTest)[-1]
    exit ([int]$code)
}

Show-Banner
Write-Log "Lerxna Optimizer v$($Script:Version) started$(if ($Script:Preview) { ' (preview mode)' })"
Invoke-Safely -Name 'PC scan' -Block {
    $Script:Sys = Get-SystemProfile
    Write-Host "  Scanning startup apps..." -ForegroundColor Gray
    $Script:LastScan = @(Get-StartupItems)
    Show-SystemReport
    Invoke-PerfBaselineIfMissing
}
if (-not $Script:Sys) {
    Stop-WithMessage "Couldn't read basic information about this PC (Windows Management Instrumentation may be broken). Try restarting, then run Lerxna Optimizer again."
}

Write-Host ""
if ($Script:Preview) {
    Write-Host "  PREVIEW MODE: go through anything you like - nothing will be changed." -ForegroundColor Cyan
} else {
    Pink "  You'll be asked before every change. Press Y to apply, N to skip."
    Pink "  Not sure? Pick option 8 (Preview mode) to see exactly what would change first."
    if (Ask "Create a System Restore point before making changes?" 'REC' 'Lets you roll back everything if you don''t like a change.') {
        Invoke-Safely -Name 'Restore point' -Block { New-RestorePoint }
    }
}

$running = $true
while ($running) {
    Section "Main Menu"
    Write-Host "   [1] Full optimization  (tweaks -> startup scan -> junk cleanup)"
    Write-Host "   [2] System tweaks only"
    Write-Host "   [3] Startup & background apps scanner"
    Write-Host "   [4] Clean junk files / repair Windows"
    Write-Host "   [5] Undo / restore"
    Write-Host "   [6] Create a restore point"
    Write-Host "   [7] Show my PC scan again"
    if ($Script:Preview) { Write-Host "   [8] Preview mode: ON  (nothing is being changed - pick 8 to turn it off)" -ForegroundColor Cyan }
    else                 { Write-Host "   [8] Preview mode: OFF (turn on to see what would change without changing anything)" }
    Write-Host "   [9] PC check-up (slow PC, lag, sleep, crashes, disk space, app updates, games)"
    Write-Host "   [0] Finish & exit"
    $choice = Read-Choice "Choose [0-9]:" @('0', '1', '2', '3', '4', '5', '6', '7', '8', '9')

    switch ($choice) {
        '1' {
            Invoke-Safely -Name 'System tweaks'   -Block { Invoke-TweakWizard }
            Invoke-Safely -Name 'Startup scanner' -Block { Invoke-StartupScanner }
            Invoke-Safely -Name 'Junk cleanup'    -Block { Invoke-Cleanup }
            Invoke-Safely -Name 'Summary'         -Block { Complete-Run }
        }
        '2' { Invoke-Safely -Name 'System tweaks'   -Block { Invoke-TweakWizard } }
        '3' { Invoke-Safely -Name 'Startup scanner' -Block { Invoke-StartupScanner } }
        '4' { Invoke-Safely -Name 'Junk cleanup'    -Block { Invoke-Cleanup } }
        '5' { Invoke-Safely -Name 'Undo menu'       -Block { Invoke-UndoMenu } }
        '6' { Invoke-Safely -Name 'Restore point'   -Block { New-RestorePoint } }
        '7' {
            Invoke-Safely -Name 'PC scan' -Block {
                $Script:Sys = Get-SystemProfile
                $Script:LastScan = @(Get-StartupItems)
                Show-SystemReport
                Show-PerfComparison
            }
        }
        '8' {
            if ($Script:Preview) { Save-PreviewReport }
            $Script:Preview = -not $Script:Preview
            if ($Script:Preview) { Done "Preview mode ON - everything will show what it WOULD change, and change nothing." }
            else { Done "Preview mode OFF - changes will be applied again (you'll still be asked first)." }
        }
        '9' { Invoke-Safely -Name 'PC check-up' -Block { Invoke-CheckupMenu } }
        '0' { $running = $false }
    }
}

if (($Script:Applied.Count + $Script:StartupChanges) -ne $Script:SummaryShownAt) {
    Invoke-Safely -Name 'Summary' -Block { Complete-Run }
}

Write-Host ""
Pink  "  =================================================="
Pink  "   Lerxna Optimizer - Complete!"
Pink  "  =================================================="
Write-Host ""
# Keep the window open so the summary can be read (it would close instantly otherwise)
try { Read-Host "  Press Enter to close" | Out-Null } catch {}
