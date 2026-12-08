$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

Set-Location -Path $PSScriptRoot

$MinimumVersionRequired = "3.13"
$VenvDir = ".venv"
$PythonLauncher = "py"
$VenvTries = 0
$VenvMaxTries = 3

function Header($msg)   { Write-Host "[*] $msg" -ForegroundColor Cyan }
function Step($msg)     { Write-Host "[>] $msg" -ForegroundColor Yellow }
function Success($msg)  { Write-Host "[+] $msg" -ForegroundColor Green }
function Info($msg)     { Write-Host "[i] $msg" -ForegroundColor Gray }
function ErrorMsg($msg) { Write-Host "[x] $msg" -ForegroundColor Red }

try {
    Header "Installation process started"

    Step "Checking Python $MinimumVersionRequired`+..."
    $versionOutput = & $PythonLauncher -$MinimumVersionRequired --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        ErrorMsg "Python $MinimumVersionRequired or higher was not found."
        throw
    }
    Write-Host $versionOutput

    Step "Preparing virtual environment..."

    while ($VenvTries -lt $VenvMaxTries) {
        if (-not (Test-Path $VenvDir)) {
            break
        }

        Remove-Item -Recurse -Force $VenvDir -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 100

        if (-not (Test-Path $VenvDir)) {
            break
        }

        $VenvTries++
        if ($VenvTries -gt $VenvMaxTries) {
            ErrorMsg "Could not remove $VenvDir after $VenvMaxTries attempts."
            throw
        }

        Info "$VenvDir is locked. Killing Python processes, attempt $VenvTries of $VenvMaxTries..."
        Get-Process python -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Get-Process pythonw -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Get-Process python3 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Info "Waiting 3 seconds..."
        Start-Sleep -Seconds 3
    }

    Step "Creating virtual environment in $VenvDir..."
    & $PythonLauncher -$MinimumVersionRequired -m venv $VenvDir
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to create virtual environment."
    }

    $VenvPython = Join-Path $VenvDir "Scripts\python.exe"

    Step "Upgrading pip..."
    & $VenvPython -m pip install --upgrade pip wheel setuptools
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to upgrade pip."
    }

    Step "Installing requirements..."
    & $VenvPython -m pip install -r requirements.txt
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install requirements."
    }

    Step "Installing playwright for Chromium..."
    & $VenvPython -m playwright install chromium
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install playwright."
    }

    Success "Installation complete."
    Write-Host ""
    Info "Virtual environment created in: $VenvDir"
    Info "To use the venv, run:"
    Write-Host "    .\.venv\Scripts\python.exe main.py" -ForegroundColor Yellow
    Write-Host "    or" -ForegroundColor Gray
    Write-Host "    .\.venv\Scripts\python.exe worker.py SHEET_ID" -ForegroundColor Yellow
    Write-Host ""
    Info "For debug mode (saves artifacts to debug_artifacts/ folder):"
    Write-Host "    .\.venv\Scripts\python.exe main.py --debug" -ForegroundColor Yellow
    Write-Host "    or" -ForegroundColor Gray
    Write-Host "    .\.venv\Scripts\python.exe worker.py SHEET_ID --debug" -ForegroundColor Yellow
    Write-Host ""
}
catch {
    ErrorMsg "Installation failed: $_"
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

Read-Host "Press Enter to exit"
