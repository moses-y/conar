# Installs or updates the Tamery CLI: irm https://tamery.app/cli/install.ps1 | iex
# $env:TAMERY_VERSION = '1.2.0' installs that version instead of the latest.

# iex runs this in the caller's session, so the block keeps its variables and preferences out of it.
& {
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  # Windows PowerShell 5.1 may still default to TLS 1.0, which npm refuses.
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

  $version = $env:TAMERY_VERSION
  if (-not $version) {
    try {
      $version = (Invoke-RestMethod -Uri 'https://registry.npmjs.org/-/package/tamery/dist-tags').latest
    } catch {
      throw "Tamery install failed: could not look up the latest version. Check your connection, or set `$env:TAMERY_VERSION. $_"
    }
  }
  # The version lands in the registry URLs: a `..` in it would fetch another package.
  if ($version -notmatch '^\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$') {
    throw "Tamery install failed: $version is not a version number."
  }

  # The OS's own architecture: an x64 PowerShell emulated on ARM reports AMD64 everywhere else.
  $cpu = if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -eq 'Arm64') { 'arm64' } else { 'x64' }
  $package = "@tamery/cli-windows-$cpu"
  $url = "https://registry.npmjs.org/$package"
  $tarball = "$url/-/cli-windows-$cpu-$version.tgz"
  $dir = Join-Path $HOME '.tamery\bin'
  $exe = Join-Path $dir 'tamery.exe'
  # WARN(engine): System32's bsdtar by path, as a GNU tar from Git on PATH reads `C:` as a remote host.
  $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
  if (-not (Test-Path $tar)) {
    throw 'Tamery install failed: Windows 10 1803 or later is needed.'
  }
  # WARN(race): Unique per run, so parallel installs never share files; inside $dir, so the final Move-Item is a rename.
  $unpacked = Join-Path $dir ".install.$([IO.Path]::GetRandomFileName())"
  $archive = Join-Path $unpacked 'package.tgz'
  New-Item -ItemType Directory -Force -Path $unpacked | Out-Null

  try {
    Write-Host "Downloading Tamery CLI $version for windows-$cpu"
    try {
      $integrity = (Invoke-RestMethod -Uri "$url/$version").dist.integrity
      Invoke-WebRequest -UseBasicParsing -Uri $tarball -OutFile $archive
    } catch {
      throw "Tamery install failed: could not download $package@$version. Is $version a released version? $_"
    }

    $expected = if ($integrity -like 'sha512-*') {
      [BitConverter]::ToString([Convert]::FromBase64String($integrity.Substring(7))).Replace('-', '')
    }
    $actual = (Get-FileHash -Algorithm SHA512 -Path $archive).Hash
    if (-not $expected -or $expected -ne $actual) {
      throw "Tamery install failed: the checksum of $package@$version does not match npm's. Nothing was installed."
    }

    & $tar -xzf $archive -C $unpacked package/bin/tamery.exe
    if ($LASTEXITCODE -ne 0) {
      throw "Tamery install failed: could not unpack $package@$version."
    }

    # A running tamery.exe cannot be overwritten, only renamed.
    Remove-Item "$exe.old" -Force -ErrorAction SilentlyContinue
    if (Test-Path $exe) { Move-Item $exe "$exe.old" -Force }
    Move-Item (Join-Path $unpacked 'package\bin\tamery.exe') $exe
  } finally {
    Remove-Item $unpacked -Recurse -Force -ErrorAction SilentlyContinue
  }
  Write-Host "Installed Tamery CLI $version to $exe"

  # Read and written raw: [Environment]::SetEnvironmentVariable would save the user PATH as REG_SZ and break its %VAR% entries.
  $environment = Get-Item 'HKCU:\Environment'
  $userPath = $environment.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
  if (($userPath -split ';') -notcontains $dir) {
    Set-ItemProperty -Path 'HKCU:\Environment' -Name 'Path' -Type ExpandString -Value ((@($userPath, $dir) | Where-Object { $_ }) -join ';')
    # Setting any user variable broadcasts the change, so new terminals see the new PATH.
    [Environment]::SetEnvironmentVariable('TAMERY_INSTALL', '1', 'User')
    [Environment]::SetEnvironmentVariable('TAMERY_INSTALL', $null, 'User')
    $env:Path = "$env:Path;$dir"
    Write-Host "Added $dir to your PATH."
  }

  Write-Host ''
  Write-Host 'Run: tamery machine'
}
