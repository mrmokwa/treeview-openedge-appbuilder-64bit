@echo off
rem ======================================================================
rem  treeview.cmd - run by the TreeView for AppBuilder 64-bit installer
rem    treeview.cmd install ["<DLC>"] -> writes _rdwind.r/_tv64.r into gui\adeuib.pl
rem    treeview.cmd remove  -> restores the original _rdwind.r, removes _tv64.r
rem  The Progress folder comes from %ProgramData%\TreeViewAB64\dlc.txt
rem  (written by the installer screen).
rem  Install log:   %ProgramData%\TreeViewAB64\install.log
rem  Uninstall log: %SystemRoot%\Temp\TreeViewAB64-uninstall.log
rem ======================================================================
setlocal EnableExtensions
set "AB=%~dp0"
if "%AB:~-1%"=="\" set "AB=%AB:~0,-1%"
set "PD=%ProgramData%\TreeViewAB64"
set "CFG=%PD%\dlc.txt"
if /i "%~1"=="remove" (set "LOG=%SystemRoot%\Temp\TreeViewAB64-uninstall.log") else (
  if not exist "%PD%" mkdir "%PD%"
  set "LOG=%PD%\install.log"
)
set "DLC="
if /i "%~1"=="install" if not "%~2"=="" (
  set "DLC=%~2"
  if not exist "%PD%" mkdir "%PD%"
  > "%CFG%" echo %~2
)
if "%DLC%"=="" if exist "%CFG%" set /p DLC=<"%CFG%"
if "%DLC%"=="" (
  echo %date% %time% %CFG% with the Progress folder not found. >> "%LOG%"
  if /i "%~1"=="remove" goto cleanup_ab
  exit /b 3
)
if "%DLC:~-1%"=="\" set "DLC=%DLC:~0,-1%"
set "LIB=%DLC%\gui\adeuib.pl"
set "BAK=%DLC%\gui\adeuib.pl.treeview-backup"
set "PROLIB=%DLC%\bin\prolib.exe"
call :main %1 >> "%LOG%" 2>&1
exit /b %errorlevel%

:main
echo.
echo ==== %date% %time%  action=%~1  DLC=%DLC%
if not exist "%LIB%"    (echo %LIB% not found & exit /b 3)
if not exist "%PROLIB%" (echo %PROLIB% not found & exit /b 3)
if /i "%~1"=="install" goto install
if /i "%~1"=="remove"  goto remove
echo Invalid action.
exit /b 2

:install
call :installed
if "%INST%"=="0" (
  echo Library backup: %BAK%
  copy /y "%LIB%" "%BAK%" || exit /b 4
)
if not exist "%AB%\original\adeuib" mkdir "%AB%\original\adeuib"
if not exist "%AB%\original\adeuib\_rdwind.r" (
  pushd "%AB%\original"
  if "%INST%"=="0" ("%PROLIB%" "%LIB%" -extract adeuib\_rdwind.r) else (
    if exist "%BAK%" "%PROLIB%" "%BAK%" -extract adeuib\_rdwind.r
  )
  popd
)
if not exist "%AB%\original\adeuib\_rdwind.r" (
  echo Could not keep the original _rdwind.r.
  exit /b 4
)
pushd "%AB%\rcode"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
if "%INST%"=="1" "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
"%PROLIB%" "%LIB%" -add adeuib\_tv64.r
popd
call :installed
if not "%INST%"=="1" (echo Failed to write into the library. & exit /b 5)
echo Installed.
exit /b 0

:remove
call :installed
if "%INST%"=="0" (
  echo Was not installed.
  goto cleanup
)
if exist "%AB%\original\adeuib\_rdwind.r" (
  pushd "%AB%\original"
  "%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
  popd
  "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
) else (
  if not exist "%BAK%" (echo No original _rdwind.r and no backup. & exit /b 6)
  echo Restoring the whole library from the backup.
  copy /y "%BAK%" "%LIB%" || exit /b 6
)
call :installed
if "%INST%"=="1" (echo Failed to remove from the library. & exit /b 7)
echo Removed.
:cleanup
if exist "%BAK%" del /f /q "%BAK%"
:cleanup_ab
if exist "%AB%\original" rd /s /q "%AB%\original"
if exist "%PD%" rd /s /q "%PD%"
exit /b 0

:installed
set "INST=0"
"%PROLIB%" "%LIB%" -list 2>nul | findstr /r /b /i /c:"adeuib\\_tv64\.r  *[0-9]" >nul && set "INST=1"
echo Current state: INST=%INST%
exit /b 0
