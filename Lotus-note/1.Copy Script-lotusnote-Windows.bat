@echo off
title Lotus Notes Data Backup (SHIN)
color 0A

echo ====================================
echo   Lotus Notes Data Backup Script
echo ====================================
echo.
echo Current User: %USERNAME%
echo.

REM กำหนด Source และ Destination
set "SOURCE=%LOCALAPPDATA%\Lotus\Notes\Data"
set "DESTINATION=\\rmt-sv091\ShareNotes\%COMPUTERNAME%_%USERNAME%"

REM ตรวจสอบว่า Source folder มีอยู่หรือไม่
if not exist "%SOURCE%" (
    echo ERROR: Source folder not found!
    echo Path: %SOURCE%
    echo.
    echo Please check if Lotus Notes is installed.
    pause
    exit /b 1
)

REM ตรวจสอบว่าเข้าถึง Network share ได้หรือไม่
echo Check network connection..
ping rmt-sv091 -n 1 -w 1000 >nul
if errorlevel 1 (
    echo ERROR: Cannot connect to rmt-sv091
    echo Please check network connection.
    pause
    exit /b 1
)

REM แสดงข้อมูล
echo Source     : %SOURCE%
echo Destination: %DESTINATION%
echo.
echo Starting backup...
echo.

REM Copy ข้อมูล
xcopy "%SOURCE%\*.*" "%DESTINATION%\" /E /I /H /Y /C /R

REM ตรวจสอบผลลัพธ์
if errorlevel 1 (
    echo.
    echo ERROR: Backup failed!
    echo Please check permissions and try again.
) else (
    echo.
    echo ====================================
    echo   Backup completed successfully!
    echo ====================================
    echo.
    echo Backup location: %DESTINATION%
)

echo.
echo Press any key to exit...
pause >nul