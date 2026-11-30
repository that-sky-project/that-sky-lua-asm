ifndef VCINITIALIZED

all:
	@call "build.bat"

else

INJECTOR_OBJ = dist\obj\injector
SHELLCODE_OBJ = dist\obj\shellcode
TARGET_BIN = dist\skylua.asm.exe

LNK_LIBS = kernel32.lib user32.lib winmm.lib
LFLAGS = /nologo /SUBSYSTEM:WINDOWS /ENTRY:main /MACHINE:X64
CFLAGS = /nologo /c /Cx

.PHONY: all setup injector shellcode clean

all: setup injector

setup:
	-@mkdir $(INJECTOR_OBJ)
	-@mkdir $(SHELLCODE_OBJ)

injector: libraries\ufmod64\ufmod64_static.lib $(INJECTOR_OBJ)\resources.res $(INJECTOR_OBJ)\main.obj $(INJECTOR_OBJ)\depacks.obj
	link $(LFLAGS) /OUT:$(TARGET_BIN) $^ $(LNK_LIBS)

libraries\ufmod64\ufmod64_static.lib:
	@call "libraries\ufmod64\build.bat"

$(INJECTOR_OBJ)\resources.res: $(INJECTOR_OBJ)\FindersX.nbs.xm.bin $(SHELLCODE_OBJ)\shellcode.bin
	rc /nologo /Fo $@ src\injector\resources.rc

$(SHELLCODE_OBJ)\shellcode.bin: src\shellcode\wndproc.asm
	tools\jwasm\JWasm.exe -Fo $@ -bin src\shellcode\wndproc.asm

$(INJECTOR_OBJ)\FindersX.nbs.xm.bin:
	tools\apultra\apultra.exe assets\FindersX.nbs.xm $@

$(INJECTOR_OBJ)\main.obj: src\injector\main.asm
	ml64 $(CFLAGS) /Fo $@ src\injector\main.asm

$(INJECTOR_OBJ)\depacks.obj: src\injector\depacks.asm
	ml64 $(CFLAGS) /Fo $@ src\injector\depacks.asm

endif

clean:
	-@rmdir /S /Q dist
