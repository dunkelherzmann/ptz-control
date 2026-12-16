# Tests PTZ Control for Windows against the mock camera without touching the user's settings or saved logins.
#  1. The core's login vault: tests\vault-smoke.c built with MSVC and run.
#  2. The app (dist\PTZControl.exe) six times, with its own registry key and vault file, never taking focus:
#     run 1 types a login, ticks Save login and connects; run 2 starts with a wrong username and fills the
#     camera fields from the saved login; run 3 aims on the range plane and moves over the still pictures of a camera
#     whose video can't be reached; run 4 plays the camera's live video, aims on the plane over it and turns Show Grid
#     off; run 5 double-clicks a point of an Axis camera's picture before its view is measured, which measures it and
#     moves there; run 6 double-clicks a point of an ONVIF camera like a real one (degrees through a lens, moves that
#     land short, pictures that trail the camera) and checks from the mock's own log that the point ends at the centre.
#     Each run saves pictures in .build\test.
# Usage: windows\scripts\test.ps1   (after windows\scripts\build.ps1)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Out = Join-Path $Root '.build\test'
$Work = Join-Path $Root ('.build\test-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Force -Path $Out, $Work | Out-Null
$Fail = $false
function Check($what, $ok) {
    if ($ok) { Write-Output "ok   $what" } else { Write-Output "FAIL $what"; $script:Fail = $true }
}

# ---- 1. core vault test ------------------------------------------------------------------
# The x64 compiler environment, found the way windows\scripts\build.ps1 finds it.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
cmd /c "`"$(Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat')`" >nul && set" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "env:$($Matches[1])" -Value $Matches[2] }
}
$obj = Join-Path $Work 'obj'
New-Item -ItemType Directory -Force -Path $obj | Out-Null
$flags = @('/nologo', '/O1', '/MT', '/utf-8', '/DUNICODE', '/D_UNICODE', '/DNOMINMAX', '/D_WIN32_WINNT=0x0A00', '/D_CRT_SECURE_NO_WARNINGS', "/I$Root\core\include", "/Fo$obj\")
# The whole core, as test-core.sh builds it, linked with the Windows libraries the app uses.
foreach ($src in (Get-ChildItem "$Root\core\src\*.cpp")) {
    & cl.exe ($flags + @('/std:c++20', '/EHsc', '/c', $src.FullName)) 2>&1 | Where-Object { $_ -match 'error' }
}
& cl.exe ($flags + @('/c', "$Root\tests\vault-smoke.c")) 2>&1 | Where-Object { $_ -match 'error' }
& link.exe /nologo (Get-ChildItem "$obj\*.obj" | ForEach-Object FullName) winhttp.lib ws2_32.lib bcrypt.lib advapi32.lib `
    shell32.lib user32.lib "/OUT:$obj\vault-smoke.exe" 2>&1 | Where-Object { $_ -match 'error' }
Check 'core vault test built' (Test-Path "$obj\vault-smoke.exe")
$vaultDir = Join-Path $Work 'vault'
New-Item -ItemType Directory -Force -Path $vaultDir | Out-Null
if (Test-Path "$obj\vault-smoke.exe") {
    & "$obj\vault-smoke.exe" $vaultDir
    Check 'core vault test' ($LASTEXITCODE -eq 0)
}

# ---- 2. the app -----------------------------------------------------------------------------
$exe = Join-Path $Root 'dist\PTZControl.exe'
# It says the version the repository gives (counted as windows\scripts\build.ps1 does): in its file details, and as a
# whole string in the program, the core's, which About and the log show.
$Base = (Get-Content -Raw (Join-Path $Root 'VERSION')).Trim()
$Patch = 0
$since = $null
try { $since = git -C $Root log -1 --format=%H -- VERSION 2>$null } catch { }
if ($since) { $Patch = [int](git -C $Root rev-list --count "$since..HEAD") }
$Version = "$Base.$Patch"
$details = (Get-Item $exe).VersionInfo
Check "the file details say version $Version" ($details.ProductVersion -eq $Version -and $details.FileVersion -eq $Version)
$bytes = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($exe))
Check "the program carries version $Version" ($bytes.Contains([char]0 + $Version + [char]0))
$Port = 18082
$KeyName = 'Software\PTZControl.Test'
$mockLog = Join-Path $Work 'mock.log'
$stillLog = Join-Path $Work 'mock-still.log'
$realLog = Join-Path $Work 'mock-real.log'
$mock = Start-Process python -ArgumentList @('-u', "`"$Root\tools\mock-camera.py`"", '--port', $Port) -PassThru `
    -WindowStyle Hidden -RedirectStandardOutput $mockLog -RedirectStandardError (Join-Path $Work 'mock.err')
Start-Sleep -Seconds 1
$vault = Join-Path $Work 'logins.vault'
[IO.File]::WriteAllText($vault, "PTZ Control logins 1`nplain`n")

function Settings($user, $port = $Port, $vendor = 0) {  # vendor: 0 ONVIF, 1 Axis
    $key = "HKCU:\$KeyName"
    New-Item -Path $key -Force | Out-Null
    Set-ItemProperty $key Route 0 -Type DWord
    Set-ItemProperty $key Vendor $vendor -Type DWord
    Set-ItemProperty $key CameraHost '127.0.0.1'
    Set-ItemProperty $key CameraPort $port -Type DWord
    Set-ItemProperty $key CameraUser $user
}
# A picture counts only when something was drawn: many colors, not one flat fill.
Add-Type -AssemblyName System.Drawing
function Drawn($path) {
    if (-not (Test-Path $path)) { return $false }
    $image = [System.Drawing.Bitmap]::FromFile($path)
    try {
        $colors = @{}
        for ($x = 0; $x -lt $image.Width; $x += [Math]::Max(1, [int]($image.Width / 40))) {
            for ($y = 0; $y -lt $image.Height; $y += [Math]::Max(1, [int]($image.Height / 40))) { $colors[$image.GetPixel($x, $y).ToArgb()] = 1 }
        }
        return $colors.Count -ge 8
    } finally { $image.Dispose() }
}
function Moves { @(Select-String -Path $mockLog -Pattern '^mock: onvif AbsoluteMove' -ErrorAction SilentlyContinue).Count }
# The master-control skill watches each run when it's installed (PTZ_NO_OBSERVE=1 skips it): a crash, a window that
# stops responding or a change to the real app's settings or saved logins fails the run.
$Observer = Join-Path $HOME '.agents\library\master-control\scripts\observer.py'
$script:Runs = 0
Remove-Item -Recurse -Force (Join-Path $Out 'observer') -ErrorAction SilentlyContinue
function RunApp($vars, $timeout = 90) {
    $saved = @{}
    $all = @{ PTZ_SETTINGS_KEY = $KeyName; PTZ_VAULT_PATH = $vault } + $vars
    foreach ($k in $all.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $all[$k]) }
    $script:Runs++
    if ((Test-Path $Observer) -and -not $env:PTZ_NO_OBSERVE) {
        # Its verdict comes on stderr, which Windows PowerShell turns into errors that 'Stop' would throw.
        $ErrorActionPreference = 'Continue'
        $verdict = @(& python $Observer run --out (Join-Path $Out 'observer') --name "run $script:Runs" --timeout $timeout `
            --allow $Work --allow $Out --guard 'HKCU\Software\PTZControl' --guard "$env:APPDATA\PTZControl" -- $exe 2>&1 | ForEach-Object { "$_" })
        $problems = @($verdict | Where-Object { $_ -like 'observer: PROBLEM*' })
        Check "run $($script:Runs): no crash, hang or change to the real app's data (master-control)" ($problems.Count -eq 0)
        $problems | ForEach-Object { Write-Output "     $_" }
    } else {
        $p = Start-Process $exe -PassThru
        if (-not $p.WaitForExit($timeout * 1000)) { $p.Kill() }
    }
    foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
}

try {
    Settings 'admin'
    $shot = Join-Path $Out 'windows.png'
    Remove-Item $shot -ErrorAction SilentlyContinue
    $menus = Join-Path $Work 'menus.txt'
    RunApp @{ PTZ_PASSWORD = 'secret'; PTZ_SNAPSHOT_PATH = $shot; PTZ_SNAPSHOT_SAVE_LOGIN = '1'; PTZ_SNAPSHOT_LOGIN_NAME = 'cam1'
              PTZ_MENU_REPORT = $menus }
    $outline = @(Get-Content $menus -Encoding UTF8 -ErrorAction SilentlyContinue)
    Check 'Main Menu button' ($outline -contains 'main menu button: yes')
    Check 'Main Menu holds the Mac''s menus in order' ((($outline | Where-Object { $_ -match '^[A-Z]' -and $_ -notmatch ':' }) -join ',') -eq 'PTZ Control,Edit,Camera,View,Window,Help')
    Check 'a Main Menu command acts' ($outline -contains 'menu command acts: theme System -> Green Phosphor')
    Check 'run 1 connected and moved' ((Moves) -ge 1)
    Check 'run 1 saved the camera login' ((Get-Content $vault) -contains "camera`tcam1`tadmin`tsecret")
    Check 'window picture drawn' (Drawn $shot)
    $before = Moves

    Settings 'nobody'
    $logins = Join-Path $Out 'windows-logins.png'
    Remove-Item $logins -ErrorAction SilentlyContinue
    RunApp @{ PTZ_PASSWORD = $null; PTZ_SNAPSHOT_PATH = (Join-Path $Out 'windows-saved-login.png'); PTZ_SNAPSHOT_USE_LOGIN = '1';
              PTZ_SNAPSHOT_LOGINS_PATH = $logins }
    Check 'run 2 connected with the saved login and moved' ((Moves) -gt $before)
    Check 'Manage Logins picture drawn' (Drawn $logins)
    Check 'still one camera login' (@(Get-Content $vault | Where-Object { $_ -like 'camera*' }).Count -eq 1)

    # Run 3: still pictures, from a camera whose video can't be reached. A picture comes on connect, pan 0.45 and tilt
    # 0.3 are aimed at on the range plane over it, the camera moves there, and a new picture comes once it stops.
    $StillPort = 18084
    $stillMock = Start-Process python -ArgumentList @('-u', "`"$Root\tools\mock-camera.py`"", '--port', $StillPort, '--video', 'none') `
        -PassThru -WindowStyle Hidden -RedirectStandardOutput $stillLog -RedirectStandardError (Join-Path $Work 'mock-still.err')
    Start-Sleep -Seconds 1
    Settings 'admin' $StillPort
    $picture = Join-Path $Out 'windows-picture.png'
    $aim = Join-Path $Out 'windows-picture-aim.png'
    $live3 = Join-Path $Work 'live3.txt'
    Remove-Item $picture, $aim -ErrorAction SilentlyContinue
    RunApp @{ PTZ_PASSWORD = 'secret'; PTZ_SNAPSHOT_PICTURE = '1'; PTZ_SNAPSHOT_PATH = $picture; PTZ_SNAPSHOT_AIM_PATH = $aim
              PTZ_SNAPSHOT_MOVING_PATH = (Join-Path $Out 'windows-picture-moving.png'); PTZ_SNAPSHOT_LIVE_PATH = $live3 }
    $pictures = @(Select-String -Path $stillLog -Pattern '^mock: picture' -ErrorAction SilentlyContinue).Count
    Check 'run 3 took a picture, then a new one after the move' ($pictures -ge 2)
    Check 'run 3 moved to the pan and tilt aimed at on the range plane' `
        (@(Select-String -Path $stillLog -Pattern '^mock: onvif absolute move to pan=0\.4500 tilt=0\.3000' -ErrorAction SilentlyContinue).Count -ge 1)
    Check 'run 3 fell back to still pictures' ((Test-Path $live3) -and ((Get-Content -Raw -Encoding UTF8 $live3) -ceq 'no live view'))
    Check 'camera-picture pictures drawn' ((Drawn $picture) -and (Drawn $aim))

    # Run 4: the live view. The camera's H.264 video plays under the range plane, and aiming on it moves the camera.
    # Show Grid is turned off first (the window picture shows the plane without its grid), and stays off for the next
    # launch.
    Settings 'admin'
    $live = Join-Path $Out 'windows-live.png'
    $live4 = Join-Path $Work 'live4.txt'
    Remove-Item $live -ErrorAction SilentlyContinue
    $before = Moves
    RunApp @{ PTZ_PASSWORD = 'secret'; PTZ_SNAPSHOT_PICTURE = '1'; PTZ_SNAPSHOT_PATH = $live; PTZ_SNAPSHOT_AIM_PATH = $null
              PTZ_SNAPSHOT_MOVING_PATH = $null; PTZ_SNAPSHOT_LIVE_PATH = $live4; PTZ_SNAPSHOT_HIDE_GRID = '1' }
    $plate = if (Test-Path $live4) { Get-Content -Raw -Encoding UTF8 $live4 } else { '' }
    Check "run 4 played the camera's video ($plate)" ($plate -ceq "H.264 $([char]0xb7) 320 $([char]0xd7) 180")
    Check 'run 4 started the video over RTSP' (@(Select-String -Path $mockLog -Pattern '^mock: rtsp play' -ErrorAction SilentlyContinue).Count -ge 1)
    Check 'run 4 aimed on the range plane over the video' ((Moves) -gt $before)
    Check 'Show Grid off is remembered' ((Get-ItemProperty "HKCU:\$KeyName" -Name ShowGrid -ErrorAction SilentlyContinue).ShowGrid -eq 0)
    Check 'live view picture drawn' (Drawn $live)

    # Run 5: an Axis camera whose view isn't measured yet. Double-clicking a point of its picture (half way to the right
    # edge, a quarter of the way to the bottom) measures the view, then moves so that point comes to the centre: the
    # mock draws a 60 x 35 degree view through a lens, so that point is pan 16.10, tilt -4.46 from pan 0, tilt 0.
    Settings 'admin' $StillPort 1
    Set-ItemProperty "HKCU:\$KeyName" ShowGrid 1 -Type DWord
    $measured = Join-Path $Out 'windows-measured.png'
    Remove-Item $measured -ErrorAction SilentlyContinue
    RunApp @{ PTZ_PASSWORD = 'secret'; PTZ_SNAPSHOT_PICTURE = '1'; PTZ_SNAPSHOT_PATH = $measured; PTZ_SNAPSHOT_LIVE_PATH = $null
              PTZ_SNAPSHOT_HIDE_GRID = $null; PTZ_SNAPSHOT_MEASURE_AT = '0.5,-0.25'; PTZ_SNAPSHOT_WAIT = '45' }
    $last = @(Select-String -Path $stillLog -Pattern '^mock: axis absolute move' -ErrorAction SilentlyContinue | ForEach-Object Line) |
        Select-Object -Last 1
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $pan = if ($last -match 'pan=(-?[\d.]+)') { [double]::Parse($Matches[1], $inv) } else { $null }
    $tilt = if ($last -match 'tilt=(-?[\d.]+)') { [double]::Parse($Matches[1], $inv) } else { $null }
    $moved = $null -ne $pan -and $null -ne $tilt -and $pan -gt 15.7 -and $pan -lt 16.5 -and $tilt -lt -4.3 -and $tilt -gt -4.65
    Check "run 5 measured the view and moved to the point double-clicked ($last)" $moved
    $views = (Get-ItemProperty "HKCU:\$KeyName" -Name "Views axis 127.0.0.1:$StillPort" -ErrorAction SilentlyContinue)."Views axis 127.0.0.1:$StillPort"
    Check 'run 5 remembered the measured view for this camera' ([bool]$views)
    Check 'measured-view picture drawn' (Drawn $measured)

    # Run 6: an ONVIF camera like a real one (its units are degrees seen through a lens, each move lands 2% short, and
    # its pictures trail it by a second). Double-clicking a point measures the view, moves there, then corrects from the
    # pictures until the point is at the centre. The mock logs where each picture really points: the last must show
    # what the picture before the move showed at that point (0.6 of the way to the right edge, 0.4 to the bottom;
    # 60 x 35 degrees), within 0.2 degrees.
    $RealPort = 18085
    $realMock = Start-Process python -ArgumentList @('-u', "`"$Root\tools\mock-camera.py`"", '--port', $RealPort, '--video', 'none',
        '--onvif-real', '--picture-lag', '1') -PassThru -WindowStyle Hidden -RedirectStandardOutput $realLog `
        -RedirectStandardError (Join-Path $Work 'mock-real.err')
    Start-Sleep -Seconds 1
    Settings 'admin' $RealPort
    $corrected = Join-Path $Out 'windows-corrected.png'
    Remove-Item $corrected -ErrorAction SilentlyContinue
    RunApp @{ PTZ_PASSWORD = 'secret'; PTZ_SNAPSHOT_PICTURE = '1'; PTZ_SNAPSHOT_PATH = $corrected; PTZ_SNAPSHOT_LIVE_PATH = $null
              PTZ_SNAPSHOT_MEASURE_AT = '0.6,-0.4'; PTZ_SNAPSHOT_WAIT = '90' } 150
    Stop-Process -Id $realMock.Id -ErrorAction SilentlyContinue
    $realMock = $null
    # The mock's truth before the double-click's move, and after it; each later move is a correction.
    $click = $false; $moves = 0; $tp = 0.0; $tt = 0.0; $sp = 0.0; $st = 0.0; $ep = 0.0; $et = 0.0
    foreach ($line in (Get-Content $realLog -ErrorAction SilentlyContinue)) {
        if ($line -match '^mock: onvif truth pan=(-?[\d.]+) tilt=(-?[\d.]+)') {
            $tp = [double]::Parse($Matches[1], $inv); $tt = [double]::Parse($Matches[2], $inv)
            if ($click) { $ep = $tp; $et = $tt }
        } elseif ($line -match '^mock: onvif absolute move to pan=(-?[\d.]+) tilt=(-?[\d.]+)') {
            if (-not $click -and [double]::Parse($Matches[1], $inv) -ne 0 -and [double]::Parse($Matches[2], $inv) -ne 0) {
                $click = $true; $sp = $tp; $st = $tt
            } elseif ($click) { $moves++ }
        }
    }
    $r = [Math]::PI / 180; $p = $sp * $r; $t = $st * $r
    $tx = 0.6 * [Math]::Tan(30 * $r); $ty = -0.4 * [Math]::Tan(30 * $r) * 270 / 480
    $fx = [Math]::Cos($t) * [Math]::Sin($p); $fy = [Math]::Cos($t) * [Math]::Cos($p); $fz = [Math]::Sin($t)
    $x = $fx + $tx * [Math]::Cos($p) - $ty * [Math]::Sin($t) * [Math]::Sin($p)
    $y = $fy - $tx * [Math]::Sin($p) - $ty * [Math]::Sin($t) * [Math]::Cos($p)
    $z = $fz + $ty * [Math]::Cos($t)
    $wp = [Math]::Atan2($x, $y) / $r; $wt = [Math]::Atan2($z, [Math]::Sqrt($x * $x + $y * $y)) / $r
    $landed = [string]::Format($inv, '{0} corrections; pan {1:F3} want {2:F3}, tilt {3:F3} want {4:F3}', $moves, $ep, $wp, $et, $wt)
    Check "run 6 corrected the move until the double-clicked point was at the centre ($landed)" `
        ($click -and $moves -ge 1 -and [Math]::Pow($ep - $wp, 2) -lt 0.04 -and [Math]::Pow($et - $wt, 2) -lt 0.04)
    Check 'corrected-move picture drawn' (Drawn $corrected)
} finally {
    Stop-Process -Id $mock.Id -ErrorAction SilentlyContinue
    if ($stillMock) { Stop-Process -Id $stillMock.Id -ErrorAction SilentlyContinue }
    if ($realMock) { Stop-Process -Id $realMock.Id -ErrorAction SilentlyContinue }
    Remove-Item -Path "HKCU:\$KeyName" -Recurse -ErrorAction SilentlyContinue
}

if ($Fail) {
    Get-Content $mockLog, $stillLog, $realLog -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $Work -ErrorAction SilentlyContinue
    exit 1
}
Remove-Item -Recurse -Force $Work -ErrorAction SilentlyContinue
Write-Output "PASS PTZ Control for Windows (test copy): pictures in $Out"
