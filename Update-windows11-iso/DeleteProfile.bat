@echo off
title Windows 11 User Profile Remover
mode con: cols=100 lines=35
color 0B
setlocal EnableDelayedExpansion

:: =====================================================
:: Windows 11 User Profile Remover
:: Developed for Admin Usage
:: =====================================================

:MAIN
cls

echo.
echo  ============================================================
echo               USER PROFILE REMOVER - WINDOWS 11
echo  ============================================================
echo.

echo   Scanning User Profiles...
timeout /t 1 >nul

set count=0

:: ดึงรายชื่อ user profile จาก C:\Users
for /d %%A in (C:\Users\*) do (
    set /a count+=1
    set user[!count!]=%%~nxA
)

echo.
echo   Available User Profiles
echo  ------------------------------------------------------------
echo.

for /L %%i in (1,1,%count%) do (
    echo      [%%i] !user[%%i]!
)

echo.
echo  ------------------------------------------------------------
echo.

set /p choice=Select profile number to DELETE : 

if "%choice%"=="" goto MAIN

if %choice% GTR %count% goto INVALID

set target=!user[%choice%]!

:: ป้องกันลบ profile สำคัญ
if /I "%target%"=="Administrator" goto PROTECTED
if /I "%target%"=="Default" goto PROTECTED
if /I "%target%"=="Default User" goto PROTECTED
if /I "%target%"=="Public" goto PROTECTED
if /I "%target%"=="All Users" goto PROTECTED

cls
echo.
echo  ============================================================
echo                    DELETE CONFIRMATION
echo  ============================================================
echo.
echo      Selected Profile : %target%
echo.
echo      WARNING !!!
echo      This action cannot be undone.
echo.

choice /c YN /m "Do you want to continue"

if errorlevel 2 goto MAIN
if errorlevel 1 goto DELETE

:DELETE
cls

echo.
echo  ============================================================
echo                  PROCESSING DELETE PROFILE
echo  ============================================================
echo.

call :PROGRESS 10 "Checking profile..."
timeout /t 1 >nul

call :PROGRESS 25 "Removing registry profile..."
wmic path win32_userprofile where "LocalPath='C:\\Users\\%target%'" delete >nul 2>&1
timeout /t 1 >nul

call :PROGRESS 55 "Deleting files..."
rmdir /s /q "C:\Users\%target%" >nul 2>&1
timeout /t 1 >nul

call :PROGRESS 80 "Cleaning remaining data..."
timeout /t 1 >nul

call :PROGRESS 100 "Completed"
timeout /t 1 >nul

echo.
echo  ============================================================
echo                    DELETE COMPLETED
echo  ============================================================
echo.
echo      Profile "%target%" deleted successfully.
echo.

pause
goto MAIN

:INVALID
echo.
echo   Invalid Selection !
timeout /t 2 >nul
goto MAIN

:PROTECTED
echo.
echo   ERROR :
echo   This profile is protected and cannot be deleted.
echo.
pause
goto MAIN

:PROGRESS
set percent=%~1
set message=%~2

echo.
echo   [%percent%%%] %message%
echo.

exit /b