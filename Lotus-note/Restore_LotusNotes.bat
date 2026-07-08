@echo off
title Lotus Notes Data Restore(SHIN)
color 0B

echo ====================================
echo  Lotus Notes Data Restore Script Shin License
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
echo After restore, the source folder on server will be DELETED automatically.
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

REM ตรวจสอบผลลัพธ์ xcopy
if errorlevel 1 (
    echo.
    echo ====================================
    echo  ERROR: Restore failed!
    echo ====================================
    echo Please check permissions and try again.
    echo Server folder has NOT been deleted.
    echo.
    del "%TEMP%\folder_list.txt"
    pause
    exit /b 1
)

echo.
echo ====================================
echo  Restore completed successfully!
echo ====================================
echo.
echo Data restored to: %DESTINATION%

REM ลบ folder บน server อัตโนมัติหลัง restore สำเร็จ
echo.
echo ====================================
echo  Cleaning up server folder...
echo ====================================
echo Deleting: %SOURCE%
echo.

REM ลบ folder และ subfolder ทั้งหมดบน server
rd /s /q "%SOURCE%"

REM ตรวจสอบผลลัพธ์การลบ
if exist "%SOURCE%" (
    echo.
    echo WARNING: Failed to delete server folder!
    echo Please delete manually: %SOURCE%
    echo Reason: Insufficient permissions or files are in use.
) else (
    echo Server folder deleted successfully!
    echo Deleted: %SOURCE%
)

REM ลบไฟล์ชั่วคราว
del "%TEMP%\folder_list.txt"

echo.
echo ====================================
echo  All tasks completed!
echo ====================================
echo.
echo Press any key to exit...
pause >nul