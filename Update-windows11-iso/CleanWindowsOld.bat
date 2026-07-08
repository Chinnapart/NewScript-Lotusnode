@echo off
takeown /F C:\Windows.old\* /R /A /D Y
icacls C:\Windows.old\*.* /T /grant administrators:F
rmdir /S /Q C:\Windows.old

echo Windows.old removed.
pause