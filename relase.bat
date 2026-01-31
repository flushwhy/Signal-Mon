@echo off
set RELEASE_DIR=Signal_Release

echo [1/4] Cleaning old release...
if exist "%RELEASE_DIR%" rd /s /q "%RELEASE_DIR%"

echo [2/4] Building Odin Binary (Release Mode)...
odin build . -out:signal_monitor.exe -o:speed -subsystem:windows

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Odin build failed. Check your Odin code for errors.
    pause
    exit /b %ERRORLEVEL%
)

echo [3/4] Creating folder structure...
mkdir "%RELEASE_DIR%"
mkdir "%RELEASE_DIR%\bin"
mkdir "%RELEASE_DIR%\font"

echo [4/4] Copying assets...
:: Move the executable
move "signal_monitor.exe" "%RELEASE_DIR%\"

:: Copy the shader
if exist "scanlines.fs" (
    copy "scanlines.fs" "%RELEASE_DIR%\"
) else (
    echo [WARNING] scanlines.fs not found!
)

:: Copy everything inside font folder to the release font folder
:: This handles the -Bold.ttf regardless of the leading hyphen
if exist "font" (
    xcopy "font\*" "%RELEASE_DIR%\font\" /Y /E
) else (
    echo [WARNING] /font directory not found!
)

echo.
echo ========================================
echo BUILD COMPLETE: Check the /%RELEASE_DIR% folder.
echo ========================================
pause
