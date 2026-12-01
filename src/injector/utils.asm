option casemap:none

; kernel32
includelib kernel32.lib
extern HeapCreate:PROC
extern HeapAlloc:PROC
extern HeapFree:PROC

; user32
includelib user32.lib
extern FindResourceA:PROC
extern SizeofResource:PROC
extern LoadResource:PROC
extern LockResource:PROC

; aPLib
extern aP_depack_asm_safe:PROC

public SleMemAllocate
public SleMemFree
public SleDecompressRes

RT_RCDATA     equ 10

.data

  hHeap       dq 0

.code

align 16
; void *SleMemAllocate(size_t)
SleMemAllocate proc

  ; 32B home space.
  fpd = 20h

  push rsi
  sub rsp, fpd

  mov rsi, rcx

  cmp qword ptr [hHeap], 0
  jnz label_Alloc

  ; hHeap = HeapCreate(0, 0, 0)
  xor ecx, ecx
  mov rdx, rcx
  mov r8, rcx
  call HeapCreate
  test rax, rax
  jz label_Return
  mov [hHeap], rax

label_Alloc:
  ; return HeapAlloc(hHeap, 0, size)
  mov rcx, [hHeap]
  xor edx, edx
  mov r8, rsi
  call HeapAlloc

label_Return:
  add rsp, fpd
  pop rsi
  ret

SleMemAllocate endp

align 16
; void SleMemFree(void *)
SleMemFree proc

  ; 8B alignment, 32B home space.
  fpd = 28h

  push rsi
  sub rsp, fpd

  mov rsi, rcx

  cmp qword ptr [hHeap], 0
  jz label_Return
  test rsi, rsi
  jz label_Return

  ; HeapFree(hHeap, 0, block)
  mov rcx, [hHeap]          ; hHeap
  xor edx, edx              ; dwFlags
  mov r8, rsi               ; block
  call HeapFree

label_Return:
  add rsp, fpd
  pop rsi
  ret

SleMemFree endp

align 16
; int SleDecompressRes(void **lpResult, const char *szName)
SleDecompressRes proc

  ; 32B home space.
  fpd = 20h

  push rsi
  push rdi
  push r13
  sub rsp, fpd

  mov rsi, rcx      ; rsi = lpResult

  ; hRes = FindResourceA(NULL, szName, RT_RCDATA)
  xor ecx, ecx
  mov r8d, RT_RCDATA
  call FindResourceA
  test rax, rax
  jz label_Error
  mov rdi, rax      ; rdi = hRes

  ; hResData = LoadResource(hRes)
  xor ecx, ecx
  mov rdx, rax
  call LoadResource
  ; LockResource(NULL) == NULL, don't need to check return value of LoadResource().

  ; lpData = LockResource(NULL, hResData)
  mov rcx, rax
  call LockResource
  test rax, rax
  jz label_Error
  mov r13, rax      ; r13 = lpData

  ; dwResSize = SizeofResource(NULL, hRes)
  xor ecx, ecx
  mov rdx, rdi
  call SizeofResource
  mov edi, eax      ; edi = dwResSize

  ; result = SleMemAllocate(0x40000)
  mov ecx, 40000h
  call SleMemAllocate
  test rax, rax
  jz label_Error

  ; aP_depack_asm_safe(lpData, dwResSize, result, 0x40000)
  mov rcx, r13
  mov r13, rax      ; r13 = result
  mov edx, edi
  mov r8, rax
  mov r9d, 40000h
  call aP_depack_asm_safe
  cmp eax, -1
  jz label_Return
  ; Possible memory leakage here.

  mov qword ptr [rsi], r13

label_Return:
  add rsp, fpd
  pop r13
  pop rdi
  pop rsi
  ret

label_Error:
  ; return -1
  xor eax, eax
  dec eax
  jmp label_Return

SleDecompressRes endp

end
