# About Chat

A Flutter chat app connected to the Abot PHP API in `api/`.

## Requirements

- Flutter SDK
- PHP 8.2 or newer
- Google Chrome
- Windows PowerShell

If PHP is not installed, install it with Winget:

```powershell
winget install --id PHP.PHP.8.4 --exact
```

## Run

After cloning the project, open PowerShell in its root folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\run.ps1
```

The bypass applies only to this PowerShell process; it does not change the
machine's execution policy.

The script fetches Flutter packages, starts the PHP API on port `8081`, checks
that the API responds, then launches Flutter in Chrome with the local API URL
configured. Press `Ctrl+C` to stop both processes.

To serve Flutter on a stable local URL instead of opening Chrome directly:

```powershell
powershell -ExecutionPolicy Bypass -File .\run.ps1 -Device web-server
```

Open `http://localhost:8080`. Use `-ApiPort` or `-WebPort` if either port is
already in use.

## API Data

`api/data.json` contains the question patterns and answer variations. The PHP
API chooses the closest matching pattern and returns one of its responses.

## Checks

```powershell
flutter analyze
flutter test
```
 
