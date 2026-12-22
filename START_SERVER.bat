@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title UNO Gacor - Local Server + Cloudflare Tunnel

echo.
echo  ================================================
echo       UNO GACOR - LOCAL SERVER + TUNNEL
echo  ================================================
echo.
echo  Server akan berjalan di laptop ini.
echo  URL tunnel akan dibagikan ke pemain lain.
echo.

where node >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js belum terpasang.
    echo Install Node.js 22 LTS atau lebih baru dari https://nodejs.org/
    goto :failed
)

for /f "delims=" %%V in ('node -p "Number(process.versions.node.split('.')[0])"') do set NODE_MAJOR=%%V
if not defined NODE_MAJOR (
    echo [ERROR] Tidak bisa membaca versi Node.js.
    goto :failed
)
if %NODE_MAJOR% LSS 22 (
    echo [ERROR] UNO Gacor membutuhkan Node.js 22 atau lebih baru. Versi saat ini:
    node --version
    goto :failed
)

if not exist "server\package.json" (
    echo [ERROR] Folder server tidak ditemukan. Jalankan file ini dari folder utama project.
    goto :failed
)

if not exist "server\node_modules\socket.io\package.json" (
    echo [INFO] Memasang dependency server untuk pertama kali...
    pushd server
    call npm install --no-audit --no-fund
    if errorlevel 1 (
        popd
        echo [ERROR] Instalasi dependency gagal.
        goto :failed
    )
    popd
)

set "CLOUDFLARED_PATH="
where cloudflared >nul 2>&1
if not errorlevel 1 set "CLOUDFLARED_PATH=cloudflared"

if not defined CLOUDFLARED_PATH if exist "tools\cloudflared.exe" set "CLOUDFLARED_PATH=%CD%\tools\cloudflared.exe"

if not defined CLOUDFLARED_PATH (
    echo [INFO] cloudflared belum ditemukan. Mengunduh executable resmi Cloudflare...
    if not exist "tools" mkdir "tools"
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri 'https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe' -OutFile 'tools\cloudflared.exe'"
    if errorlevel 1 (
        echo [ERROR] Gagal mengunduh cloudflared.
        echo Kamu bisa mengunduh manual dari https://developers.cloudflare.com/tunnel/downloads/
        goto :failed
    )
    set "CLOUDFLARED_PATH=%CD%\tools\cloudflared.exe"
)

set "CLOUDFLARED_PATH=%CLOUDFLARED_PATH%"
echo.
echo [INFO] Menjalankan server lokal dan membuat tunnel...
echo [INFO] URL publik akan muncul beberapa saat lagi.
echo [INFO] Tekan Ctrl+C untuk menghentikan server dan tunnel.
echo.
pushd server
call npm run start:tunnel
set "RUN_EXIT=%ERRORLEVEL%"
popd

echo.
if not "%RUN_EXIT%"=="0" echo Server berhenti dengan kode %RUN_EXIT%.
echo Tutup jendela ini setelah selesai.
pause
exit /b %RUN_EXIT%

:failed
echo.
echo Periksa pesan error di atas, lalu jalankan ulang START_SERVER.bat.
pause
exit /b 1
