@echo off

cd %~dp0

call "H:\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"

REM Build ufmod64
call "libraries\ufmod64\build.bat"

REM Shellcode
mkdir dist\obj\shellcode

REM Code
tools\jwasm\JWasm.exe -Fo dist\obj\shellcode\shellcode.bin -bin src\shellcode\wndproc.asm

REM Injector
mkdir dist\obj\injector

REM Resources
tools\apultra\apultra.exe assets\FindersX.nbs.xm dist\obj\injector\FindersX.nbs.xm.bin
rc /Fo dist\obj\injector\resources.res src\injector\resources.rc

REM Code
ml64 /c /Cx /Fo dist\obj\injector\main.obj src\injector\main.asm
ml64 /c /Cx /Fo dist\obj\injector\depacks.obj src\injector\depacks.asm
link /SUBSYSTEM:WINDOWS /ENTRY:main /MACHINE:X64 ^
  /OUT:dist\skylua.asm.exe ^
  dist\obj\injector\main.obj dist\obj\injector\depacks.obj ^
  dist\obj\injector\resources.res ^
  libraries\ufmod64\ufmod64_static.lib ^
  kernel32.lib user32.lib winmm.lib
