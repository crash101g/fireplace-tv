# Plays the Fireplace loop full screen on Windows, forever.
# Usage (PowerShell):
#   powershell -ExecutionPolicy Bypass -File .\play-windows.ps1             # play (Esc or q to quit)
#   powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Mute       # no crackle
#   powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Install    # add "Fireplace" to the Start menu
#   powershell -ExecutionPolicy Bypass -File .\play-windows.ps1 -Uninstall  # remove it again
# Needs a player: winget install VideoLAN.VLC  (or mpv / ffplay on PATH).
param([switch]$Mute, [switch]$Install, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'

$Dir      = Split-Path -Parent $MyInvocation.MyCommand.Path
$Video    = Join-Path $Dir 'Fireplace.mp4'
$Shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'Fireplace.lnk'

function Show-Message([string]$Text) {
    Write-Host $Text
    try {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show($Text, 'Fireplace')
    } catch { }
}

if ($Install) {
    $shell = New-Object -ComObject WScript.Shell
    $lnk = $shell.CreateShortcut($Shortcut)
    $lnk.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $lnk.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$($MyInvocation.MyCommand.Path)`""
    $lnk.WorkingDirectory = $Dir
    $lnk.Description = 'Full-screen looping fireplace'
    $lnk.Save()
    Write-Host "Added 'Fireplace' to the Start menu."
    exit 0
}
if ($Uninstall) {
    Remove-Item -LiteralPath $Shortcut -ErrorAction SilentlyContinue
    Write-Host 'Removed Start menu shortcut.'
    exit 0
}

if (-not (Test-Path -LiteralPath $Video)) {
    Show-Message "No $Video yet. Build it with NO_APK=1 ./build.sh (Git Bash or WSL), or copy Fireplace.mp4 here."
    exit 1
}

# Only one fire at a time: a named mutex, released by Windows when this script ends.
$mutex = New-Object System.Threading.Mutex($false, 'Local\FireplaceTV')
if (-not $mutex.WaitOne(0)) {
    Show-Message 'Fireplace is already running.'
    exit 0
}

# Keep the screen on and the PC awake while the fire plays (ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED).
Add-Type -Namespace Fireplace -Name Power -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
[void][Fireplace.Power]::SetThreadExecutionState([uint32]2147483651)

function Find-Player([string]$Name, [string[]]$Paths) {
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($p in $Paths) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
    return $null
}

$q = "`"$Video`""
$mpv = Find-Player 'mpv.exe' @((Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\mpv.exe'))
$vlcPaths = @($env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ } |
            ForEach-Object { Join-Path $_ 'VideoLAN\VLC\vlc.exe' }
$vlc = Find-Player 'vlc.exe' $vlcPaths
$ffplay = Find-Player 'ffplay.exe' @()

if ($mpv) {
    # The clip ends on the frame it starts with; mpv's file loop replays it seamlessly.
    $exe = $mpv
    $argv = @('--fs', '--loop-file=inf', '--no-osc', '--osd-level=0', '--cursor-autohide=always',
              '--stop-screensaver=yes', '--title=Fireplace')
    if ($Mute) { $argv += '--mute=yes' }
} elseif ($vlc) {
    $exe = $vlc
    $argv = @('--fullscreen', '--loop', '--no-video-title-show', '--qt-minimal-view', '--no-qt-privacy-ask')
    if ($Mute) { $argv += '--no-audio' }
} elseif ($ffplay) {
    $exe = $ffplay
    $argv = @('-fs', '-loop', '0', '-loglevel', 'error', '-window_title', 'Fireplace')
    if ($Mute) { $argv += '-an' }
} else {
    Show-Message 'Install a player first: winget install VideoLAN.VLC'
    exit 1
}

try {
    Start-Process -FilePath $exe -ArgumentList ($argv + $q) -Wait
} finally {
    [void][Fireplace.Power]::SetThreadExecutionState([uint32]2147483648)
    $mutex.ReleaseMutex()
}
