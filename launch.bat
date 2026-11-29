@echo off
chcp 65001 >nul
cd /d "%~dp0"

set "GAME_EXE=%~dp0builds\windows\FreeKickPro.exe"

if exist "%GAME_EXE%" (
    echo Launching FreeKickPro...
    start "" "%GAME_EXE%"
    exit /b 0
)

echo [INFO] %GAME_EXE% not found. Running build_local.bat first...
call "%~dp0build_local.bat"
exit /b %ERRORLEVEL%
