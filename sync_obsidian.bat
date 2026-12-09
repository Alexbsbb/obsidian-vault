@echo off
setlocal EnableExtensions EnableDelayedExpansion
cd /d "%~dp0"

set "LOG=%~dp0sync_log.txt"
set "HASCONFLICT="

echo [%date% %time%] ==== Sync iniciado ==== >> "%LOG%"

:: 1) lock ativo
if exist ".git\index.lock" goto :abort_lock

:: 2) merge pendente
if exist ".git\MERGE_HEAD" goto :merge

goto :dopull

:abort_lock
echo [%date% %time%] ABORTO: index.lock ativo, git em execucao. >> "%LOG%"
exit /b 0

:merge
for /f %%i in ('git diff --name-only --diff-filter=U') do set "HASCONFLICT=1"
if defined HASCONFLICT (
    echo [%date% %time%] BLOQUEIO: merge pendente COM conflito nao resolvido. >> "%LOG%"
    exit /b 2
)
echo [%date% %time%] MERGE pendente sem conflito - concluindo. >> "%LOG%"
git commit -q -m "Auto-sync: conclui merge pendente %date% %time%" 2>>"%LOG%"
if errorlevel 1 (
    echo [%date% %time%] FALHA: commit do merge pendente. >> "%LOG%"
    exit /b 3
)
goto :dopull

:dopull
:: 3) pull - falha de rede/conflito aborta sem commitar estado quebrado
git pull origin main --quiet 2>>"%LOG%"
if errorlevel 1 (
    echo [%date% %time%] FALHA: git pull origin main - rede ou conflito. >> "%LOG%"
    exit /b 1
)

:: 4) add
git add . 2>>"%LOG%"
if errorlevel 1 (
    echo [%date% %time%] FALHA: git add. >> "%LOG%"
    exit /b 1
)

:: 5) commit somente se houver mudancas staged
git diff-index --quiet HEAD
if errorlevel 1 (
    git commit -q -m "Auto-sync %date% %time%" 2>>"%LOG%"
    if errorlevel 1 (
        echo [%date% %time%] FALHA: git commit. >> "%LOG%"
        exit /b 1
    )
)

:: 6) push
git push origin main --quiet 2>>"%LOG%"
if errorlevel 1 (
    echo [%date% %time%] FALHA: git push origin main. >> "%LOG%"
    exit /b 1
)

echo [%date% %time%] OK: sincronizacao concluida. >> "%LOG%"
exit /b 0
