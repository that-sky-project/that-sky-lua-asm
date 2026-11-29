option casemap:none

; kernel32
includelib kernel32.lib
extern VirtualAlloc:PROC
extern HeapCreate:PROC
extern HeapAlloc:PROC
extern HeapFree:PROC
extern CreateRemoteThread:PROC
extern FindResourceA:PROC
extern SizeofResource:PROC
extern LoadResource:PROC
extern LockResource:PROC

; user32
includelib user32.lib
extern MessageBoxA:PROC
extern SetProcessDPIAware:PROC

; uFMOD
includelib ufmod64_static.lib
extern uFMOD_PlaySong:PROC

; aPLib
extern aP_depack_asm_safe:PROC

IDR_BGM    EQU 101
RT_RCDATA  EQU 10

.data

  szText     db "Hello from DllMain!", 0
  szCaption  db "x64 DLL", 0

  hHeap      dq 0

.code

main proc
  fpd = 28h

  push r13
  push r12
  push rsi
  push rdi
  sub rsp, fpd

  call SetProcessDPIAware

  ; hHeap = HeapCreate(0, 0, 0)
  xor ecx, ecx
  mov rdx, rcx
  mov r8, rcx
  call HeapCreate
  test rax, rax
  jz label_Error
  mov [hHeap], rax

  ; hResData = FindResourceW(NULL, IDR_BGM, RT_RCDATA)
  xor ecx, ecx
  mov rdx, IDR_BGM
  mov r8, RT_RCDATA
  call FindResourceA
  test rax, rax
  jz label_Error
  mov rsi, rax

  ; hResData = LoadResource(NULL, hRes)
  xor ecx, ecx
  mov rdx, rax
  call LoadResource
  test rax, rax
  jz label_Error

  ; lpData = LockResource(NULL, hResData)
  mov rcx, rax
  call LockResource
  test rax, rax
  jz label_Error
  mov rdi, rax

  ; dwResSize = SizeofResource(NULL, hRes)
  xor ecx, ecx
  mov rdx, rsi
  call SizeofResource
  mov esi, eax

  ; lpXM = HeapAlloc(hHeap, 0, 0x40000)
  mov rcx, [hHeap]
  xor edx, edx
  mov r8, 40000h
  call HeapAlloc
  test rax, rax
  jz label_Error

  ; aP_depack_asm_safe(lpData, dwResSize, lpXM, 0x40000)
  mov rcx, rdi
  mov rdi, rax
  mov edx, esi
  mov r8, rax
  mov r9d, 40000h
  call aP_depack_asm_safe
  test rax, rax
  jz label_Error

  ; uFMOD_PlaySong(lpXM, size, XM_MEMORY)
  mov rcx, rdi              ; lpXM
  mov rdx, rax              ; param = size
  mov r8d, 1                ; XM_MEMORY
  call uFMOD_PlaySong
  test rax, rax
  jz label_Error

  ; HeapFree(hHeap, 0, lpXM)
  mov rcx, [hHeap]          ; hHeap
  xor edx, edx              ; dwFlags
  mov r9, rdi               ; lpMem
  call HeapFree

  xor ecx, ecx              ; hWnd = NULL
  lea rdx, [szText]         ; lpText
  lea r8,  [szCaption]      ; lpCaption
  mov r9d, 40h              ; uType = MB_OK (0) | MB_ICONINFORMATION (40h)
  call MessageBoxA

  ; return 0
  xor eax, eax

label_Return:
  add rsp, fpd
  pop rdi
  pop rsi
  pop r12
  pop r13
  ret

label_Error:
  ; uFMOD_PlaySong(NULL, NULL, 0)
  xor ecx, ecx
  mov rdx, rcx
  mov r8d, ecx
  call uFMOD_PlaySong

  ; return 1
  mov eax, 1
  jmp label_Return

main endp

END
