@echo off
:: ตั้งค่าให้อ่านภาษาไทยและตัวอักษรพิเศษได้
chcp 65001 >nul
title Auto-Disable All Outlook Add-ins
color 0E

echo =================================================================
echo        ระบบอัตโนมัติ: ปิดการใช้งาน COM Add-ins ของ Outlook ทั้งหมด
echo =================================================================
echo.

:: ขั้นตอนที่ 1: ปิด Outlook
echo [1/3] กำลังปิดโปรแกรม Outlook ที่กำลังทำงานอยู่...
taskkill /F /IM outlook.exe >nul 2>&1
:: รอ 2 วินาทีให้แน่ใจว่าโปรแกรมปิดสนิท
timeout /t 2 >nul 

echo.
echo [2/3] กำลังสแกนหา Add-ins และทำการยกเลิกเครื่องหมายถูก (Disable)...

:: แก้ไขระดับ Current User (ผู้ใช้ปัจจุบัน - มักจะเจอ Add-ins ที่นี่เยอะที่สุด)
set "REG_CU=HKEY_CURRENT_USER\Software\Microsoft\Office\Outlook\Addins"
for /f "tokens=*" %%I in ('reg query "%REG_CU%" 2^>nul') do (
    echo   - ปิดการใช้งาน: %%I
    reg add "%%I" /v LoadBehavior /t REG_DWORD /d 0 /f >nul 2>&1
)

:: แก้ไขระดับ Local Machine (เครื่องรวม - สำหรับ Add-ins ที่ติดตั้งแบบ All Users)
set "REG_LM=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Office\Outlook\Addins"
for /f "tokens=*" %%I in ('reg query "%REG_LM%" 2^>nul') do (
    echo   - ปิดการใช้งาน (LM): %%I
    reg add "%%I" /v LoadBehavior /t REG_DWORD /d 0 /f >nul 2>&1
)

:: แก้ไขระดับ Local Machine สำหรับ Windows 64-bit / Office 32-bit
set "REG_WOW=HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Office\Outlook\Addins"
for /f "tokens=*" %%I in ('reg query "%REG_WOW%" 2^>nul') do (
    echo   - ปิดการใช้งาน (WOW64): %%I
    reg add "%%I" /v LoadBehavior /t REG_DWORD /d 0 /f >nul 2>&1
)

echo.
echo [3/3] กำลังเปิดโปรแกรม Outlook ขึ้นมาใหม่ตามปกติ...
start outlook.exe

echo.
echo =================================================================
echo  เสร็จสมบูรณ์! ตอนนี้ Add-ins ทั้งหมดถูกเอาเครื่องหมายถูกออกแล้ว
echo  คุณสามารถทดสอบใช้งาน Outlook ได้เลยครับ
echo =================================================================
echo.
pause