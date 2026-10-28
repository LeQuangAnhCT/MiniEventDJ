@echo off
setlocal EnableExtensions
cd /d "%~dp0"

echo.
echo ==============================================
echo   MINIEVENT DJ - BUILD EXE PORTABLE x64
echo ==============================================
echo.

where npm >nul 2>&1
if errorlevel 1 (
  echo [LOI] Khong tim thay Node.js / npm.
  echo Hay cai Node.js LTS, sau do chay lai file nay.
  pause
  exit /b 1
)

if not exist "node_modules\@tauri-apps\cli" (
  echo Dependency chua co. Dang cai tu package-lock.json...
  call npm ci
  if errorlevel 1 (
    echo.
    echo [LOI] Cai dependency that bai.
    pause
    exit /b 1
  )
)

set "VSDEV="
if exist "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat" set "VSDEV=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat"
if not defined VSDEV if exist "C:\Program Files\Microsoft Visual Studio\18\Insiders\Common7\Tools\VsDevCmd.bat" set "VSDEV=C:\Program Files\Microsoft Visual Studio\18\Insiders\Common7\Tools\VsDevCmd.bat"

if not defined VSDEV (
  echo [LOI] Khong tim thay Visual Studio Build Tools co C++ Desktop.
  echo Hay cai Visual Studio Build Tools voi workload Desktop development with C++.
  pause
  exit /b 1
)

call "%VSDEV%" -arch=x64 -host_arch=x64
call npm run portable
if errorlevel 1 (
  echo.
  echo [LOI] Build that bai. Xem thong bao o tren de biet nguyen nhan.
  pause
  exit /b 1
)

if not exist "src-tauri\target\release\minieventdj_tauri.exe" (
  echo [LOI] Build xong nhung khong tim thay file EXE.
  pause
  exit /b 1
)

if not exist "release" mkdir "release"
copy /y "src-tauri\target\release\minieventdj_tauri.exe" "release\MiniEventDJ.exe" >nul
if not exist "release\mp3splt" mkdir "release\mp3splt"
xcopy /e /i /y "src-tauri\bin\mp3splt\*" "release\mp3splt\" >nul
if errorlevel 1 (
  echo [LOI] Khong sao chep duoc cong cu cat MP3.
  pause
  exit /b 1
)

echo.
echo [XONG] EXE da duoc tao tai:
echo %CD%\release\MiniEventDJ.exe
start "" explorer "%CD%\release"
pause
