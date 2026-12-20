# Installs munshiji into %LOCALAPPDATA%\Programs\munshiji and adds that folder to your user PATH.
# Works in Windows PowerShell 5.1. No admin needed.
#   MUNSHIJI_VERSION   release tag to install (default: the latest release)
#   MUNSHIJI_BASE_URL  where releases live (default: GitHub)
# Wrapped in a script block: `irm | iex` runs in your session, and nothing here should leak into it.
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'   # progress bars make downloads very slow in 5.1
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

    $base = 'https://github.com/schadokar/munshiji-releases/releases'
    if ($env:MUNSHIJI_BASE_URL) { $base = $env:MUNSHIJI_BASE_URL }
    $dir = Join-Path $env:LOCALAPPDATA 'Programs\munshiji'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('munshiji-' + [Guid]::NewGuid().ToString('N'))

    try {
        if (-not [Environment]::Is64BitOperatingSystem) { throw 'munshiji supports 64-bit Windows only.' }

        $ver = $env:MUNSHIJI_VERSION
        if (-not $ver) {
            # The latest release redirects to .../releases/tag/<version>.
            try {
                $req = [Net.HttpWebRequest]::Create("$base/latest")
                $req.AllowAutoRedirect = $false
                $resp = $req.GetResponse()
                $ver = ([string]$resp.Headers['Location']).Split('/')[-1]
                $resp.Close()
            } catch { $ver = $null }
            if ($ver -notlike 'v*') { throw 'Could not find the latest version. Set MUNSHIJI_VERSION (for example v1.0.0).' }
        }

        $arch = 'amd64'
        if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { $arch = 'arm64' }
        $name = "munshiji_${ver}_windows_${arch}.zip"
        New-Item -ItemType Directory -Path $tmp | Out-Null
        Write-Host "Downloading munshiji $ver (windows_${arch})"
        Invoke-WebRequest -UseBasicParsing -Uri "$base/download/$ver/$name" -OutFile "$tmp\$name"
        Invoke-WebRequest -UseBasicParsing -Uri "$base/download/$ver/checksums.txt" -OutFile "$tmp\checksums.txt"

        $line = Get-Content "$tmp\checksums.txt" | Where-Object { $_.EndsWith(" $name") } | Select-Object -First 1
        if (-not $line) { throw "No checksum listed for $name." }
        $want = ($line -split '\s+')[0]
        $got = (Get-FileHash -Algorithm SHA256 "$tmp\$name").Hash
        if ($got -ne $want) { throw "Checksum mismatch for $name; nothing installed." }

        Expand-Archive -Path "$tmp\$name" -DestinationPath $tmp
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        $exe = Join-Path $dir 'munshiji.exe'
        $new = "$exe.new"
        Copy-Item "$tmp\munshiji_${ver}_windows_${arch}\munshiji.exe" $new -Force
        try {
            Move-Item $new $exe -Force
        } catch {
            throw 'Could not replace munshiji.exe: close munshiji and re-run.'
        } finally {
            Remove-Item $new -Force -ErrorAction SilentlyContinue
        }

        # Add the folder to the user PATH once.
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        if (-not $userPath) { $userPath = '' }
        if (($userPath -split ';') -notcontains $dir) {
            [Environment]::SetEnvironmentVariable('Path', (($userPath.TrimEnd(';') + ';' + $dir).TrimStart(';')), 'User')
            Write-Host "Added $dir to your PATH. Open a new terminal to use it."
        }

        Write-Host ("Installed " + (& $exe version | Select-Object -First 1))
        Write-Host "  at $exe"
        Write-Host 'Run: munshiji'
    } finally {
        if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
