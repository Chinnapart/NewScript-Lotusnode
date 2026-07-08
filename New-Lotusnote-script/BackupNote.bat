@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Lotus Notes Backup Tool
color 0A

:: ============================================
:: Configuration
:: ============================================
set "BACKUP_ROOT=\\172.19.248.99\ShareNotes"

:: ============================================
:: Header
:: ============================================
cls
echo ==================================================
echo          Lotus Notes Backup Tool
echo ==================================================
echo.
echo User      : %USERNAME%
echo Computer  : %COMPUTERNAME%
echo.

:: ============================================
:: Detect Notes Data Folder
:: ============================================
if exist "%LOCALAPPDATA%\Lotus\Notes\Data" (
    set "SOURCE_DIR=%LOCALAPPDATA%\Lotus\Notes\Data"
) else if exist "%LOCALAPPDATA%\HCL\Notes\Data" (
    set "SOURCE_DIR=%LOCALAPPDATA%\HCL\Notes\Data"
) else (
    color 0C
    echo [ERROR]
    echo Lotus Notes data folder was not found.
    echo.
    echo Please contact IT Support.
    echo.
    pause
    exit /b 1
)

:: ============================================
:: Check Network Share
:: ============================================
if not exist "%BACKUP_ROOT%" (
    color 0C
    echo [ERROR]
    echo Backup server is unavailable.
    echo.
    echo Please check:
    echo - Network connection
    echo - VPN connection
    echo - Access permissions
    echo.
    pause
    exit /b 1
)

:: ============================================
:: Confirm Backup
:: ============================================
echo.
choice /C YN /N /M "Do you want to start Lotus Notes Backup? (Y/N): "

if errorlevel 2 (
    echo.
    echo Backup cancelled by user.
    timeout /t 3 >nul
    exit /b 0
)

:: ============================================
:: Generate Timestamp
:: ============================================
for /f %%i in ('powershell -NoProfile -Command "(Get-Date).ToString('yyyy-MM-dd_HH-mm-ss')"') do set DT=%%i

set "BACKUP_NAME=%COMPUTERNAME%_%USERNAME%"
set "TARGET_DIR=%BACKUP_ROOT%\%BACKUP_NAME%\%DT%"
set "LOG_FILE=%TARGET_DIR%\Backup_Log.txt"

:: ============================================
:: Create Destination
:: ============================================
mkdir "%TARGET_DIR%" >nul 2>&1

:: ============================================
:: Start Log
:: ============================================
(
echo ==================================================
echo Lotus Notes Backup Log
echo ==================================================
echo Date        : %DATE%
echo Time        : %TIME%
echo User        : %USERNAME%
echo Computer    : %COMPUTERNAME%
echo Source      : %SOURCE_DIR%
echo Destination : %TARGET_DIR%
echo ==================================================
) > "%LOG_FILE%"

echo Backup is starting...
echo.
echo Source      : %SOURCE_DIR%
echo Destination : %TARGET_DIR%
echo.

:: ============================================
:: Backup
:: ============================================
robocopy "%SOURCE_DIR%" "%TARGET_DIR%" /E /COPY:DAT /R:2 /W:2 /TEE /LOG+:"%LOG_FILE%"

set "RC=%ERRORLEVEL%"

if %RC% GEQ 8 (
    color 0C

    echo.
    echo ==================================================
    echo                BACKUP FAILED
    echo ==================================================
    echo.

    echo Robocopy Error Code : %RC%
    echo.
    echo Please contact IT Support.
    echo.
    echo Log File:
    echo %LOG_FILE%
    echo.

    pause
    exit /b 1
)

:: ============================================
:: Count Files
:: ============================================
for /f %%A in ('dir "%TARGET_DIR%" /S /A-D ^| find "File(s)"') do set FILECOUNT=%%A

:: ============================================
:: Success
:: ============================================
color 0A

echo.
echo ==================================================
echo            BACKUP COMPLETED SUCCESSFULLY
echo ==================================================
echo.
echo Backup Location:
echo %TARGET_DIR%
echo.
echo Your Lotus Notes data has been saved.
echo.

echo Backup completed on %DATE% %TIME% >> "%LOG_FILE%"


:: ============================================
:: Backup Complete Notification
:: ============================================
powershell -NoProfile -Command ^
"Add-Type -AssemblyName PresentationFramework; ^$msg='Backup completed successfully. Location: %TARGET_DIR%'; ^
[System.Windows.MessageBox]::Show($msg,'Lotus Notes Backup')"

:: Open backup folder
start "" "%TARGET_DIR%"

echo Press any key to close...
pause >nul

exit /b 0