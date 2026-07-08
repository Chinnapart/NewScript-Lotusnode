@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================
:: Windows 11 25H2 In-place Upgrade from ISO on Network Share
:: ISO:
:: \\rmt-sv091\Production\Software\Update-windows11 25H2\Win11_25H2_English_x64_v2.iso
:: ============================================================

set "SERVER_DIR=\\rmt-sv091\Production\Software\Update-windows11 25H2"
set "ISO_NAME=Win11_25H2_English_x64_v2.iso"
set "ISO_PATH=%SERVER_DIR%\%ISO_NAME%"

set "LOG_DIR=%SystemDrive%\Win11_25H2_UpgradeLogs"
set "SETUP_LOG_DIR=%LOG_DIR%\SetupCopyLogs"
set "MAIN_LOG=%LOG_DIR%\upgrade-script.log"

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
if not exist "%SETUP_LOG_DIR%" mkdir "%SETUP_LOG_DIR%"

echo ============================================================ > "%MAIN_LOG%"
echo Windows 11 25H2 upgrade script started: %DATE% %TIME% >> "%MAIN_LOG%"
echo ISO path: %ISO_PATH% >> "%MAIN_LOG%"
echo ============================================================ >> "%MAIN_LOG%"

:: Check administrator rights
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo [INFO] Restarting as administrator...
    echo [INFO] Restarting as administrator... >> "%MAIN_LOG%"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

:: Check network path access
echo [INFO] Checking server path...
echo [INFO] Checking server path... >> "%MAIN_LOG%"

if not exist "%SERVER_DIR%\" (
    echo [ERROR] Cannot access server path:
    echo         "%SERVER_DIR%"
    echo [ERROR] Cannot access server path: "%SERVER_DIR%" >> "%MAIN_LOG%"
    echo.
    echo Please check network connection, permission, or VPN/domain access.
    pause
    exit /b 1
)

:: Check ISO exists
if not exist "%ISO_PATH%" (
    echo [ERROR] ISO not found:
    echo         "%ISO_PATH%"
    echo [ERROR] ISO not found: "%ISO_PATH%" >> "%MAIN_LOG%"
    pause
    exit /b 1
)

:: Show current Windows version
echo [INFO] Current Windows version:
ver
ver >> "%MAIN_LOG%"

:: Mount ISO from network path
echo [INFO] Mounting ISO from server path...
echo [INFO] Mounting ISO from server path... >> "%MAIN_LOG%"

for /f "usebackq delims=" %%D in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $iso='%ISO_PATH%'; if(-not (Test-Path -LiteralPath $iso)){throw 'ISO not found'}; $disk=Mount-DiskImage -ImagePath $iso -PassThru; Start-Sleep -Seconds 3; $vol=$disk | Get-Volume; if(-not $vol.DriveLetter){throw 'Cannot get ISO drive letter'}; Write-Output ($vol.DriveLetter + ':')"`) do (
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
:: /Auto Upgrade        = upgrade and keep files/apps if compatible
:: /DynamicUpdate Enable = download latest setup/compatibility updates if internet is available
:: /EULA accept         = accept EULA
:: /Compat IgnoreWarning = ignore dismissible compatibility warnings
:: /MigrateDrivers All  = migrate existing drivers
:: /CopyLogs            = copy setup logs
echo [INFO] Starting Windows 11 upgrade...
echo [INFO] Starting Windows 11 upgrade... >> "%MAIN_LOG%"

"%ISO_DRIVE%\setup.exe" /Auto Upgrade /DynamicUpdate Enable /EULA accept /Compat IgnoreWarning /MigrateDrivers All /CopyLogs "%SETUP_LOG_DIR%"

set "SETUP_EXIT=%errorlevel%"
echo [INFO] setup.exe exit code: %SETUP_EXIT% >> "%MAIN_LOG%"

:: Try to dismount ISO after setup.exe returns
echo [INFO] Attempting to dismount ISO...
echo [INFO] Attempting to dismount ISO... >> "%MAIN_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "Dismount-DiskImage -ImagePath '%ISO_PATH%'" >nul 2>&1

if "%SETUP_EXIT%"=="0" (
    echo.
    echo [OK] Windows Setup started/completed initial phase successfully.
    echo [OK] Your PC may reboot automatically to continue the upgrade.
    echo [OK] Windows Setup started/completed initial phase successfully. >> "%MAIN_LOG%"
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