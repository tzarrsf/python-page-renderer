@echo off
setlocal EnableExtensions EnableDelayedExpansion

cd /d "%~dp0"

set "MINIMUM_VERSION_REQUIRED=3.13"

call :header "Installation process started"

rem ===== BEGIN UNIFIED PYTHON CHECK + VENV (keep identical across all INSTALL scripts) =====
set "PY=py -%MINIMUM_VERSION_REQUIRED%"
set "VENV_DIR=.venv"
set "VENV_TRIES=0"
set "VENV_MAX_TRIES=3"

echo [^>] Checking Python %MINIMUM_VERSION_REQUIRED%+...
%PY% -c "import sys; sys.exit(0 if sys.version_info >= (%MINIMUM_VERSION_REQUIRED:.=,%) else 1)" >nul 2>&1
if errorlevel 1 (
    echo [x] Python %MINIMUM_VERSION_REQUIRED% or higher was not found.
    goto :fail
)
%PY% --version

echo [^>] Preparing virtual environment...
:venv_remove
if not exist "%VENV_DIR%" goto :venv_create
rd /s /q "%VENV_DIR%" >nul 2>&1
if not exist "%VENV_DIR%" goto :venv_create
set /a VENV_TRIES+=1
if %VENV_TRIES% GTR %VENV_MAX_TRIES% (
    echo [x] Could not remove %VENV_DIR% after %VENV_MAX_TRIES% attempts.
    goto :fail
)
echo [i] %VENV_DIR% is locked. Killing Python processes, attempt %VENV_TRIES% of %VENV_MAX_TRIES%...
taskkill /f /im python.exe >nul 2>&1
taskkill /f /im pythonw.exe >nul 2>&1
taskkill /f /im python3.exe >nul 2>&1
echo [i] Waiting 3 seconds...
timeout /t 3 /nobreak >nul
goto :venv_remove

:venv_create
echo [^>] Creating virtual environment in %VENV_DIR%...
%PY% -m venv "%VENV_DIR%"
if errorlevel 1 goto :fail
rem ===== END UNIFIED PYTHON CHECK + VENV =====

set "VENV_PY=%VENV_DIR%\Scripts\python.exe"

:: --- Install ---
call :step "Upgrading pip..."
"%VENV_PY%" -m pip install --upgrade pip wheel setuptools
if errorlevel 1 goto :fail

call :step "Installing requirements..."
"%VENV_PY%" -m pip install -r requirements.txt
if errorlevel 1 goto :fail

call :step "Installing playwright for Chromium..."
"%VENV_PY%" -m playwright install chromium
if errorlevel 1 goto :fail

:: --- Done ---
call :success "Installation complete."
echo.

call :info "Virtual environment created in: %VENV_DIR%" Cyan
call :info "To use the venv, run:" Cyan
echo     %VENV_DIR%\Scripts\python main.py
echo     or
echo     %VENV_DIR%\Scripts\python worker.py SHEET_ID
echo.

goto :end

:fail
call :error "Installation failed."
echo.
pause
exit /b 1

:: --- Styled output helpers (PowerShell-backed) ---
:header
powershell -NoProfile -Command "Write-Host '[*]  %~1' -ForegroundColor Cyan"
exit /b

:step
powershell -NoProfile -Command "Write-Host '[>]  %~1' -ForegroundColor Yellow"
exit /b

:success
powershell -NoProfile -Command "Write-Host '[+]  %~1' -ForegroundColor Green"
exit /b

:info
powershell -NoProfile -Command "Write-Host '[i]  %~1' -ForegroundColor %~2"
exit /b

:error
powershell -NoProfile -Command "Write-Host '[x]  %~1' -ForegroundColor Red"
exit /b

:end
pause
endlocal