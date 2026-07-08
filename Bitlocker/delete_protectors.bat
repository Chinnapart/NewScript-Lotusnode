@echo off
:: STREAMING_CHUNK:Setting up window appearance and title...
color 0B
title BitLocker Protector Management Tool
mode con: cols=80 lines=25

:: STREAMING_CHUNK:Requesting Administrator privileges...
:: This script requires Admin rights to use manage-bde
echo.
echo ========================================================
echo   Checking for Administrator Privileges...
echo ========================================================
net session >nul 2>&1
if %errorLevel% == 0 (
echo [SUCCESS] Administrative privileges confirmed.
goto :START_SCRIPT
) else (
echo [ERROR] This script requires Administrator privileges.
echo Please right-click the script and select "Run as administrator".
echo.
pause
exit /b
)

:START_SCRIPT
:: STREAMING_CHUNK:Confirming user action before proceeding...
cls
echo.
echo ========================================================
echo   WARNING: BitLocker Protector Deletion
echo ========================================================
echo.
echo You are about to delete all BitLocker protectors on Drive C:
echo.
echo Command to be executed: manage-bde -protectors -delete c:
echo.
echo IMPORTANT: Deleting all protectors will leave the drive unprotected
echo (suspended state) or might require a new protector to be added
echo depending on your BitLocker configuration.
echo.
set /p userConfirm="Are you SURE you want to continue? (Y/N): "

if /i "%userConfirm%"=="Y" (
goto :EXECUTE_COMMAND
) else (
echo.
echo [INFO] Operation cancelled by user.
goto :END_SCRIPT
)

:EXECUTE_COMMAND
:: STREAMING_CHUNK:Executing the manage-bde command...
cls
echo.
echo ========================================================
echo   Executing Command...
echo ========================================================
echo.
echo Running: manage-bde -protectors -delete c:
echo.
:: Execute the actual command
manage-bde -protectors -delete c:

:: STREAMING_CHUNK:Handling the result of the execution...
if %errorlevel% == 0 (
echo.
echo ========================================================
echo   [SUCCESS] Protectors successfully deleted on Drive C:
echo ========================================================
) else (
echo.
echo ========================================================
echo   [ERROR] Failed to delete protectors.
echo   Please check the error message above.
echo ========================================================
)

:END_SCRIPT
:: STREAMING_CHUNK:Finalizing and exiting the script...
echo.
echo Press any key to exit...
pause >nul
exit