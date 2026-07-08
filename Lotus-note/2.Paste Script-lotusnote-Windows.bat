@echo off
title Lotus Notes Data Restore(SHIN)
color 0B

echo ====================================
echo  Lotus Notes Data Restore Script
echo ====================================
echo.
echo Current User: %USERNAME%
echo.

REM กำหนด Source และ Destination
set "NETWORK_PATH=\\rmt-sv091\ShareNotes"
set "DESTINATION=%LOCALAPPDATA%\Lotus\Notes\Data"

REM ตรวจสอบว่าเข้าถึง Network share ได้หรือไม่
echo Checking network connection...
ping rmt-sv091 -n 1 -w 1000 >nul
if errorlevel 1 (
    echo ERROR: Cannot connect to rmt-sv091
    echo Please check network connection.
    pause
    exit /b 1
)

REM ตรวจสอบว่า Network path มีอยู่หรือไม่
if not exist "%NETWORK_PATH%" (
    echo ERROR: Network path not found!
    echo Path: %NETWORK_PATH%
    pause
    exit /b 1
)

echo.
echo ====================================
echo Available Backup Folders:
echo ====================================
echo.

REM แสดงรายการ folder และเก็บไว้ในไฟล์ชั่วคราว
dir "%NETWORK_PATH%" /b /ad > "%TEMP%\folder_list.txt"

REM เปิด delayed expansion เพื่อให้แสดงค่าตัวแปรใน loop ได้
setlocal enabledelayedexpansion

REM แสดงรายการพร้อมหมายเลข
set count=0
for /f "delims=" %%i in (%TEMP%\folder_list.txt) do (
    set /a count+=1
    echo [!count!] %%i
    set "folder!count!=%%i"
)

if %count%==0 (
    echo No backup folders found!
    del "%TEMP%\folder_list.txt"
    pause
    exit /b 1
)

echo.
echo ====================================
set /p choice="Please select folder number (1-%count%): "

REM ตรวจสอบ input
if not defined folder%choice% (
    echo Invalid selection!
    del "%TEMP%\folder_list.txt"
    pause
    exit /b 1
)

REM เรียกใช้ตัวแปร folder ที่เลือก
call set "SELECTED_FOLDER=%%folder%choice%%%"
set "SOURCE=%NETWORK_PATH%\%SELECTED_FOLDER%"

echo.
echo ====================================
echo Restore Information:
echo ====================================
echo Source     : %SOURCE%
echo Destination: %DESTINATION%
echo.
echo WARNING: This will overwrite existing data!
echo.
set /p confirm="Are you sure you want to continue? (Y/N): "

if /i not "%confirm%"=="Y" (
    echo.
    echo Restore cancelled.
    del "%TEMP%\folder_list.txt"
    pause
    exit /b 0
)

echo.
echo Starting restore...
echo.

REM สร้าง destination folder ถ้ายังไม่มี
if not exist "%DESTINATION%" mkdir "%DESTINATION%"

REM Copy ข้อมูล
xcopy "%SOURCE%\*.*" "%DESTINATION%\" /E /I /H /Y /C /R

REM ลบไฟล์ชั่วคราว
del "%TEMP%\folder_list.txt"

REM ตรวจสอบผลลัพธ์
if errorlevel 1 (
    echo.
    echo ERROR: Restore failed!
    echo Please check permissions and try again.
) else (
    echo.
    echo ====================================
    echo  Restore completed successfully!
    echo ====================================
    echo.
    echo Data restored to: %DESTINATION%
)

echo.
echo Press any key to exit...
pause >nul
```

**คุณสมบัติ:**

1. ✅ แสดงรายการ folder ทั้งหมดใน Network share
2. ✅ ให้เลือกหมายเลข folder ที่ต้องการ restore
3. ✅ ยืนยันก่อน restore (ป้องกันเขียนทับผิด)
4. ✅ รองรับทุก user ด้วย `%LOCALAPPDATA%`
5. ✅ ตรวจสอบ network connection
6. ✅ แสดง error message ที่ชัดเจน

**ตัวอย่างการใช้งาน:**
```
====================================
Available Backup Folders:
====================================

[1] DESKTOP-ABC123_John
[2] LAPTOP-XYZ789_Mary
[3] PC-DEF456_RMT215895

====================================
Please select folder number (1-3): 3

====================================
Restore Information:
====================================
Source     : \\rmt-sv091\ShareNotes\PC-DEF456_RMT215895
Destination: C:\Users\CurrentUser\AppData\Local\Lotus\Notes\Data

WARNING: This will overwrite existing data!

Are you sure you want to continue? (Y/N):