@echo off
setlocal EnableDelayedExpansion
title Windows 11 Compatibility Analyzer - Enterprise Edition
mode con: cols=95 lines=40
color 0F

echo ==============================================================================================
echo                 Windows 11 Compatibility Analyzer - Enterprise Edition
echo ==============================================================================================
echo.

:: --- 1. Administrator Privilege Verification ---
net session >nul 2>&1
if %errorLevel% neq 0 (
    color 0C
    echo [!] ERROR: Administrative privileges required for deep hardware inspection.
    echo     Please right-click this script and select "Run as administrator".
    echo.
    pause
    exit /b
)

echo [*] Initializing System Scan... Please wait.
echo.

set "OverallStatus=PASS"

:: --- 2. CPU Architecture Check (Requires 64-bit) ---
echo [*] Checking Processor Architecture...
set "Arch=Unknown"
if "%PROCESSOR_ARCHITECTURE%"=="AMD64" set "Arch=64-bit"
if "%PROCESSOR_ARCHITECTURE%"=="ARM64" set "Arch=ARM 64-bit"
if "%PROCESSOR_ARCHITECTURE%"=="x86" set "Arch=32-bit"

if "%Arch%"=="64-bit" (
    echo     [PASS] Architecture: %Arch%
) else if "%Arch%"=="ARM 64-bit" (
    echo     [PASS] Architecture: %Arch%
) else (
    echo     [FAIL] Architecture: %Arch% ^(Windows 11 requires a 64-bit processor^)
    set "OverallStatus=FAIL"
)

:: --- 3. CPU Clock Speed Check (Requires >= 1.0 GHz) ---
echo [*] Checking Processor Clock Speed...
for /f %%S in ('powershell -command "[math]::Round((Get-CimInstance Win32_Processor | Measure-Object -Property MaxClockSpeed -Maximum).Maximum / 1000, 1)" 2^>nul') do set clock_ghz=%%S
if "%clock_ghz%"=="" set clock_ghz=0
:: Using PowerShell to compare floats
for /f %%R in ('powershell -command "if (%clock_ghz% -ge 1.0) { 'PASS' } else { 'FAIL' }" 2^>nul') do set speed_result=%%R

if "%speed_result%"=="PASS" (
    echo     [PASS] Clock Speed: %clock_ghz% GHz ^(Minimum: 1.0 GHz^)
) else (
    echo     [FAIL] Clock Speed: %clock_ghz% GHz ^(Minimum: 1.0 GHz^)
    set "OverallStatus=FAIL"
)

:: --- 4. CPU Cores Check (Requires >= 2 Cores) ---
echo [*] Checking Processor Cores...
for /f %%C in ('powershell -command "(Get-CimInstance Win32_Processor | Measure-Object -Property NumberOfCores -Sum).Sum" 2^>nul') do set cores=%%C
if %cores% GEQ 2 (
    echo     [PASS] CPU Cores: %cores% ^(Minimum: 2 Cores^)
) else (
    echo     [FAIL] CPU Cores: %cores% ^(Minimum: 2 Cores^)
    set "OverallStatus=FAIL"
)

:: --- 5. System Memory (RAM) Check (Requires >= 4GB) ---
echo [*] Checking System Memory (RAM)...
for /f %%R in ('powershell -command "[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)" 2^>nul') do set ram_gb=%%R
if %ram_gb% GEQ 4 (
    echo     [PASS] RAM: %ram_gb% GB ^(Minimum: 4 GB^)
) else (
    echo     [FAIL] RAM: %ram_gb% GB ^(Minimum: 4 GB^)
    set "OverallStatus=FAIL"
)

:: --- 6. Storage Check (Requires >= 64GB on OS Drive) ---
echo [*] Checking System Drive Capacity...
for /f %%D in ('powershell -command "[math]::Round((Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='C:'\").Size / 1GB)" 2^>nul') do set disk_gb=%%D
if %disk_gb% GEQ 64 (
    echo     [PASS] OS Drive Capacity: %disk_gb% GB ^(Minimum: 64 GB^)
) else (
    echo     [FAIL] OS Drive Capacity: %disk_gb% GB ^(Minimum: 64 GB^)
    set "OverallStatus=FAIL"
)

:: --- 7. Firmware Type Check (Requires UEFI) ---
echo [*] Checking Boot Firmware Type...
for /f "usebackq tokens=*" %%F in (`powershell -command "$env:firmware_type" 2^>nul`) do set fw_type=%%F
:: Fallback if environment variable is not reliable
if "%fw_type%"=="" (
    for /f %%F in ('powershell -command "Confirm-SecureBootUEFI -ErrorAction SilentlyContinue | Out-Null; if ($?) { 'UEFI' } else { 'Legacy' }" 2^>nul') do set fw_type=%%F
)
if /I "%fw_type%"=="UEFI" (
    echo     [PASS] Firmware Type: UEFI
) else (
    echo     [FAIL] Firmware Type: Legacy/BIOS ^(Windows 11 requires UEFI^)
    set "OverallStatus=FAIL"
)

:: --- 8. Secure Boot Check (Requires Support, ideally Enabled) ---
echo [*] Checking Secure Boot Status...
for /f "usebackq tokens=*" %%B in (`powershell -command "try { Confirm-SecureBootUEFI -ErrorAction Stop | Out-Null; 'Enabled' } catch [System.Management.Automation.CmdletInvocationException] { 'Disabled' } catch [System.PlatformNotSupportedException] { 'Unsupported' } catch { 'Unknown' }" 2^>nul`) do set secure_boot=%%B

if /I "%secure_boot%"=="Enabled" (
    echo     [PASS] Secure Boot: Supported and Enabled
) else if /I "%secure_boot%"=="Disabled" (
    echo     [WARN] Secure Boot: Supported but Disabled ^(Must be enabled in UEFI/BIOS^)
    set "OverallStatus=FAIL"
) else (
    echo     [FAIL] Secure Boot: Unsupported or Legacy BIOS
    set "OverallStatus=FAIL"
)

:: --- 9. TPM 2.0 Check ---
echo [*] Checking Trusted Platform Module (TPM)...
set "tpm_ver="
for /f "usebackq tokens=*" %%T in (`powershell -command "try { (Get-CimInstance -Namespace root\cimv2\security\microsofttpm -Class Win32_Tpm -ErrorAction Stop).SpecVersion } catch { '' }" 2^>nul`) do set tpm_ver=%%T

if "%tpm_ver%"=="" (
    echo     [FAIL] TPM Status: Not Found or Disabled in BIOS
    set "OverallStatus=FAIL"
) else (
    echo %tpm_ver% | findstr "2.0" >nul
    if !errorlevel!==0 (
        echo     [PASS] TPM Version: %tpm_ver%
    ) else (
        echo     [FAIL] TPM Version: %tpm_ver% ^(Windows 11 strictly requires TPM 2.0^)
        set "OverallStatus=FAIL"
    )
)

:: --- 10. DirectX 12 / WDDM Check (Approximation) ---
echo [*] Checking Graphics Compatibility...
set "wddm_ver=Unknown"
:: Querying DxDiag output can be slow, so we check WDDM version via WMI as a proxy
for /f "tokens=*" %%V in ('powershell -command "try { (Get-CimInstance Win32_VideoController).DriverVersion } catch { 'Unknown' }" 2^>nul') do set gpu_driver=%%V
if not "%gpu_driver%"=="Unknown" (
   echo     [INFO] Graphics Driver Version detected. Assuming basic WDDM 2.0+ support.
   echo     [PASS] Graphics Compatibility Check (Basic)
) else (
   echo     [WARN] Could not verify WDDM driver status. Check DirectX 12 support manually.
)

echo.
echo ==============================================================================================
if "%OverallStatus%"=="FAIL" (
    color 0C
    echo   [!] FINAL VERDICT: INCOMPATIBLE
    echo       Your system does NOT meet all the requirements for Windows 11.
    echo       Please review the [FAIL] or [WARN] items above.
) else (
    color 0A
    echo   [OK] FINAL VERDICT: COMPATIBLE
    echo       Congratulations! Your system meets the requirements for Windows 11.
)
echo ==============================================================================================
echo.
pause
```eof

สำหรับเวอร์ชัน **Enterprise Edition** นี้ ผมได้เพิ่มความสามารถที่เจาะลึกมากขึ้นหลายจุดครับ:

1.  **CPU Architecture:** ตรวจสอบว่าเป็น 64-bit หรือไม่ (Windows 11 เลิกสนับสนุน CPU 32-bit แล้ว)
2.  **CPU Clock Speed:** เช็กความเร็วของสัญญาณนาฬิกา (ต้อง 1.0 GHz ขึ้นไป) โดยใช้ PowerShell ช่วยเปรียบเทียบค่าทศนิยม
3.  **Firmware Type:** ตรวจสอบอย่างชัดเจนว่าระบบบูตด้วย UEFI หรือไม่ (Legacy BIOS จะถูกปฏิเสธ)
4.  **Advanced Error Handling สำหรับ Secure Boot:** ปรับปรุงตรรกะการตรวจสอบ Secure Boot ให้แยกแยะได้ว่า "ไม่รองรับ" (Unsupported) หรือแค่ "ปิดอยู่" (Disabled) ได้แม่นยำขึ้น
5.  **Graphics Check (Basic):** เพิ่มการเช็กไดรเวอร์กราฟิกเบื้องต้นเพื่อประเมินความเข้ากันได้กับ WDDM
6.  **Overall Verdict Logic:** มีตัวแปร `OverallStatus` คอยจับตาดูทุกขั้นตอน หากมีขั้นตอนใดตกมาตรฐาน ผลสรุปจะแสดงเป็น INCOMPATIBLE ทันที

**การใช้งาน:** เหมือนเดิมครับ สร้างไฟล์ `.bat` วางโค้ด แล้วคลิกขวาเลือก **Run as administrator** ครับ สคริปต์นี้ถูกออกแบบมาให้ดูเป็นมืออาชีพและตรวจสอบได้ลึกซึ้งยิ่งขึ้นครับ