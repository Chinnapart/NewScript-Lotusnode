@echo off
title Ultra Fast Remove Windows.old
color 0A

echo ====================================================
echo         ULTRA FAST REMOVE WINDOWS.OLD
echo ====================================================
echo.

:: =========================
:: CHECK ADMIN
:: =========================
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] กรุณา Run as Administrator
    pause
    exit
)

:: =========================
:: CHECK FOLDER
:: =========================
if not exist C:\Windows.old (
    echo [INFO] ไม่พบ Folder Windows.old
    pause
    exit
)

:: =========================
:: CREATE EMPTY FOLDER
:: =========================
echo [1/5] Creating temp empty folder...
if not exist C:\empty mkdir C:\empty

echo.

:: =========================
:: SHOW FILE COUNT
:: =========================
echo [2/5] Counting files...
for /f %%A in ('dir /s /a-d /b "C:\Windows.old" ^| find /c /v ""') do set COUNT=%%A

echo Total Files: %COUNT%
echo.

:: =========================
:: FAST DELETE
:: =========================
echo [3/5] Processing delete...
echo Please wait...
echo.

robocopy C:\empty C:\Windows.old /MIR /MT:64 /R:0 /W:0 /NFL /NDL /NP

echo.

:: =========================
:: REMOVE ROOT FOLDER
:: =========================
echo [4/5] Removing root folder...

rd /s /q C:\Windows.old

:: =========================
:: CLEAN TEMP
:: =========================
echo [5/5] Cleaning temp files...

rd /s /q C:\empty

echo.
echo ====================================================
echo                    COMPLETED
echo ====================================================

if exist C:\Windows.old (
    echo [WARNING] ยังมีบางไฟล์ลบไม่ได้
    echo แนะนำ Restart แล้วรันใหม่
) else (
    echo [SUCCESS] Windows.old ถูกลบเรียบร้อย ✅
)

echo.
pause