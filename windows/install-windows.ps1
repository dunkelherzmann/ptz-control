# Windows PowerShell 5.1 and later. Keep this file ASCII for saved copies.
# Run a saved copy with -Version 1.0.157 to choose a release.
function Install-PTZControl {
    param([string]$Version = '')

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $base = 'https://github.com/dunkelherzmann/ptz-control/releases'
    if ($Version -and $Version -cnotmatch '\Av?[0-9]+\.[0-9]+\.[0-9]+\z') {
        throw 'Use -Version followed by a version such as 1.0.157.'
    }
    $Version = $Version.TrimStart('v')
    $url = if ($Version) { "$base/download/v$Version" } else { "$base/latest/download" }
    $policy = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -Name VerifiedAndReputablePolicyState -ErrorAction SilentlyContinue
    if ($policy.VerifiedAndReputablePolicyState -eq 1) {
        throw 'Smart App Control is on. Windows blocks this unsigned app. Nothing was installed.'
    }

    # Update a machine-wide copy in place. Otherwise keep the per-user location.
    $systemDir = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'PTZ Control'
    $dir = Join-Path $env:LOCALAPPDATA 'Programs\PTZ Control'
    if (Test-Path -LiteralPath "$systemDir\PTZControl.exe") {
        $dir = $systemDir
        $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
        if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
            Write-Host 'Windows will ask for administrator rights to update Program Files.'
            $command = "function Install-PTZControl { $([string]${function:Install-PTZControl}) }; Install-PTZControl -Version '$Version'"
            $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
            $child = Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -EncodedCommand $encoded" -Wait -PassThru
            if ($child.ExitCode) { throw 'Administrator installation failed.' }
            Write-Host "Updated $dir"
            return
        }
    }

    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $exe = Join-Path $dir 'PTZControl.exe'
    $work = Join-Path $dir ([guid]::NewGuid().ToString())
    New-Item -ItemType Directory -Path $work -Force | Out-Null
    try {
        Invoke-WebRequest -UseBasicParsing "$url/SHA256SUMS.txt" -OutFile "$work\sums"
        $packages = @(foreach ($line in Get-Content -LiteralPath "$work\sums") {
            if ($line -cmatch '^([0-9a-fA-F]{64})\s+\*?(PTZ-Control-([0-9]+\.[0-9]+\.[0-9]+)-Windows-x64\.zip)$') {
                if (!$Version -or $Matches[3] -eq $Version) {
                    @{Name=$Matches[2]; Hash=$Matches[1]}
                }
            }
        })
        if ($packages.Count -ne 1) { throw 'Missing or ambiguous Windows package in SHA256SUMS.txt.' }
        $name = $packages[0].Name
        Write-Host "Downloading $name"
        $zip = "$work\app.zip"
        Invoke-WebRequest -UseBasicParsing "$url/$name" -OutFile $zip
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $packages[0].Hash) {
            throw "SHA256 mismatch for $name"
        }
        Write-Host "Verified $name"
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [IO.Compression.ZipFile]::OpenRead($zip)
        $new = "$work\PTZControl.exe"
        try {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry('PTZControl.exe'), $new)
        } finally { $archive.Dispose() }
        $running = @(Get-Process -Name PTZControl -ErrorAction SilentlyContinue | Where-Object {
            $_.SessionId -eq (Get-Process -Id $PID).SessionId -and $_.Path -eq $exe
        })
        foreach ($app in $running) {
            if (!$app.CloseMainWindow() -or !$app.WaitForExit(20000)) {
                throw 'Please close PTZ Control and retry.'
            }
        }
        if (Test-Path -LiteralPath $exe) {
            [IO.File]::Replace($new, $exe, "$work\previous.exe")
        } else {
            [IO.File]::Move($new, $exe)
        }
        # Replace can preserve the previous Zone.Identifier stream.
        Unblock-File -LiteralPath $exe
        Write-Host "Installed $exe"
        if ($running.Count) {
            Start-Process explorer.exe -ArgumentList ('"' + $exe + '"')
            Write-Host 'Requested restart of PTZ Control'
        }
    } finally {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
Install-PTZControl @args
