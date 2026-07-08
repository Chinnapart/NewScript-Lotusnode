@echo off
setlocal EnableExtensions EnableDelayedExpansion

:: ============================================================
:: Windows 11 25H2 In-place Upgrade from Server ISO
:: Source Server:
:: \\rmt-sv091\Production\Software\Update-windows11 25H2
::
:: Mode:
:: Not right now = /DynamicUpdate Disable
::
:: Recommended:
:: Run as Administrator
:: ============================================================

title Windows 11 25H2 Upgrade - Not right now Mode

:: -------------------------------
:: Configuration
:: -------------------------------
set "SERVER_DIR=\\rmt-sv091\Production\Software\Update-windows11 25H2"
set "ISO_NAME=Win11_25H2_English_x64_v2.iso"

set "LOCAL_WORK_DIR=%SystemDrive%\Win11_25H2_Upgrade"
set "LOCAL_ISO_DIR=%LOCAL_WORK_DIR%\ISO"
set "LOCAL_ISO_PATH=%LOCAL_ISO_DIR%\%ISO_NAME%"

set "LOG_DIR=%SystemDrive%\Win11_25H2_UpgradeLogs"
set "SETUP_LOG_DIR=%LOG_DIR%\SetupCopyLogs"
set "MAIN_LOG=%LOG_DIR%\upgrade-script.log"
set "COPY_LOG=%LOG_DIR%\iso-copy.log"

:: Minimum free space on C: in GB
set "MIN_FREE_GB=35"

:: -------------------------------
:: Create folders
:: -------------------------------
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
if not exist "%SETUP_LOG_DIR%" mkdir "%SETUP_LOG_DIR%"
if not exist "%LOCAL_WORK_DIR%" mkdir "%LOCAL_WORK_DIR%"
if not exist "%LOCAL_ISO_DIR%" mkdir "%LOCAL_ISO_DIR%"

echo ============================================================ > "%MAIN_LOG%"
echo Windows 11 25H2 upgrade script started: %DATE% %TIME% >> "%MAIN_LOG%"
echo Server path: %SERVER_DIR% >> "%MAIN_LOG%"
echo ISO name: %ISO_NAME% >> "%MAIN_LOG%"
echo Local ISO path: %LOCAL_ISO_PATH% >> "%MAIN_LOG%"
echo Dynamic Update mode: Disable / Not right now >> "%MAIN_LOG%"
echo ============================================================ >> "%MAIN_LOG%"
echo. >> "%MAIN_LOG%"

echo ============================================================
echo Windows 11 25H2 Upgrade Script
echo Mode: Not right now / Dynamic Update Disabled
echo ============================================================
echo.

:: -------------------------------
:: Check administrator rights
:: -------------------------------
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo [INFO] This script requires Administrator rights.
    echo [INFO] Restarting as administrator...
    echo [INFO] Restarting as administrator... >> "%MAIN_LOG%"

    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo [OK] Administrator rights confirmed.
echo [OK] Administrator rights confirmed. >> "%MAIN_LOG%"

:: -------------------------------
:: Check server path access
:: -------------------------------
echo.
echo [INFO] Checking server path access...
echo [INFO] Checking server path access... >> "%MAIN_LOG%"

if not exist "%SERVER_DIR%\" (
    echo [ERROR] Cannot access server path:
    echo         "%SERVER_DIR%"
    echo [ERROR] Cannot access server path: "%SERVER_DIR%" >> "%MAIN_LOG%"
    echo.
    echo Please check:
    echo - Network connection
    echo - Permission to access server folder
    echo - Server/share path spelling
    echo.
    pause
    exit /b 10
)

echo [OK] Server path is accessible.
echo [OK] Server path is accessible. >> "%MAIN_LOG%"

:: -------------------------------
:: Check ISO exists on server
:: -------------------------------
set "SERVER_ISO_PATH=%SERVER_DIR%\%ISO_NAME%"

echo.
echo [INFO] Checking ISO on server...
echo [INFO] Server ISO path: %SERVER_ISO_PATH% >> "%MAIN_LOG%"

if not exist "%SERVER_ISO_PATH%" (
    echo [ERROR] ISO not found on server:
    echo         "%SERVER_ISO_PATH%"
    echo [ERROR] ISO not found on server: "%SERVER_ISO_PATH%" >> "%MAIN_LOG%"
    pause
    exit /b 11
)

echo [OK] ISO found on server.
echo [OK] ISO found on server. >> "%MAIN_LOG%"

:: -------------------------------
:: Check free space on C:
:: -------------------------------
echo.
echo [INFO] Checking free space on %SystemDrive%...
echo [INFO] Checking free space on %SystemDrive%... >> "%MAIN_LOG%"

for /f %%A in ('powershell -NoProfile -ExecutionPolicy Bypass -Command "[math]::Floor((Get-PSDrive -Name '%SystemDrive:~0,1%').Free / 1GB)"') do set "FREE_GB=%%A"

echo [INFO] Free space on %SystemDrive%: %FREE_GB% GB
echo [INFO] Free space on %SystemDrive%: %FREE_GB% GB >> "%MAIN_LOG%"

if %FREE_GB% LSS %MIN_FREE_GB% (
    echo [ERROR] Not enough free space.
    echo [ERROR] Required minimum: %MIN_FREE_GB% GB
    echo [ERROR] Current free space: %FREE_GB% GB
    echo [ERROR] Not enough free space. Required: %MIN_FREE_GB% GB, Current: %FREE_GB% GB >> "%MAIN_LOG%"
    pause
    exit /b 12
)

echo [OK] Free space check passed.
echo [OK] Free space check passed. >> "%MAIN_LOG%"

:: -------------------------------
:: Show current Windows version
:: -------------------------------
echo.
echo [INFO] Current Windows version:
ver
echo [INFO] Current Windows version: >> "%MAIN_LOG%"
ver >> "%MAIN_LOG%"

echo.
echo [INFO] Getting OS information...
echo [INFO] Getting OS information... >> "%MAIN_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ComputerInfo | Select-Object WindowsProductName, WindowsVersion, OsBuildNumber | Format-List" >> "%MAIN_LOG%" 2>&1

:: -------------------------------
:: Copy ISO from server to local
:: -------------------------------
echo.
echo [INFO] Copying ISO from server to local folder...
echo [INFO] Source: "%SERVER_DIR%"
echo [INFO] Target: "%LOCAL_ISO_DIR%"
echo [INFO] Copy log: "%COPY_LOG%"
echo [INFO] Copying ISO from server to local folder... >> "%MAIN_LOG%"

robocopy "%SERVER_DIR%" "%LOCAL_ISO_DIR%" "%ISO_NAME%" /Z /R:3 /W:10 /NP /TEE /LOG:"%COPY_LOG%"

set "ROBO_EXIT=%errorlevel%"
echo [INFO] Robocopy exit code: %ROBO_EXIT% >> "%MAIN_LOG%"

:: Robocopy exit code 0-7 normally means success or non-fatal
if %ROBO_EXIT% GEQ 8 (
    echo [ERROR] Failed to copy ISO from server.
    echo [ERROR] Robocopy exit code: %ROBO_EXIT%
    echo [ERROR] Check copy log:
    echo         "%COPY_LOG%"
    echo [ERROR] Failed to copy ISO. Robocopy exit code: %ROBO_EXIT% >> "%MAIN_LOG%"
    pause
    exit /b 13
)

if not exist "%LOCAL_ISO_PATH%" (
    echo [ERROR] Local ISO not found after copy:
    echo         "%LOCAL_ISO_PATH%"
    echo [ERROR] Local ISO not found after copy: "%LOCAL_ISO_PATH%" >> "%MAIN_LOG%"
    pause
    exit /b 14
)

echo [OK] ISO copied/verified locally.
echo [OK] ISO copied/verified locally. >> "%MAIN_LOG%"

:: -------------------------------
:: Optional file size check
:: -------------------------------
echo.
echo [INFO] Checking local ISO file size...
echo [INFO] Checking local ISO file size... >> "%MAIN_LOG%"

for %%F in ("%LOCAL_ISO_PATH%") do set "ISO_SIZE=%%~zF"

if "%ISO_SIZE%"=="0" (
    echo [ERROR] ISO file size is 0 bytes.
    echo [ERROR] ISO file size is 0 bytes. >> "%MAIN_LOG%"
    pause
    exit /b 15
)

echo [OK] ISO file size: %ISO_SIZE% bytes
echo [OK] ISO file size: %ISO_SIZE% bytes >> "%MAIN_LOG%"

:: -------------------------------
:: Mount ISO and get drive letter
:: -------------------------------
echo.
echo [INFO] Mounting ISO...
echo [INFO] Mounting ISO... >> "%MAIN_LOG%"

set "ISO_DRIVE="

for /f "usebackq delims=" %%D in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $iso=(Resolve-Path -LiteralPath '%LOCAL_ISO_PATH%').Path; $disk=Mount-DiskImage -ImagePath $iso -PassThru; Start-Sleep -Seconds 3; $vol=$disk | Get-Volume; if(-not $vol.DriveLetter){throw 'Cannot get ISO drive letter'}; Write-Output ($vol.DriveLetter + ':')"`) do (
    set "ISO_DRIVE=%%D"
)

if not defined ISO_DRIVE (
    echo [ERROR] Failed to mount ISO or detect drive letter.
    echo [ERROR] Failed to mount ISO or detect drive letter. >> "%MAIN_LOG%"
    pause
    exit /b 16
)

echo [OK] ISO mounted at %ISO_DRIVE%
echo [OK] ISO mounted at %ISO_DRIVE% >> "%MAIN_LOG%"

if not exist "%ISO_DRIVE%\setup.exe" (
    echo [ERROR] setup.exe not found in %ISO_DRIVE%
    echo [ERROR] setup.exe not found in %ISO_DRIVE% >> "%MAIN_LOG%"

    powershell -NoProfile -ExecutionPolicy Bypass -Command "Dismount-DiskImage -ImagePath '%LOCAL_ISO_PATH%'" >nul 2>&1

    pause
    exit /b 17
)

echo [OK] setup.exe found.
echo [OK] setup.exe found. >> "%MAIN_LOG%"

:: -------------------------------
:: Start Windows Setup
:: -------------------------------
:: /Auto Upgrade
::   In-place upgrade and keep apps/data if compatible
::
:: /DynamicUpdate Disable
::   Equivalent to selecting "Not right now"
::   Skip downloading updates, drivers, optional features during setup
::
:: /EULA accept
::   Accept license agreement
::
:: /Compat IgnoreWarning
::   Ignore dismissible compatibility warnings
::
:: /MigrateDrivers All
::   Migrate current drivers
::
:: /CopyLogs
::   Copy setup logs to specified folder
:: -------------------------------

echo.
echo ============================================================
echo Starting Windows 11 25H2 Upgrade
echo Mode: Not right now / Dynamic Update Disabled
echo ============================================================
echo.

echo [INFO] Starting Windows 11 upgrade...
echo [INFO] Dynamic Update is DISABLED / Not right now.
echo [INFO] Starting Windows 11 upgrade... >> "%MAIN_LOG%"
echo [INFO] Dynamic Update is DISABLED / Not right now. >> "%MAIN_LOG%"

"%ISO_DRIVE%\setup.exe" /Auto Upgrade /DynamicUpdate Disable /EULA accept /Compat IgnoreWarning /MigrateDrivers All /CopyLogs "%SETUP_LOG_DIR%"

set "SETUP_EXIT=%errorlevel%"

echo.
echo [INFO] setup.exe exit code: %SETUP_EXIT%
echo [INFO] setup.exe exit code: %SETUP_EXIT% >> "%MAIN_LOG%"

:: -------------------------------
:: Dismount ISO
:: -------------------------------
echo.
echo [INFO] Attempting to dismount ISO...
echo [INFO] Attempting to dismount ISO... >> "%MAIN_LOG%"

powershell -NoProfile -ExecutionPolicy Bypass -Command "Dismount-DiskImage -ImagePath '%LOCAL_ISO_PATH%'" >nul 2>&1

if "%SETUP_EXIT%"=="0" (
    echo.
    echo [OK] Windows Setup started/completed initial phase successfully.
    echo [OK] Dynamic Update was skipped during setup.
    echo [OK] This is equivalent to selecting "Not right now".
    echo [OK] Your PC may reboot automatically to continue the upgrade.
    echo [OK] After upgrade is completed, run Windows Update manually if required.

    echo [OK] Windows Setup started/completed initial phase successfully. >> "%MAIN_LOG%"
    echo [OK] Dynamic Update was skipped during setup. >> "%MAIN_LOG%"
    echo [OK] This is equivalent to selecting Not right now. >> "%MAIN_LOG%"
    echo [OK] After upgrade is completed, run Windows Update manually if required. >> "%MAIN_LOG%"
) else (
    echo.
    echo [WARN] Windows Setup exited with code: %SETUP_EXIT%
    echo [WARN] Check logs here:
    echo        %LOG_DIR%
    echo        %SETUP_LOG_DIR%
    echo        C:\$WINDOWS.~BT\Sources\Panther
    echo        C:\$WINDOWS.~BT\Sources\Rollback

    echo [WARN] Windows Setup exited with code: %SETUP_EXIT% >> "%MAIN_LOG%"
    echo [WARN] Check logs: %LOG_DIR% >> "%MAIN_LOG%"
    echo [WARN] Panther logs: C:\$WINDOWS.~BT\Sources\Panther >> "%MAIN_LOG%"
    echo [WARN] Rollback logs: C:\$WINDOWS.~BT\Sources\Rollback >> "%MAIN_LOG%"
)

echo.
echo ============================================================
echo Script completed.
echo Script log:
echo %MAIN_LOG%
echo ============================================================
echo.

pause
exit /b %SETUP_EXIT%