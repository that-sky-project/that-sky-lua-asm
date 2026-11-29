@echo off

cd %~dp0

call "H:\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat"

REM Shellcode
mkdir dist\obj\shellcode

REM Code
tools\jwasm\JWasm.exe -bin .\src\shellcode\wndproc.asm

REM Injector
mkdir dist\obj\injector

REM Resources
rc /Fo dist\obj\injector\resources.res src\injector\resources.rc

REM Code
ml64 /c /Cx /Fo dist\obj\injector\main.obj src\injector\main.asm
link /SUBSYSTEM:WINDOWS /ENTRY:main /MACHINE:X64 ^
  /OUT:dist\skylua.asm.exe ^
  dist\obj\injector\main.obj ^
  dist\obj\injector\resources.res ^
  libraries\ufmod64\lib\ufmod64_static.lib ^
  kernel32.lib user32.lib winmm.lib
