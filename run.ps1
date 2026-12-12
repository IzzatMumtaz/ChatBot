param(
  [string]$Device = 'chrome',
  [ValidateRange(1, 65535)]
  [int]$ApiPort = 8081,
  [ValidateRange(1, 65535)]
  [int]$WebPort = 8080
)

$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$flutter = Get-Command flutter -ErrorAction SilentlyContinue
if ($null -eq $flutter) {
  throw 'Flutter was not found. Install the Flutter SDK and add flutter to PATH.'
}

$php = Get-Command php -ErrorAction SilentlyContinue
$phpPath = if ($null -ne $php) { $php.Source }

if ([string]::IsNullOrWhiteSpace($phpPath)) {
  $wingetPackages = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
  $phpPath = Get-ChildItem -Path $wingetPackages -Directory -Filter 'PHP.PHP.*' `
    -ErrorAction SilentlyContinue |
    ForEach-Object { Join-Path $_.FullName 'php.exe' } |
    Where-Object { Test-Path $_ } |
    Select-Object -First 1
}

if ([string]::IsNullOrWhiteSpace($phpPath)) {
  throw 'PHP was not found. Install it with: winget install --id PHP.PHP.8.4 --exact'
}

$apiProcess = $null
$flutterExitCode = 1
Push-Location $projectRoot
try {
  & $flutter.Source pub get
  if ($LASTEXITCODE -ne 0) {
    throw 'flutter pub get failed.'
  }

  $apiDirectory = Join-Path $projectRoot 'api'
  $apiProcess = Start-Process -FilePath $phpPath `
    -ArgumentList @('-S', "127.0.0.1:$ApiPort", '-t', '.') `
    -WorkingDirectory $apiDirectory `
    -PassThru `
    -NoNewWindow

  $apiUrl = "http://127.0.0.1:$ApiPort/index.php"
  $healthUrl = "$apiUrl`?key=qna-st407&input=halo"
  $apiReady = $false

  for ($attempt = 0; $attempt -lt 40; $attempt++) {
    if ($apiProcess.HasExited) {
      throw 'The PHP API server stopped during startup.'
    }

    try {
      $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
      if ($health.message -eq 'OK') {
        $apiReady = $true
        break
      }
    }
    catch {
      Start-Sleep -Milliseconds 250
    }
  }

  if (-not $apiReady) {
    throw "The Abot API did not become ready at $apiUrl."
  }

  Write-Host "Abot API ready: $apiUrl"
  $flutterArgs = @(
    'run',
    '-d',
    $Device,
    "--dart-define=ABOT_API_BASE_URL=$apiUrl"
  )
  if ($Device -eq 'web-server') {
    $flutterArgs += "--web-port=$WebPort"
    Write-Host "Flutter web app: http://localhost:$WebPort"
  }

  Write-Host 'Press Ctrl+C to stop Flutter and the API server.'
  & $flutter.Source @flutterArgs
  $flutterExitCode = $LASTEXITCODE
}
finally {
  if ($null -ne $apiProcess -and -not $apiProcess.HasExited) {
    Stop-Process -Id $apiProcess.Id -Force
  }
  Pop-Location
}

exit $flutterExitCode