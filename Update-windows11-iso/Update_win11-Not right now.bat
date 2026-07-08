@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================
:: Windows 11 25H2 In-place Upgrade from ISO
:: ISO file: Win11_25H2_English_x64_v2.iso
:: Mode: Skip Dynamic Update / Not right now
:: ============================================================

set "ISO_NAME=Win11_25H2_English_x64_v2.iso"
set "ISO_PATH=%~dp0%ISO_NAME%"
set "LOG_DIR=%SystemDrive%\Win11_25H2_UpgradeLogs"
set "SETUP_LOG_DIR=%LOG_DIR%\SetupCopyLogs"
set "MAIN_LOG=%LOG_DIR%\upgrade-script.log"

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
if not exist "%SETUP_LOG_DIR%" mkdir "%SETUP_LOG_DIR%"

echo ============================================================ > "%MAIN_LOG%"
echo Windows 11 25H2 upgrade script started: %DATE% %TIME% >> "%MAIN_LOG%"
echo ISO path: %ISO_PATH% >> "%MAIN_LOG%"
echo Dynamic Update mode: Disable / Not right now >> "%MAIN_LOG%"
echo ============================================================ >> "%MAIN_LOG%"

:: Check administrator rights
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo [INFO] Restarting as administrator...
    echo [INFO] Restarting as administrator... >> "%MAIN_LOG%"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Check ISO exists
if not exist "%ISO_PATH%" (
    echo [ERROR] ISO not found: "%ISO_PATH%"
    echo [ERROR] ISO not found: "%ISO_PATH%" >> "%MAIN_LOG%"
    pause
    exit /b 1
)

:: Optional safety check: show OS version
echo [INFO] Current Windows version:
ver
ver >> "%MAIN_LOG%"

:: Mount ISO and get drive letter
echo [INFO] Mounting ISO...
echo [INFO] Mounting ISO... >> "%MAIN_LOG%"

for /f "usebackq delims=" %%D in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $iso=(Resolve-Path -LiteralPath '%ISO_PATH%').Path; $disk=Mount-DiskImage -ImagePath $iso -PassThru; Start-Sleep -Seconds 2; $vol=$disk | Get-Volume; if(-not $vol.DriveLetter){throw 'Cannot get ISO drive letter'}; Write-Output ($vol.DriveLetter + ':')"`) do (
    set "ISO_DRIVE=%%D"
)

if not defined ISO_DRIVE (
    echo [ERROR] Failed to mount ISO or detect drive letter.
    echo [ERROR] Failed to mount ISO or detect drive letter. >> "%MAIN_LOG%"
    pause
    exit /b 1
)

echo [INFO] ISO mounted at %ISO_DRIVE%
echo [INFO] ISO mounted at %ISO_DRIVE% >> "%MAIN_LOG%"

if not exist "%ISO_DRIVE%\setup.exe" (
    echo [ERROR] setup.exe not found in %ISO_DRIVE%
    echo [ERROR] setup.exe not found in %ISO_DRIVE% >> "%MAIN_LOG%"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Dismount-DiskImage -ImagePath '%ISO_PATH%'" >nul 2>&1
    pause
    exit /b 1
)

:: Start Windows Setup
:: /Auto Upgrade          = keep apps and data if compatible
:: /DynamicUpdate Disable = same idea as selecting "Not right now"
::                          skip downloading updates, drivers and optional features during setup
:: /EULA accept           = accept EULA
:: /Compat IgnoreWarning  = ignore dismissible compatibility warnings
:: /MigrateDrivers All    = migrate existing drivers from current Windows
:: /CopyLogs              = copy setup logs after failure/success when available
echo [INFO] Starting Windows 11 upgrade...
echo [INFO] Dynamic Update is DISABLED / Not right now.
echo [INFO] Starting Windows 11 upgrade... >> "%MAIN_LOG%"
echo [INFO] Dynamic Update is DISABLED / Not right now. >> "%MAIN_LOG%"

"%ISO_DRIVE%\setup.exe" /Auto Upgrade /DynamicUpdate Disable /EULA accept /Compat IgnoreWarning /MigrateDrivers All /CopyLogs "%SETUP_LOG_DIR%"

set "SETUP_EXIT=%errorlevel%"
echo [INFO] setup.exe exit code: %SETUP_EXIT% >> "%MAIN_LOG%"

:: Do not always dismount immediately; Windows Setup may still use files before reboot.
:: If setup.exe has returned, try to dismount quietly.
echo [INFO] Attempting to dismount ISO...
echo [INFO] Attempting to dismount ISO... >> "%MAIN_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "Dismount-DiskImage -ImagePath '%ISO_PATH%'" >nul 2>&1

if "%SETUP_EXIT%"=="0" (
    echo.
    echo [OK] Windows Setup started/completed initial phase successfully.
    echo [OK] Dynamic Update was skipped during setup.
    echo [OK] Your PC may reboot automatically to continue the upgrade.
    echo [OK] After upgrade is completed, run Windows Update manually.
    echo [OK] Windows Setup started/completed initial phase successfully. >> "%MAIN_LOG%"
    echo [OK] Dynamic Update was skipped during setup. >> "%MAIN_LOG%"
    echo [OK] After upgrade is completed, run Windows Update manually. >> "%MAIN_LOG%"
) else (
    echo.
    echo [WARN] Windows Setup exited with code: %SETUP_EXIT%
    echo [WARN] Check logs here:
    echo        %LOG_DIR%
    echo        C:\$WINDOWS.~BT\Sources\Panther
    echo [WARN] Windows Setup exited with code: %SETUP_EXIT% >> "%MAIN_LOG%"
)

echo.
echo Script log: %MAIN_LOG%
pause
exit /b %SETUP_EXIT%