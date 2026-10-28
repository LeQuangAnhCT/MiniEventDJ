@echo off
setlocal EnableExtensions
cd /d "%~dp0"

echo.
echo ==============================================
echo   MINIEVENT DJ - CAI DAT DEPENDENCY
echo ==============================================
echo.

where npm >nul 2>&1
if errorlevel 1 (
  echo [LOI] Khong tim thay Node.js / npm.
  echo Hay cai Node.js LTS, sau do chay lai file nay.
  pause
  exit /b 1
)

if not exist "package-lock.json" (
  echo [LOI] Khong tim thay package-lock.json. Hay chay file nay trong thu muc du an.
  pause
  exit /b 1
)

echo Dang cai dependency tu package-lock.json...
call npm ci
if errorlevel 1 (
  echo.
  echo [LOI] Cai dependency that bai.
  pause
  exit /b 1
)

echo.
echo [XONG] Dependency da san sang.
echo Bay gio ban co the bam dup 02_BUILD_EXE_PORTABLE.bat.
pause
