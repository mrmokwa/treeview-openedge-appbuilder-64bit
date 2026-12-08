@echo off
rem ======================================================================
rem  instalar-manual.bat - Instala / remove o TreeView (arvore de Procedures/Functions) do
rem             AppBuilder 64-bit (adeuib/_tv64.r + adeuib/_rdwind.r).
rem
rem  Grava os .r dentro de %DLC%\gui\adeuib.pl (nao depende do PROPATH).
rem  Antes da 1a instalacao guarda:
rem    - copia inteira da biblioteca: %DLC%\gui\adeuib.pl.treeview-backup
rem    - o _rdwind.r original:        <esta pasta>\original\adeuib\_rdwind.r
rem  Rodar como Administrador se o C:\DLC128 for protegido.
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
  echo Nao achei %LIB%. Ajuste a variavel DLC.
  pause & exit /b 1
)

set "ACAO=%~1"
if /i "%ACAO%"=="instalar" goto instalar
if /i "%ACAO%"=="remover"  goto remover
if /i "%ACAO%"=="status"   goto status

:menu
echo.
echo  TreeView para AppBuilder 64-bit  (DLC=%DLC%)
call :estado
echo.
echo  1 - Instalar / atualizar
echo  2 - Remover
echo  3 - Sair
choice /c 123 /n /m " Opcao: "
if errorlevel 3 exit /b 0
if errorlevel 2 goto remover
goto instalar

:status
call :estado
exit /b 0

rem ----------------------------------------------------------------------
:instalar
call :checa_progress || goto fim_erro
call :checa_escrita  || goto fim_erro

echo.
echo [1/4] Compilando...
if exist "%AB%\compila.log" del "%AB%\compila.log"
"%PROWIN%" -zn -b -p "%AB%\compila.p" -param "%AB%"
if not exist "%AB%\compila.log" (
  echo   Compilacao nao gerou o compila.log.
  goto fim_erro
)
type "%AB%\compila.log"
findstr /c:"RESULTADO=OK" "%AB%\compila.log" >nul || goto fim_erro

call :instalado
if "%INST%"=="1" (
  echo [2/4] Ja instalado antes: mantendo o backup original.
) else (
  echo [2/4] Backup da biblioteca e do _rdwind.r original...
  copy /y "%LIB%" "%BAK%" >nul || goto fim_erro
  if not exist "%AB%\original\adeuib" mkdir "%AB%\original\adeuib"
  pushd "%AB%\original"
  "%PROLIB%" "%LIB%" -extract adeuib\_rdwind.r
  popd
  if not exist "%AB%\original\adeuib\_rdwind.r" (
    echo   Nao consegui extrair o _rdwind.r original.
    goto fim_erro
  )
)

echo [3/4] Gravando na biblioteca...
pushd "%AB%\rcode"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
if "%INST%"=="1" "%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
"%PROLIB%" "%LIB%" -add adeuib\_tv64.r
popd

echo [4/4] Conferindo...
call :instalado
if not "%INST%"=="1" goto fim_erro
echo.
echo  Instalado. Abra o AppBuilder normalmente (sem mexer no PROPATH).
goto fim_ok

rem ----------------------------------------------------------------------
:remover
call :checa_progress || goto fim_erro
call :checa_escrita  || goto fim_erro
call :instalado
if not "%INST%"=="1" (
  echo  Nao esta instalado. Nada a fazer.
  goto fim_ok
)
if not exist "%AB%\original\adeuib\_rdwind.r" (
  echo  Falta %AB%\original\adeuib\_rdwind.r.
  echo  Para voltar tudo, copie "%BAK%" por cima de "%LIB%".
  goto fim_erro
)
pushd "%AB%\original"
"%PROLIB%" "%LIB%" -replace adeuib\_rdwind.r
popd
"%PROLIB%" "%LIB%" -delete adeuib\_tv64.r
call :instalado
if "%INST%"=="1" goto fim_erro
echo.
echo  Removido. O AppBuilder voltou ao comportamento original.
goto fim_ok

rem ----------------------------------------------------------------------
:instalado
set "INST=0"
"%PROLIB%" "%LIB%" -list 2>nul | findstr /r /b /i /c:"adeuib\\_tv64\.r  *[0-9]" >nul && set "INST=1"
exit /b 0

:estado
call :instalado
if "%INST%"=="1" (echo  Situacao: INSTALADO) else (echo  Situacao: nao instalado)
exit /b 0

:checa_progress
tasklist /fi "imagename eq prowin.exe" 2>nul | find /i "prowin.exe" >nul && goto progress_aberto
tasklist /fi "imagename eq prowin32.exe" 2>nul | find /i "prowin32.exe" >nul && goto progress_aberto
tasklist /fi "imagename eq prowin64.exe" 2>nul | find /i "prowin64.exe" >nul && goto progress_aberto
exit /b 0
:progress_aberto
echo  Feche o AppBuilder e outras sessoes Progress (prowin) e rode de novo.
exit /b 1

:checa_escrita
(type nul > "%DLC%\gui\treeview.tmp") >nul 2>&1 || (
  echo  Sem permissao para gravar em %DLC%\gui. Rode como Administrador.
  exit /b 1
)
del "%DLC%\gui\treeview.tmp" >nul 2>&1
exit /b 0

:fim_erro
echo.
echo  *** Nao concluiu. Veja as mensagens acima. ***
if "%~1"=="" pause
exit /b 1

:fim_ok
if "%~1"=="" pause
exit /b 0
