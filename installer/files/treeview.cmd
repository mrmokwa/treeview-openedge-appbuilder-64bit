@echo off
rem ======================================================================
rem  treeview.cmd - chamado pelo instalador do TreeView para AppBuilder 64-bit
rem    treeview.cmd instalar  -> grava _rdwind.r/_tv64.r no gui\adeuib.pl
rem    treeview.cmd remover   -> devolve o _rdwind.r original e tira _tv64.r
rem  A pasta do Progress vem de %ProgramData%\TreeViewAB64\dlc.txt (gravado
rem  pela tela do instalador).
rem  Log da instalacao:    %ProgramData%\TreeViewAB64\instalacao.log
rem  Log da desinstalacao: %SystemRoot%\Temp\TreeViewAB64-desinstalacao.log
rem ======================================================================
setlocal EnableExtensions
set "AB=%~dp0"
if "%AB:~-1%"=="\" set "AB=%AB:~0,-1%"
set "PD=%ProgramData%\TreeViewAB64"
set "CFG=%PD%\dlc.txt"
if /i "%~1"=="remover" (set "LOG=%SystemRoot%\Temp\TreeViewAB64-desinstalacao.log") else (
  if not exist "%PD%" mkdir "%PD%"
  set "LOG=%PD%\instalacao.log"
)
set "DLC="
if exist "%CFG%" set /p DLC=<"%CFG%"
if "%DLC%"=="" (
  echo %date% %time% Nao achei %CFG% com a pasta do Progress. >> "%LOG%"
  if /i "%~1"=="remover" goto limpa_ab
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
echo ==== %date% %time%  acao=%~1  DLC=%DLC%
if not exist "%LIB%"    (echo Nao achei %LIB% & exit /b 3)
if not exist "%PROLIB%" (echo Nao achei %PROLIB% & exit /b 3)
if /i "%~1"=="instalar" goto instalar
if /i "%~1"=="remover"  goto remover
echo Acao invalida.
exit /b 2

:instalar
call :instalado
if "%INST%"=="0" (
  echo Backup da biblioteca: %BAK%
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
  echo Nao consegui guardar o _rdwind.r original.
  exit /b 4
)
pushd "%AB%\rcode"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
if "%INST%"=="1" "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
"%PROLIB%" "%LIB%" -add adeuib\_tv64.r
popd
call :instalado
if not "%INST%"=="1" (echo Falhou ao gravar na biblioteca. & exit /b 5)
echo Instalado.
exit /b 0

:remover
call :instalado
if "%INST%"=="0" (
  echo Nao estava instalado.
  goto limpa
)
if exist "%AB%\original\adeuib\_rdwind.r" (
  pushd "%AB%\original"
  "%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
  popd
  "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
) else (
  if not exist "%BAK%" (echo Sem _rdwind.r original e sem backup. & exit /b 6)
  echo Restaurando a biblioteca inteira do backup.
  copy /y "%BAK%" "%LIB%" || exit /b 6
)
call :instalado
if "%INST%"=="1" (echo Falhou ao remover da biblioteca. & exit /b 7)
echo Removido.
:limpa
if exist "%BAK%" del /f /q "%BAK%"
:limpa_ab
if exist "%AB%\original" rd /s /q "%AB%\original"
if exist "%PD%" rd /s /q "%PD%"
exit /b 0

:instalado
set "INST=0"
"%PROLIB%" "%LIB%" -list 2>nul | findstr /r /b /i /c:"adeuib\\_tv64\.r  *[0-9]" >nul && set "INST=1"
echo Situacao atual: INST=%INST%
exit /b 0
