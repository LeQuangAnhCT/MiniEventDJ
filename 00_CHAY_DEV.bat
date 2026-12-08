@echo off
setlocal EnableExtensions
cd /d "%~dp0"
set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
set "VSDEV=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\Common7\Tools\VsDevCmd.bat"
if exist "%VSDEV%" call "%VSDEV%" -arch=x64 -host_arch=x64 >nul
where cargo >nul 2>&1
if errorlevel 1 (
  echo [LOI] Khong tim thay cargo. Cai Rust tai https://rustup.rs roi chay lai.
  pause
  exit /b 1
)
call npm run dev
pause