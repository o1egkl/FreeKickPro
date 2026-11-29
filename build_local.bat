@echo off
chcp 65001 >nul
setlocal EnableExtensions EnableDelayedExpansion

cd /d "%~dp0"

set "GODOT_VERSION=4.7.2.stable"
set "TEMPLATES_DIR=%APPDATA%\Godot\export_templates\%GODOT_VERSION%"
set "WIN_RELEASE_TPL=%TEMPLATES_DIR%\windows_release_x86_64.exe"
set "EXPORT_OUT=builds\windows\FreeKickPro.exe"
set "TPL_URL=https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz"

set "MODE=auto"
if /I "%~1"=="--check-only" set "MODE=check"
if /I "%~1"=="--run-only" set "MODE=run"
if /I "%~1"=="--build-only" set "MODE=build"
if /I "%~1"=="--download-templates" set "MODE=download"

call :find_godot
if errorlevel 1 goto :err_no_godot

echo ============================================
echo   FreeKickPro - Local Build ^& Test
echo   Godot: %GODOT_BIN%
echo ============================================
echo.

echo [1/3] Importing assets...
"%GODOT_BIN%" --headless --path . --import
if errorlevel 1 goto :err_import

echo [2/3] Checking scripts and running smoke tests...
for %%F in (scripts\*.gd) do (
    "%GODOT_BIN%" --headless --path . --check-only --script "res://scripts/%%~nxF"
    if errorlevel 1 goto :err_script
)

"%GODOT_BIN%" --headless --path . --script res://tests/smoke_test.gd
if errorlevel 1 goto :err_smoke

if "%MODE%"=="check" goto :done_check
if "%MODE%"=="run" goto :run_direct

if exist "%WIN_RELEASE_TPL%" goto :export_win

if "%MODE%"=="build" goto :err_no_tpl
if "%MODE%"=="download" goto :do_download_and_export

echo.
echo [INFO] Windows export template not found in:
echo        %TEMPLATES_DIR%
echo.
echo   [1] Download Windows export templates ^(~1.28 GB^) ^& build .exe
echo   [2] Launch game directly via Godot ^(instant test, no .exe build^)
echo.
choice /C 12 /N /M "Choose [1 or 2]: "
if errorlevel 2 goto :run_direct

:do_download_and_export
call :download_win_templates
if errorlevel 1 goto :err_fail

:export_win
echo.
echo [3/3] Exporting Windows Desktop executable...
if not exist "builds\windows" mkdir "builds\windows"
"%GODOT_BIN%" --headless --path . --export-release "Windows Desktop" "%EXPORT_OUT%"
if errorlevel 1 goto :err_export

echo.
echo [OK] Build ready: %CD%\%EXPORT_OUT%
if "%MODE%"=="build" exit /b 0

echo Launching %EXPORT_OUT%...
start "" "%CD%\%EXPORT_OUT%"
exit /b 0

:run_direct
echo.
echo [3/3] Launching project directly in Godot...
start "" "%GODOT_GUI%" --path "%CD%"
exit /b 0

:done_check
echo [OK] Check-only mode completed successfully.
exit /b 0

:err_no_godot
echo [ERROR] Godot 4.7.2 not found in PATH.
echo Install Godot 4.7.2-stable or add godot.cmd to PATH.
pause
exit /b 1

:err_import
echo [ERROR] Asset import failed.
pause
exit /b 1

:err_script
echo [ERROR] Script syntax check failed.
pause
exit /b 1

:err_smoke
echo [ERROR] Smoke test failed.
pause
exit /b 1

:err_no_tpl
echo [ERROR] Windows export template not found:
echo         %WIN_RELEASE_TPL%
echo Run without --build-only or pass --download-templates.
exit /b 1

:err_export
echo [ERROR] Windows export failed.
pause
exit /b 1

:err_fail
pause
exit /b 1

:find_godot
set "GODOT_BIN="
set "GODOT_GUI="
for /f "delims=" %%I in ('where Godot_v4.7.2-stable_win64_console.exe 2^>nul') do (
    if not defined GODOT_BIN set "GODOT_BIN=%%I"
)
for /f "delims=" %%I in ('where Godot_v4.7.2-stable_win64.exe 2^>nul') do (
    if not defined GODOT_GUI set "GODOT_GUI=%%I"
)
if not defined GODOT_BIN (
    for /f "delims=" %%I in ('where godot.cmd 2^>nul') do (
        if not defined GODOT_BIN set "GODOT_BIN=%%I"
    )
)
if not defined GODOT_BIN (
    for /f "delims=" %%I in ('where godot 2^>nul') do (
        if not defined GODOT_BIN set "GODOT_BIN=%%I"
    )
)
if not defined GODOT_BIN exit /b 1
if not defined GODOT_GUI set "GODOT_GUI=%GODOT_BIN%"
exit /b 0

:download_win_templates
echo.
echo Downloading Godot 4.7.2-stable export templates...
if not exist "%TEMPLATES_DIR%" mkdir "%TEMPLATES_DIR%"
set "TMP_TPZ=%TEMP%\godot_4.7.2_templates.tpz"
curl.exe -L --fail --progress-bar "%TPL_URL%" -o "%TMP_TPZ%"
if errorlevel 1 (
    echo [ERROR] Failed to download export templates.
    exit /b 1
)
echo Extracting Windows export templates to %TEMPLATES_DIR%...
powershell -NoProfile -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip = [System.IO.Compression.ZipFile]::OpenRead('%TMP_TPZ%'); try { foreach ($e in $zip.Entries) { if ($e.FullName -like 'templates/windows_*') { $dest = Join-Path '%TEMPLATES_DIR%' ([System.IO.Path]::GetFileName($e.FullName)); [System.IO.Compression.ZipFileExtensions]::ExtractToFile($e, $dest, $true); Write-Host ('Extracted ' + $dest) } } } finally { $zip.Dispose() }"
set "EXT_ERR=%ERRORLEVEL%"
if exist "%TMP_TPZ%" del /q "%TMP_TPZ%"
if not "%EXT_ERR%"=="0" (
    echo [ERROR] Failed to extract Windows templates.
    exit /b 1
)
exit /b 0
