ifndef VCINITIALIZED

.PHONY: clean

all:
	@call "build.bat"

else

APULTRA = tools\apultra\apultra.exe
JWASM = tools\jwasm\JWasm.exe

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

injector: libraries\ufmod64\ufmod64_static.lib $(INJECTOR_OBJ)\resources.res $(INJECTOR_OBJ)\main.obj $(INJECTOR_OBJ)\depacks.obj $(INJECTOR_OBJ)\utils.obj
	link $(LFLAGS) /OUT:$(TARGET_BIN) $^ $(LNK_LIBS)

libraries\ufmod64\ufmod64_static.lib:
	@call "libraries\ufmod64\build.bat"

$(INJECTOR_OBJ)\resources.res: src\injector\resources.rc $(INJECTOR_OBJ)\FindersX.nbs.xm.bin $(SHELLCODE_OBJ)\shellcode.bin
	rc /nologo /Fo $@ $<

$(SHELLCODE_OBJ)\shellcode.bin: $(SHELLCODE_OBJ)\shellcode.obj
	$(APULTRA) $< $@

$(SHELLCODE_OBJ)\shellcode.obj: src\shellcode\wndproc.asm
	$(JWASM) -Fo $@ -bin $<

$(INJECTOR_OBJ)\FindersX.nbs.xm.bin: assets\FindersX.nbs.xm
	$(APULTRA) $< $@

$(INJECTOR_OBJ)\main.obj: src\injector\main.asm
	ml64 $(CFLAGS) /Fo $@ $<

$(INJECTOR_OBJ)\depacks.obj: src\injector\depacks.asm
	ml64 $(CFLAGS) /Fo $@ $<

$(INJECTOR_OBJ)\utils.obj: src\injector\utils.asm
	ml64 $(CFLAGS) /Fo $@ $<

endif

clean:
	-@rmdir /S /Q dist
