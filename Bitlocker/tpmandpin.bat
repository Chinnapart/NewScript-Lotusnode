@echo off
:: STREAMING_CHUNK:Setting up window appearance and title...
color 0A
title BitLocker: Add TPM and PIN Protector
mode con: cols=80 lines=25

:: STREAMING_CHUNK:Requesting Administrator privileges...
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
:: STREAMING_CHUNK:Confirming user action before adding protector...
cls
echo.
echo ========================================================
echo   BitLocker Protector Addition (TPM + PIN)
echo ========================================================
echo.
echo You are about to add a TPM and PIN protector to Drive C:
echo.
echo Command to be executed: manage-bde -protectors -add c: -tpmandpin
echo.
echo IMPORTANT: You will be prompted to enter a new PIN for BitLocker.
echo Please ensure your system has a compatible TPM chip enabled.
echo.
set /p userConfirm="Are you ready to proceed? (Y/N): "

if /i "%userConfirm%"=="Y" (
goto :EXECUTE_COMMAND
) else (
echo.
echo [INFO] Operation cancelled by user.
goto :END_SCRIPT
)

:EXECUTE_COMMAND
:: STREAMING_CHUNK:Executing the manage-bde add protector command...
cls
echo.
echo ========================================================
echo   Executing Command...
echo ========================================================
echo.
echo Running: manage-bde -protectors -add c: -tpmandpin
echo.
:: Execute the actual command
manage-bde -protectors -add c: -tpmandpin

:: STREAMING_CHUNK:Handling the result of the execution...
if %errorlevel% == 0 (
echo.
echo ========================================================
echo   [SUCCESS] TPM and PIN protector successfully added!
echo   Please remember the PIN you just entered.
echo ========================================================
) else (
echo.
echo ========================================================
echo   [ERROR] Failed to add protector.
echo   Please check the error message above (e.g., TPM issues).
echo ========================================================
)

:END_SCRIPT
:: STREAMING_CHUNK:Finalizing and exiting the script...
echo.
echo Press any key to exit...
pause >nul
exit