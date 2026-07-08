@echo off
title Remove Windows.old (Full Clean Script)
color 0A

echo ==========================================
echo   Windows.old Full Removal Script
echo ==========================================
echo.

:: ตรวจสอบสิทธิ์ Admin
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] กรุณา Run as Administrator
    pause
    exit
)

:: ตรวจสอบว่าโฟลเดอร์มีอยู่หรือไม่
if not exist C:\Windows.old (
    echo [INFO] ไม่พบโฟลเดอร์ Windows.old
    pause
    exit
)

echo [STEP 1] Take ownership...
takeown /F C:\Windows.old /R /D Y

echo [STEP 2] Set full permission...
icacls C:\Windows.old /grant Administrators:F /T

echo [STEP 3] Remove system/hidden/read-only attributes...
attrib -r -a -s -h C:\Windows.old /S /D

echo [STEP 4] Stop Windows Update Service (กันไฟล์ lock)...
net stop wuauserv >nul 2>&1

echo [STEP 5] Delete Windows.old ...
rd /s /q C:\Windows.old

:: เผื่อยังมี residual
if exist C:\Windows.old (
    echo [WARN] ลบไม่หมด กำลัง retry...
    del /f /s /q C:\Windows.old\* >nul 2>&1
    rd /s /q C:\Windows.old
)

:: เริ่ม service คืน
net start wuauserv >nul 2>&1

echo.
if not exist C:\Windows.old (
    echo [SUCCESS] ลบ Windows.old เรียบร้อยแล้ว ✅
) else (
    echo [FAILED] ยังมีบางไฟล์ลบไม่ได้ ❌
    echo แนะนำให้ Reboot แล้วรันใหม่
)

echo.
pause