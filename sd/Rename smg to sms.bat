@echo off
setlocal DisableDelayedExpansion
rem Renames every .smg game in a folder and all its subfolders to .sms. Nothing else is touched.
rem Double-click it to search the folder it sits in, or drag another folder onto it.
rem A MEGA folder at the top (the EverDrive's own) is skipped, so it is safe at the root of an SD card.
title EverSystem: .smg to .sms
set "D=%~1"
if "%~1"=="" set "D=%~dp0."
pushd "%D%" 2>nul || (echo Can't open that folder. Put this file inside it and double-click it instead. & pause & exit /b 1)
echo This puts the original .sms names back. EverSystem will not play them until they are .smg again.
echo.
echo Hunting for .smg files in:
echo   "%CD%"
echo and all its subfolders...
set /a N=0, DONE=0
set "MODE=count"
call :hunt
if %N%==0 echo None found. Nothing changed. & popd & pause & exit /b 0
echo.
echo Found %N%. They will be renamed to .sms, not copied.
echo.
set "OK="
set /p "OK=Type Y and press Enter to go ahead: "
if /i not "%OK%"=="Y" echo Nothing changed. & popd & pause & exit /b 0
set "MODE=rename"
call :hunt
set /a LEFT=N-DONE
echo.
echo Finished. %DONE% renamed, %LEFT% left alone.
popd
pause
exit /b 0

:hunt
for %%F in (*.smg) do if /i "%%~xF"==".smg" call :%MODE%
if %MODE%==rename for %%F in (*.smg) do if /i "%%~xF"==".smg" if exist "%%~nF.sms" (echo Left alone, .sms already exists: "%%F") else ren "%%F" "%%~nF.sms" && set /a DONE+=1
for /d %%S in (*) do if /i not "%%S"=="MEGA" pushd "%%S" && (call :tree & popd)
exit /b 0

:tree
if %MODE%==count for /r %%F in (*.smg) do if /i "%%~xF"==".smg" set /a N+=1
if %MODE%==rename for /r %%F in (*.smg) do if /i "%%~xF"==".smg" if exist "%%~dpnF.sms" (echo Left alone, .sms already exists: "%%~nxF") else ren "%%F" "%%~nF.sms" && set /a DONE+=1
exit /b 0

:count
set /a N+=1
:rename
exit /b 0
