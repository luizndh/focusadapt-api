@echo off
setlocal enabledelayedexpansion

cd /d "%~dp0"

if not exist ".env" (
    echo Erro: arquivo .env nao encontrado.
    echo Copie .env.prod.example para .env e preencha as variaveis obrigatorias.
    exit /b 1
)

for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
    set "line=%%A"
    if not "!line!"=="" if not "!line:~0,1!"=="#" (
        set "%%A=%%B"
    )
)

if "%SPRING_PROFILES_ACTIVE%"=="" set "SPRING_PROFILES_ACTIVE=prod"
if not exist "%BADGE_ICONS_PATH%" set "BADGE_ICONS_PATH=%~dp0badge-icons\"

echo Iniciando FocusAdapt API (perfil: %SPRING_PROFILES_ACTIVE%, porta: %PORT%)...
java -XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0 -XX:+UseG1GC -jar "%~dp0app.jar"
