@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Lotus Notes Restore Tool
color 0B

set "BACKUP_ROOT=\\172.19.248.99\ShareNotes"

:: ============================================
:: Detect Lotus Notes Data Folder
:: ============================================

if exist "%LOCALAPPDATA%\Lotus\Notes\Data" (
    set "TARGET_DIR=%LOCALAPPDATA%\Lotus\Notes\Data"
) else if exist "%LOCALAPPDATA%\HCL\Notes\Data" (
    set "TARGET_DIR=%LOCALAPPDATA%\HCL\Notes\Data"
) else (
    set "TARGET_DIR=%LOCALAPPDATA%\Lotus\Notes\Data"
    mkdir "%TARGET_DIR%" >nul 2>&1
)

cls
echo ==================================================
echo           Lotus Notes Restore Tool
echo ==================================================
echo.

if not exist "%BACKUP_ROOT%" (
    echo ERROR : Cannot access Backup Server
    echo.
    pause
    exit /b 1
)

echo Available Backup Folders
echo --------------------------------------------------
echo.

set count=0

for /d %%D in ("%BACKUP_ROOT%\*") do (
    set /a count+=1
    set "folder!count!=%%~fD"
    echo !count!. %%~nxD
)

echo.

if %count%==0 (
    echo No Backup Folder Found
    pause
    exit /b 1
)

set /p SELECT=Select Backup Folder Number :

if not defined folder%SELECT% (
    echo Invalid selection.
    pause
    exit /b 1
)

set "USER_FOLDER=!folder%SELECT%!"

echo.
echo Available Restore Points
echo --------------------------------------------------
echo.

set count2=0

for /d %%D in ("%USER_FOLDER%\*") do (
    set /a count2+=1
    set "restore!count2!=%%~fD"
    echo !count2!. %%~nxD
)

echo.

if %count2%==0 (
    echo No Restore Point Found
    pause
    exit /b 1
)

set /p SELECT2=Select Restore Point Number :

if not defined restore%SELECT2% (
    echo Invalid selection.
    pause
    exit /b 1
)

set "SOURCE_DIR=!restore%SELECT2%!"

echo.
echo ==================================================
echo Restore Source :
echo %SOURCE_DIR%
echo.
echo Restore Target :
echo %TARGET_DIR%
echo ==================================================
echo.

choice /C YN /M "Start Restore"

if errorlevel 2 (
    echo Restore Cancelled
    timeout /t 3 >nul
    exit /b 0
)

:: ============================================
:: Create Log
:: ============================================

set LOGFILE=%TEMP%\LotusRestore.log

echo Restore Started : %DATE% %TIME% > "%LOGFILE%"
echo Source : %SOURCE_DIR% >> "%LOGFILE%"
echo Target : %TARGET_DIR% >> "%LOGFILE%"
echo. >> "%LOGFILE%"

:: ============================================
:: Restore Files
:: ============================================

robocopy "%SOURCE_DIR%" "%TARGET_DIR%" /E /COPY:DAT /R:2 /W:2 /TEE /LOG+:"%LOGFILE%"

set RC=%ERRORLEVEL%

if %RC% GTR 7 (

    color 0C

    powershell -NoProfile -Command ^
    "Add-Type -AssemblyName PresentationFramework;[System.Windows.MessageBox]::Show('Restore Failed. Please contact IT Support.','Restore Failed')"

    echo.
    echo Restore Failed.
    echo.
    pause
    exit /b 1
)

:: ============================================
:: Delete User Backup Folder
:: ============================================

echo.
echo Removing User Backup Folder...

:: Safety Check #1
if /I "%USER_FOLDER%"=="%BACKUP_ROOT%" (
    echo SAFETY CHECK FAILED - Cannot delete root backup folder
) else (
    :: Safety Check #2
    echo %USER_FOLDER% | find /I "%BACKUP_ROOT%" >nul
    
    if errorlevel 1 (
        echo SAFETY CHECK FAILED - Path outside backup root
    ) else (
        :: Safety Check #3
        if not exist "%USER_FOLDER%" (
            echo Folder not found - Already deleted or moved
        ) else (
            echo Deleting: %USER_FOLDER%
            rmdir /S /Q "%USER_FOLDER%"
            if !errorlevel! equ 0 (
                echo Backup folder deleted successfully.
            ) else (
                echo Warning: Could not delete folder. Manual deletion may be required.
            )
        )
    )
)

:: ============================================
:: Complete
:: ============================================

echo.
echo ==================================================
echo Restore Completed Successfully
echo ==================================================
echo.

color 0A

powershell -NoProfile -Command ^
"Add-Type -AssemblyName PresentationFramework;[System.Windows.MessageBox]::Show('Lotus Notes Restore Completed Successfully.','Restore Complete')"

start "" "%TARGET_DIR%"

echo.
echo Source :
echo %SOURCE_DIR%
echo.
echo Destination :
echo %TARGET_DIR%
echo.
pause
exit /b 0