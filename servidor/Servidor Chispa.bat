@echo off
chcp 65001 >nul
title Servidor Chispa
setlocal
cd /d "%~dp0"
if not exist "ChispaServidor" mkdir "ChispaServidor"
cd /d "%~dp0ChispaServidor"

echo.
echo  ===================================================
echo     SERVIDOR CHISPA  -  el cerebro vive en este PC
echo  ===================================================
echo.

rem ---------- 1. Elegir el cerebro (solo la primera vez) ----------
if exist cerebro.txt goto :tengoCerebro
echo  ¿Qué cerebro quieres poner en el servidor?
echo     1 = Rápido     (0,4 GB, va en cualquier PC)
echo     2 = Normal     (1 GB, recomendado)
echo     3 = Muy listo  (2 GB, necesita un PC potente)
echo.
choice /c 123 /t 30 /d 2 /n /m "  Pulsa 1, 2 o 3 (si no pulsas nada, el 2): "
if errorlevel 3 (>cerebro.txt echo 3) else if errorlevel 2 (>cerebro.txt echo 2) else (>cerebro.txt echo 1)
:tengoCerebro
set /p C=<cerebro.txt
set "C=%C: =%"
set "REPO=Qwen/Qwen2.5-1.5B-Instruct-GGUF"
set "MODELO=qwen2.5-1.5b-instruct-q4_k_m.gguf"
set "NOMBRE=Normal"
if "%C%"=="1" set "REPO=Qwen/Qwen2.5-0.5B-Instruct-GGUF"& set "MODELO=qwen2.5-0.5b-instruct-q4_k_m.gguf"& set "NOMBRE=Rápido"
if "%C%"=="3" set "REPO=Qwen/Qwen2.5-3B-Instruct-GGUF"& set "MODELO=qwen2.5-3b-instruct-q4_k_m.gguf"& set "NOMBRE=Muy listo"
echo  Cerebro: %NOMBRE%   (para cambiarlo, borra el archivo cerebro.txt de la carpeta ChispaServidor)
echo.

rem ---------- 2. El motor (llama.cpp), solo la primera vez ----------
set "SERVER="
for /f "delims=" %%F in ('dir /s /b "llama\llama-server.exe" 2^>nul') do set "SERVER=%%F"
if defined SERVER goto :tengoMotor
echo  [1/3] Descargando el motor del cerebro (llama.cpp, unos 30 MB)...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol='Tls12'; $r=Invoke-RestMethod 'https://api.github.com/repos/ggml-org/llama.cpp/releases/latest' -Headers @{'User-Agent'='ServidorChispa'}; $a=$r.assets | Where-Object { $_.name -match 'bin-win-cpu-x64\.zip$' } | Select-Object -First 1; if(-not $a){ $a=$r.assets | Where-Object { $_.name -match 'bin-win-avx2-x64\.zip$' } | Select-Object -First 1 }; if(-not $a){ throw 'No encuentro el motor para Windows' }; Write-Host ('       ' + $a.name); Invoke-WebRequest $a.browser_download_url -OutFile 'llama.zip' -UseBasicParsing; Expand-Archive 'llama.zip' -DestinationPath 'llama' -Force; Remove-Item 'llama.zip'"
for /f "delims=" %%F in ('dir /s /b "llama\llama-server.exe" 2^>nul') do set "SERVER=%%F"
if not defined SERVER (
  echo.
  echo  No he podido descargar el motor. ¿Hay internet? Vuelve a abrir este archivo para reintentarlo.
  pause & exit /b 1
)
:tengoMotor

rem ---------- 3. El cerebro (solo la primera vez) ----------
if not exist cerebro mkdir cerebro
if exist "cerebro\%MODELO%" goto :tengoModelo
echo  [2/3] Descargando el cerebro "%NOMBRE%" (puede tardar varios minutos)...
curl.exe -L --fail --progress-bar -o "cerebro\%MODELO%.part" "https://huggingface.co/%REPO%/resolve/main/%MODELO%?download=true"
if errorlevel 1 (
  echo.
  echo  No he podido descargar el cerebro. ¿Hay internet? Vuelve a abrir este archivo para reintentarlo.
  del "cerebro\%MODELO%.part" 2>nul
  pause & exit /b 1
)
move /y "cerebro\%MODELO%.part" "cerebro\%MODELO%" >nul
:tengoModelo

rem ---------- 4. La página de Chispa (se actualiza sola cada vez que abres el servidor) ----------
echo  [3/3] Poniendo al día la página de Chispa...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol='Tls12'; try { Invoke-WebRequest 'https://codeload.github.com/Toni-games/chispa/zip/refs/heads/main' -OutFile 'web.zip' -UseBasicParsing; if(Test-Path 'web.tmp'){ Remove-Item 'web.tmp' -Recurse -Force }; Expand-Archive 'web.zip' -DestinationPath 'web.tmp' -Force; $d = Get-ChildItem 'web.tmp' -Directory | Select-Object -First 1; if(Test-Path 'web'){ Remove-Item 'web' -Recurse -Force }; Move-Item $d.FullName 'web'; Remove-Item 'web.tmp','web.zip' -Recurse -Force; Write-Host '       Página actualizada' } catch { Write-Host '       Sin internet: uso la página que ya tenía' }"
if not exist "web\index.html" (
  echo.
  echo  Falta la página de Chispa y no se ha podido descargar. Conéctate a internet y vuelve a abrir este archivo.
  pause & exit /b 1
)

rem ---------- 5. Arrancar ----------
cls
echo.
echo  ===================================================
echo     SERVIDOR CHISPA ENCENDIDO   (cerebro: %NOMBRE%)
echo  ===================================================
echo.
echo   En ESTE ordenador abre:   http://localhost:8080
echo.
echo   En otros móviles u ordenadores de tu wifi, abre en el navegador una de estas direcciones
echo   (o en Chispa: Ajustes - Conectar a un Servidor Chispa, y escribe la IP):
powershell -NoProfile -Command "Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch '^(127|169\.254)\.' -and $_.PrefixOrigin -ne 'WellKnown' } | ForEach-Object { '      http://' + $_.IPAddress + ':8080' }"
echo.
echo   * Si Windows pregunta por el Firewall, pulsa "Permitir" (si no, los demás no podrán entrar).
echo   * Todos usan el mismo cerebro. Pueden hablar hasta 4 personas a la vez.
echo   * Para apagar el servidor, cierra esta ventana.
echo.
start "" cmd /c "timeout /t 6 >nul & start http://localhost:8080"
"%SERVER%" -m "cerebro\%MODELO%" --host 0.0.0.0 --port 8080 --path web -c 12288 -np 4
echo.
echo  El servidor se ha cerrado. Si ha sido por un error, haz una foto de esta ventana para Claude.
pause
