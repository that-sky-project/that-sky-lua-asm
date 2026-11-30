@echo off

cd %~dp0

set "VCINITIALIZED="
set "VSPATH="
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"

if exist "%VSWHERE%" for /f "usebackq delims=" %%i in (`"%VSWHERE%" -latest -products * -property installationPath`) do set "VSPATH=%%i"
if defined VSPATH if exist "%VSPATH%\VC\Auxiliary\Build\vcvars64.bat" (
  call "%VSPATH%\VC\Auxiliary\Build\vcvars64.bat"
  set "VCINITIALIZED=1"
)
if not defined VCINITIALIZED (
  echo [error] MSVC not found.
  exit /b 1
)

mingw32-make.exe all -s -j 4
