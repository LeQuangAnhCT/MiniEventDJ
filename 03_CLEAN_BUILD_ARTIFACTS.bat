@echo off
setlocal EnableExtensions
cd /d "%~dp0"

echo.
echo ==============================================
echo   MINIEVENT DJ - DON FILE BUILD
echo ==============================================
echo.
echo Se xoa cac file sinh tu dong:
echo   - node_modules
echo   - release
echo   - src-tauri\target
echo   - src-tauri\gen
echo   - tauri-output-*
echo.
echo Source, assets, test, package.json va Git config se duoc giu nguyen.
choice /C YN /N /M "Ban chac chan muon don cac file build nay?"
if errorlevel 2 (
  echo.
  echo Da huy. Khong co file nao bi xoa.
  pause
  exit /b 0
)

for %%D in ("node_modules" "release" "src-tauri\target" "src-tauri\gen") do (
  if exist "%%~D" (
    echo Dang xoa %%~D ...
    rmdir /s /q "%%~D"
  )
)

for /d %%D in ("tauri-output-*") do (
  if exist "%%~fD" (
    echo Dang xoa %%~nxD ...
    rmdir /s /q "%%~fD"
  )
)

echo.
echo [XONG] Du an da duoc don sach file build.
echo Muon build lai: chay 01_CAI_DAT_DEPENDENCY.bat, roi 02_BUILD_EXE_PORTABLE.bat.
pause
