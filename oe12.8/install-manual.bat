@echo off
rem ======================================================================
rem  install-manual.bat - Installs / removes the TreeView (Procedures /
rem  Functions outline) of the 64-bit AppBuilder without the MSI.
rem
rem  Compiles src\ with compile.p and writes adeuib\_rdwind.r and
rem  adeuib\_tv64.r into %DLC%\gui\adeuib.pl (no PROPATH change needed).
rem  Before the first install it keeps:
rem    - a full copy of the library: %DLC%\gui\adeuib.pl.treeview-backup
rem    - the original _rdwind.r:     <this folder>\original\adeuib\_rdwind.r
rem  Run as Administrator if the OpenEdge folder is protected.
rem  Usage: install-manual.bat [install|remove|status]   (no args = menu)
rem ======================================================================
setlocal EnableExtensions
if "%DLC%"=="" set "DLC=C:\DLC128"
set "AB=%~dp0"
if "%AB:~-1%"=="\" set "AB=%AB:~0,-1%"
set "LIB=%DLC%\gui\adeuib.pl"
set "BAK=%DLC%\gui\adeuib.pl.treeview-backup"
set "PROLIB=%DLC%\bin\prolib.exe"
set "PROWIN=%DLC%\bin\prowin.exe"
if not exist "%PROWIN%" set "PROWIN=%DLC%\bin\prowin64.exe"

if not exist "%LIB%" (
  echo %LIB% not found. Set the DLC variable to the OpenEdge folder.
  pause & exit /b 1
)

set "ACTION=%~1"
if /i "%ACTION%"=="install" goto install
if /i "%ACTION%"=="remove"  goto remove
if /i "%ACTION%"=="status"  goto status

:menu
echo.
echo  TreeView for AppBuilder 64-bit  (DLC=%DLC%)
call :state
echo.
echo  1 - Install / update
echo  2 - Remove
echo  3 - Exit
choice /c 123 /n /m " Option: "
if errorlevel 3 exit /b 0
if errorlevel 2 goto remove
goto install

:status
call :state
exit /b 0

rem ----------------------------------------------------------------------
:install
call :check_progress || goto end_error
call :check_write    || goto end_error

echo.
echo [1/4] Compiling...
if exist "%AB%\compile.log" del "%AB%\compile.log"
"%PROWIN%" -zn -b -p "%AB%\compile.p" -param "%AB%"
if not exist "%AB%\compile.log" (
  echo   The compilation did not produce compile.log.
  goto end_error
)
type "%AB%\compile.log"
findstr /c:"RESULT=OK" "%AB%\compile.log" >nul || goto end_error

call :installed
if "%INST%"=="1" (
  echo [2/4] Already installed: keeping the original backup.
) else (
  echo [2/4] Backing up the library and the original _rdwind.r...
  copy /y "%LIB%" "%BAK%" >nul || goto end_error
  if not exist "%AB%\original\adeuib" mkdir "%AB%\original\adeuib"
  pushd "%AB%\original"
  "%PROLIB%" "%LIB%" -extract adeuib\_rdwind.r
  popd
  if not exist "%AB%\original\adeuib\_rdwind.r" (
    echo   Could not extract the original _rdwind.r.
    goto end_error
  )
)

echo [3/4] Writing into the library...
pushd "%AB%\rcode"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
if "%INST%"=="1" "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
"%PROLIB%" "%LIB%" -add adeuib\_tv64.r
popd

echo [4/4] Checking...
call :installed
if not "%INST%"=="1" goto end_error
echo.
echo  Installed. Open the AppBuilder as usual (no PROPATH change needed).
goto end_ok

rem ----------------------------------------------------------------------
:remove
call :check_progress || goto end_error
call :check_write    || goto end_error
call :installed
if not "%INST%"=="1" (
  echo  Not installed. Nothing to do.
  goto end_ok
)
if not exist "%AB%\original\adeuib\_rdwind.r" (
  echo  %AB%\original\adeuib\_rdwind.r is missing.
  echo  To restore everything, copy "%BAK%" over "%LIB%".
  goto end_error
)
pushd "%AB%\original"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
popd
"%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
call :installed
if "%INST%"=="1" goto end_error
if exist "%BAK%" del /f /q "%BAK%"
rd /s /q "%AB%\original" 2>nul
echo.
echo  Removed. The AppBuilder is back to its original behavior.
goto end_ok

rem ----------------------------------------------------------------------
:installed
set "INST=0"
"%PROLIB%" "%LIB%" -list 2>nul | findstr /r /b /i /c:"adeuib\\_tv64\.r  *[0-9]" >nul && set "INST=1"
exit /b 0

:state
call :installed
if "%INST%"=="1" (echo  State: INSTALLED) else (echo  State: not installed)
exit /b 0

:check_progress
tasklist /fi "imagename eq prowin.exe" 2>nul | find /i "prowin.exe" >nul && goto progress_open
tasklist /fi "imagename eq prowin32.exe" 2>nul | find /i "prowin32.exe" >nul && goto progress_open
tasklist /fi "imagename eq prowin64.exe" 2>nul | find /i "prowin64.exe" >nul && goto progress_open
exit /b 0
:progress_open
echo  Close the AppBuilder and other Progress sessions (prowin) and run again.
exit /b 1

:check_write
(type nul > "%DLC%\gui\treeview.tmp") >nul 2>&1 || (
  echo  No permission to write to %DLC%\gui. Run as Administrator.
  exit /b 1
)
del "%DLC%\gui\treeview.tmp" >nul 2>&1
exit /b 0

:end_error
echo.
echo  *** Not completed. See the messages above. ***
if "%~1"=="" pause
exit /b 1

:end_ok
if "%~1"=="" pause
exit /b 0
