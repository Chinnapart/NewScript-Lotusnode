@echo off
setlocal EnableDelayedExpansion
title Windows 11 Readiness Checker - Pro Edition
mode con: cols=85 lines=30
color 0A

echo ===============================================================================
echo                     Windows 11 Upgrade Readiness Checker
echo ===============================================================================
echo.

:: 1. Admin Privilege Check
net session >nul 2>&1
if %errorLevel% neq 0 (
    color 0C
    echo [!] ERROR: Administrative privileges required.
    echo     Please right-click the script and select "Run as administrator"
    echo     so the script can properly check TPM and Secure Boot status.
    echo.
    pause
    exit /b
)

:: 2. CPU Cores Check (Requires >= 2 Cores)
echo [*] Checking Processor Cores...
for /f %%C in ('powershell -command "(Get-CimInstance Win32_Processor | Measure-Object -Property NumberOfCores -Sum).Sum" 2^>nul') do set cores=%%C
if %cores% GEQ 2 (
    echo     [PASS] CPU has %cores% Cores ^(Minimum: 2 Cores^)
) else (
    echo     [FAIL] CPU has %cores% Cores ^(Minimum: 2 Cores^)
    set "fail=1"
)

:: 3. Memory Check (Requires >= 4GB)
echo [*] Checking System Memory (RAM)...
for /f %%R in ('powershell -command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)" 2^>nul') do set ram_gb=%%R
if %ram_gb% GEQ 4 (
    echo     [PASS] RAM is %ram_gb% GB ^(Minimum: 4 GB^)
) else (
    echo     [FAIL] RAM is %ram_gb% GB ^(Minimum: 4 GB^)
    set "fail=1"
)

:: 4. Disk Space Check (Requires >= 64GB on OS Drive)
echo [*] Checking C: Drive Capacity...
for /f %%D in ('powershell -command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='C:'\").Size / 1GB)" 2^>nul') do set disk_gb=%%D
if %disk_gb% GEQ 64 (
    echo     [PASS] OS Drive is %disk_gb% GB ^(Minimum: 64 GB^)
) else (
    echo     [FAIL] OS Drive is %disk_gb% GB ^(Minimum: 64 GB^)
    set "fail=1"
)

:: 5. TPM 2.0 Check
echo [*] Checking Trusted Platform Module (TPM)...
for /f "usebackq tokens=*" %%T in (`powershell -command "(Get-WmiObject -Namespace root\cimv2\security\microsofttpm -Class Win32_Tpm).SpecVersion" 2^>nul`) do set tpm_ver=%%T
if "%tpm_ver%"=="" set tpm_ver=Not Found
echo %tpm_ver% | findstr "2.0" >nul
if %errorlevel%==0 (
    echo     [PASS] TPM Version: %tpm_ver%
) else (
    echo     [FAIL] TPM Version: %tpm_ver% ^(Requires 2.0^)
    set "fail=1"
)

:: 6. Secure Boot Check
echo [*] Checking Secure Boot Status...
for /f "usebackq tokens=*" %%B in (`powershell -command "Confirm-SecureBootUEFI" 2^>nul`) do set secure_boot=%%B
if /I "%secure_boot%"=="True" (
    echo     [PASS] Secure Boot is Supported and Enabled.
) else if /I "%secure_boot%"=="False" (
    echo     [WARN] Secure Boot is Supported but Disabled. ^(Needs to be enabled in BIOS^)
    set "fail=1"
) else (
    echo     [FAIL] Secure Boot is Unsupported on this system.
    set "fail=1"
)

echo.
echo ===============================================================================
if defined fail (
    color 0C
    echo   RESULT: [INCOMPATIBLE] This PC does NOT meet Windows 11 requirements.
) else (
    color 0A
    echo   RESULT: [COMPATIBLE] This PC meets the basic Windows 11 requirements!
)
echo ===============================================================================
echo.
pause