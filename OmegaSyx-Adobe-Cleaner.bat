@echo off
setlocal EnableExtensions

:: ================================================================
::  OmegaSyx's Adobe Cleaner  -  version 1.1.0
::  (c) 2026 OmegaSyx. MIT License (see LICENSE).
::
::  Removes what Adobe software leaves behind after you uninstall
::  it. Shows you everything first, deletes only after you type YES.
::
::  Not affiliated with, endorsed by, or supported by Adobe Inc.
::  "Adobe" and "Acrobat" are trademarks of Adobe Inc., used here
::  only to describe what this script cleans up.
::
::  It NEVER deletes your own work: "Documents\Adobe" and
::  "Creative Cloud Files" are only reported, never touched.
::  Registry keys are backed up to .reg files before deleting.
:: ================================================================

set "APPNAME=OmegaSyx's Adobe Cleaner"
set "VERSION=1.1.0"
title %APPNAME% %VERSION%
color 0B

:: ---- Must run as administrator ----
net session >nul 2>&1
if errorlevel 1 goto need_admin

set "PF86=%ProgramFiles(x86)%"
set "CPF86=%CommonProgramFiles(x86)%"
set "BACKUP=%~dp0Adobe-Cleanup-Backup"
set "HIVE=HKU\OmegaSyxCleanup"
set /a FOUND=0
set /a REGN=0
set /a INSTALLED=0
set "REGTAG="

:: In case an earlier run was interrupted while another account's
:: registry was loaded, unload it quietly.
reg unload "%HIVE%" >nul 2>&1

echo.
echo  ==============================================================
echo    %APPNAME%   v%VERSION%
echo  ==============================================================
echo.
echo   Only run this if you have uninstalled ALL Adobe programs,
echo   including Acrobat Reader. Anything Adobe still installed
echo   will break.
echo.

:: ---- Safety check: does Windows still list Adobe programs? ----
call :scanuninstall "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"
call :scanuninstall "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall"
call :scanuninstall "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall"
if %INSTALLED% GTR 0 goto installed_warning

:after_check
echo   Step 1: scanning. Nothing is deleted yet.
echo.

set "MODE=SCAN"
call :sweep

echo.
echo  --------------------------------------------------------------
echo   Your own files (these are NEVER deleted, check them yourself):
echo  --------------------------------------------------------------
for /d %%U in ("%SystemDrive%\Users\*") do call :keepcheck "%%~fU"
echo.

if %FOUND%==0 goto all_clean

echo  ==============================================================
echo   Found %FOUND% Adobe leftover item(s), listed above.
echo  ==============================================================
echo.
set "ANSWER="
set /p "ANSWER=  Type YES to delete them all (anything else cancels): "
if /i not "%ANSWER%"=="YES" goto cancelled

echo.
echo   Step 2: closing Adobe programs and deleting...
echo.
if not exist "%BACKUP%\" mkdir "%BACKUP%"
call :killall
set "MODE=DELETE"
call :sweep

echo.
echo  ==============================================================
echo   Done.
echo   Registry backups are in:
echo     %BACKUP%
echo   See the README for how to restore one if you ever need to.
echo   If anything said "locked", restart your PC and run this
echo   file again to finish the job.
echo  ==============================================================
echo.
pause
exit /b 0


:: ================================================================
::  THE SWEEP: everything to look for. Same list used for both
::  scanning and deleting, so what you see is what gets deleted.
:: ================================================================
:sweep
set "LASTTASK="

echo   -- Services --
call :service AdobeARMservice
call :service AGSService
call :service AGMService
call :service AdobeUpdateService
call :service AdobeFlashPlayerUpdateSvc

echo   -- Scheduled tasks --
for /f "tokens=1 delims=," %%T in ('schtasks /query /fo csv /nh 2^>nul ^| findstr /i "adobe"') do call :task %%T

echo   -- Startup entries --
call :runval "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "Adobe ARM"
call :runval "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "Adobe Creative Cloud"
call :runval "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "AdobeAAMUpdater-1.0"
call :runval "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "AdobeGCInvoker-1.0"
call :runval "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "Acrobat Assistant 8.0"
call :runval "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "Adobe ARM"
call :runval "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "Adobe Creative Cloud"
call :runval "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "AdobeAAMUpdater-1.0"
call :runval "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "AdobeGCInvoker-1.0"
call :runval "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run" "Acrobat Assistant 8.0"
call :runval "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" "Adobe Creative Cloud"
call :runval "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" "CCXProcess"

echo   -- Program folders --
call :folder "%ProgramFiles%\Adobe"
call :folder "%PF86%\Adobe"
call :folder "%CommonProgramFiles%\Adobe"
call :folder "%CPF86%\Adobe"
call :folder "%ProgramData%\Adobe"

echo   -- Start Menu and desktop shortcuts --
for /d %%F in ("%ProgramData%\Microsoft\Windows\Start Menu\Programs\Adobe*") do call :folder "%%~fF"
for %%F in ("%ProgramData%\Microsoft\Windows\Start Menu\Programs\Adobe*.lnk") do call :file "%%~fF"
for %%F in ("%PUBLIC%\Desktop\Adobe*.lnk") do call :file "%%~fF"
for %%F in ("%PUBLIC%\Desktop\Acrobat*.lnk") do call :file "%%~fF"

echo   -- Per-user settings and caches (every account on this PC) --
for /d %%U in ("%SystemDrive%\Users\*") do call :usersweep "%%~fU"

echo   -- Registry: this PC and your account --
call :regkey "HKCU\Software\Adobe"
call :regkey "HKLM\SOFTWARE\Adobe"
call :regkey "HKLM\SOFTWARE\WOW6432Node\Adobe"

echo   -- Registry: other accounts on this PC --
for /d %%U in ("%SystemDrive%\Users\*") do call :otheruser "%%~fU"
goto :eof


:usersweep
call :folder "%~1\AppData\Roaming\Adobe"
call :folder "%~1\AppData\Local\Adobe"
call :folder "%~1\AppData\LocalLow\Adobe"
call :folder "%~1\AppData\Roaming\com.adobe.dunamis"
call :folder "%~1\AppData\Local\Temp\Adobe"
for /d %%F in ("%~1\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Adobe*") do call :folder "%%~fF"
for %%F in ("%~1\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Adobe*.lnk") do call :file "%%~fF"
for %%F in ("%~1\Desktop\Adobe*.lnk") do call :file "%%~fF"
for %%F in ("%~1\OneDrive\Desktop\Adobe*.lnk") do call :file "%%~fF"
goto :eof


:: Each account has its own registry file (NTUSER.DAT). Windows only
:: opens it while that person is signed in, so we open it ourselves,
:: clean it, and close it again.
:otheruser
if /i "%~1"=="%USERPROFILE%" goto :eof
if not exist "%~1\NTUSER.DAT" goto :eof
reg load "%HIVE%" "%~1\NTUSER.DAT" >nul 2>&1
if errorlevel 1 goto otheruser_busy
set "REGTAG=%~nx1-"
call :regkey "%HIVE%\Software\Adobe" "%~nx1: Software\Adobe"
call :runval "%HIVE%\Software\Microsoft\Windows\CurrentVersion\Run" "Adobe Creative Cloud" "%~nx1: "
call :runval "%HIVE%\Software\Microsoft\Windows\CurrentVersion\Run" "CCXProcess" "%~nx1: "
set "REGTAG="
reg unload "%HIVE%" >nul 2>&1
if errorlevel 1 timeout /t 2 /nobreak >nul
reg unload "%HIVE%" >nul 2>&1
goto :eof
:otheruser_busy
if /i "%MODE%"=="DELETE" goto :eof
echo      [skipped]  %~nx1 is signed in right now. Sign them out and run again to include them.
goto :eof


:: ================================================================
::  HELPERS: each one either lists (SCAN) or deletes (DELETE)
:: ================================================================

:folder
if not exist "%~1\" goto :eof
if /i "%MODE%"=="DELETE" goto folder_del
echo      [folder]   %~1
set /a FOUND+=1
goto :eof
:folder_del
rd /s /q "%~1" >nul 2>&1
if exist "%~1\" goto folder_locked
echo      [deleted]  %~1
goto :eof
:folder_locked
echo      [locked]   %~1  - partly removed, restart and run again
goto :eof


:file
if not exist "%~1" goto :eof
if /i "%MODE%"=="DELETE" goto file_del
echo      [shortcut] %~1
set /a FOUND+=1
goto :eof
:file_del
del /f /q "%~1" >nul 2>&1
echo      [deleted]  %~1
goto :eof


:service
sc query "%~1" >nul 2>&1
if errorlevel 1 goto :eof
if /i "%MODE%"=="DELETE" goto service_del
echo      [service]  %~1
set /a FOUND+=1
goto :eof
:service_del
sc stop "%~1" >nul 2>&1
sc delete "%~1" >nul 2>&1
echo      [removed]  service %~1
goto :eof


:: Windows lists a task once per trigger, so skip repeats in a row.
:task
if /i "%~1"=="%LASTTASK%" goto :eof
set "LASTTASK=%~1"
schtasks /query /tn "%~1" >nul 2>&1
if errorlevel 1 goto :eof
if /i "%MODE%"=="DELETE" goto task_del
echo      [task]     %~1
set /a FOUND+=1
goto :eof
:task_del
schtasks /delete /tn "%~1" /f >nul 2>&1
echo      [removed]  task %~1
goto :eof


:: %1 = key, %2 = value name, %3 = optional label shown before the name
:runval
reg query "%~1" /v "%~2" >nul 2>&1
if errorlevel 1 goto :eof
if /i "%MODE%"=="DELETE" goto runval_del
echo      [startup]  %~3%~2
set /a FOUND+=1
goto :eof
:runval_del
reg delete "%~1" /v "%~2" /f >nul 2>&1
echo      [removed]  startup entry %~3%~2
goto :eof


:: %1 = key, %2 = optional friendlier name to show
:regkey
reg query "%~1" >nul 2>&1
if errorlevel 1 goto :eof
set "LBL=%~2"
if not defined LBL set "LBL=%~1"
if /i "%MODE%"=="DELETE" goto regkey_del
echo      [registry] %LBL%
set /a FOUND+=1
goto :eof
:regkey_del
set /a REGN+=1
reg export "%~1" "%BACKUP%\registry-backup-%REGTAG%%REGN%.reg" /y >nul 2>&1
reg delete "%~1" /f >nul 2>&1
echo      [removed]  %LBL%  (backed up first)
goto :eof


:scanuninstall
for /f "tokens=1,2,*" %%A in ('reg query "%~1" /s /v DisplayName 2^>nul ^| findstr /i "adobe acrobat"') do if /i "%%A"=="DisplayName" call :appfound "%%C"
goto :eof
:appfound
if not %INSTALLED%==0 goto appfound_line
echo  --------------------------------------------------------------
echo   WARNING: Windows still lists these Adobe programs as installed:
echo  --------------------------------------------------------------
:appfound_line
echo      - %~1
set /a INSTALLED+=1
goto :eof


:keepcheck
if exist "%~1\Documents\Adobe\" echo      [your files] %~1\Documents\Adobe
if exist "%~1\OneDrive\Documents\Adobe\" echo      [your files] %~1\OneDrive\Documents\Adobe
if exist "%~1\Creative Cloud Files\" echo      [your files] %~1\Creative Cloud Files
goto :eof


:killall
for %%P in ("Creative Cloud.exe" "Adobe Desktop Service.exe" "AdobeIPCBroker.exe" "CCLibrary.exe" "CCXProcess.exe" "CoreSync.exe" "AdobeUpdateService.exe" "armsvc.exe" "AGSService.exe" "AGMService.exe" "AdobeCollabSync.exe" "AcroRd32.exe" "Acrobat.exe" "AdobeARM.exe" "AdobeNotificationClient.exe") do taskkill /f /im %%P >nul 2>&1
goto :eof


:: ================================================================
:installed_warning
echo.
echo   If you are still using any of these, close this window now:
echo   cleaning will break them.
echo.
echo   If you already uninstalled them, these are probably just
echo   leftover entries in Windows' app list. Adobe's free
echo   "Creative Cloud Cleaner Tool" removes those properly.
echo.
set "ANSWER="
set /p "ANSWER=  Type IGNORE to continue anyway (anything else cancels): "
if /i not "%ANSWER%"=="IGNORE" goto cancelled
echo.
goto after_check

:need_admin
echo.
echo   This needs administrator rights.
echo   Close this window, right-click the file and pick
echo   "Run as administrator".
echo.
pause
exit /b 1

:all_clean
echo  ==============================================================
echo   No Adobe leftovers found. Your PC is already clean.
echo  ==============================================================
echo.
pause
exit /b 0

:cancelled
echo.
echo   Cancelled. Nothing was deleted.
echo.
pause
exit /b 0
