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
extern GetModuleHandleA:PROC

; user32
includelib user32.lib
extern MessageBoxA:PROC
extern SetProcessDPIAware:PROC
extern RegisterClassExA:PROC
extern CreateWindowExA:PROC
extern DefWindowProcA:PROC
extern ShowWindow:PROC
extern GetMessageA:PROC
extern DispatchMessageA:PROC
extern TranslateMessage:PROC
extern PostQuitMessage:PROC
extern GetDpiForWindow:PROC

; uFMOD
includelib ufmod64_static.lib
extern uFMOD_PlaySong:PROC

; aPLib
extern aP_depack_asm_safe:PROC

IDR_BGM    EQU 101
RT_RCDATA  EQU 10

.data

  szClassName db "SkyLuaAsmWindow"

  hHeap       dq 0
  hInst       dq 0
  hWnd        dq 0
  fpScale     dd 0.0

  FLOAT_96_0  dd 96.0

.code

align 16
; void *Allocate(size_t)
Allocate proc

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

Allocate endp

align 16
; void Free(void *)
Free proc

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

Free endp

align 16
; int DecompressRes(void **lpResult, const char *szName)
DecompressRes proc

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

  ; result = Allocate(0x40000)
  mov ecx, 40000h
  call Allocate
  test rax, rax
  jz label_Error

  ; aP_depack_asm_safe(lpData, dwResSize, result, 0x40000)
  mov rcx, r13
  mov r13, rax      ; r13 = result
  mov edx, edi
  mov r8, rax
  mov r9d, 40000h
  call aP_depack_asm_safe
  ; cmp eax, -1
  inc eax
  jz label_Error
  ; Possible memory leakage here.

  mov qword ptr [rsi], r13
  xor eax, eax
  inc eax

label_Return:
  add rsp, fpd
  pop r13
  pop rdi
  pop rsi
  ret

label_Error:
  xor eax, eax
  jmp label_Return

DecompressRes endp

align 16
WndProc proc
  ; 8B align, 32B home space.
  fpd = 28h

  push rbp
  mov rbp, rsp
  sub rsp, fpd

  ; WM_CREATE
  cmp edx, 0001h
  je label_CREATE
  ; WM_GETMINMAXINFO
  cmp edx, 0024h
  je label_GETMINMAXINFO
  ; WM_DESTROY
  cmp edx, 0002h
  je label_DESTROY

  ; Not handled, pass to default window process.
  add rsp, fpd
  pop rbp
  jmp DefWindowProcA

  ; Create contexts.
label_CREATE:
  ; dpi = GetDpiForWindow(hWnd)
  call GetDpiForWindow
  cvtsi2ss xmm0, eax
  ; fpScale = dpi / 96.0
  movss xmm1, dword ptr [FLOAT_96_0]
  divss xmm0, xmm1
  movss dword ptr [fpScale], xmm0

  ; return 0
  jmp label_Return0

  ; Exit process.
label_DESTROY:
  ; PostQuitMessage(0)
  xor ecx, ecx
  call PostQuitMessage

  ; return 0
  jmp label_Return0

  ; Limit the window size.
label_GETMINMAXINFO:
  ; ((MINMAXINFO *)lParam)->ptMinTrackSize.x = 320
  mov dword ptr [r9+18h], 320
  ; ((MINMAXINFO *)lParam)->ptMinTrackSize.y = 240
  mov dword ptr [r9+1Ch], 240

  ; return 0
  jmp label_Return0

label_Return0:
  xor eax, eax
label_Return:
  mov rsp, rbp
  pop rbp
  ret

WndProc endp

align 16
main proc
  ; 32B home space, 80B WNDCLASSEXW, 96B for params of CreateWindowExA
  fpd = 70h

  ; local variables
  wc = -50h
  msg = -30h

  push rbp
  push r13
  push r12
  push rsi
  push rdi
  mov rbp, rsp
  sub rsp, fpd

  call SetProcessDPIAware

  ; hInst = GetModuleHandleA(NULL)
  xor ecx, ecx
  call GetModuleHandleA
  mov qword ptr [hInst], rax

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

  ; lpXM = Allocate(0x40000)
  mov rcx, 40000h
  call Allocate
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
  ;call uFMOD_PlaySong
  ;test rax, rax
  ;jz label_Error

  ; Free(lpXM)
  mov rcx, rdi          ; hHeap
  call Free

  ; ZeroMemory(&wc, 0x50)
  lea rdi, [rbp+wc]
  xor eax, eax
  xor ecx, ecx
  mov cl, 0Ah
  rep stosq
  ; wc.cbSize = sizeof(wc);
  mov dword ptr [rbp+wc], 50h
  ; wc.style = CS_HREDRAW | CS_VREDRAW;
  mov dword ptr [rbp+wc+4h], 3h
  ; wc.lpfnWndProc = WndProc;
  lea rdx, [WndProc]
  mov qword ptr [rbp+wc+8h], rdx
  ; wc.hInstance = hInst
  mov rax, qword ptr [hInst]
  mov qword ptr [rbp+wc+18h], rax
  ; wc.lpszClassName = "SkyLuaAsmWindow"
  lea rdx, [szClassName]
  mov qword ptr [rbp+wc+40h], rdx
  ; RegisterClassExA(&wc)
  lea rcx, [rbp+wc]
  call RegisterClassExA

  ; CreateWindowExA(
  ;   0,
  ;   "SkyLuaAsmWindow",
  ;   "SkyLuaAsmWindow",
  ;   WS_OVERLAPPEDWINDOW,
  ;   CW_USEDEFAULT, CW_USEDEFAULT,
  ;   480, 260,
  ;   NULL,
  ;   NULL,
  ;   hInst,
  ;   NULL
  ; )
  xor ecx, ecx                 ; dwExStyle
  mov qword ptr [rsp+58h], rcx ; lpParam
  mov rax, qword ptr [hInst]
  mov qword ptr [rsp+50h], rcx ; hInstance
  mov qword ptr [rsp+48h], rcx ; hMenu
  mov qword ptr [rsp+40h], rcx ; hWndParent
  mov eax, 320
  mov dword ptr [rsp+38h], eax ; nHeight
  mov eax, 480
  mov dword ptr [rsp+30h], eax ; nWidth
  mov dword ptr [rsp+28h], eax ; Y
  mov eax, 80000000h
  mov dword ptr [rsp+20h], eax ; X
  mov r9d, 00CF0000h           ; dwStyle
  lea rdx, [szClassName]       ; lpWindowName
  mov r8, rdx                  ; lpClassName
  call CreateWindowExA
  mov qword ptr [hWnd], rax

  mov rcx, rax
  mov edx, 1
  call ShowWindow

label_MessageLoop:
  lea rsi, [rbp+msg]
  mov rcx, rsi
  xor edx, edx
  mov r8d, edx
  mov r9d, edx
  call GetMessageA
  test eax, eax
  jz label_Exit

  mov rcx, rsi
  call TranslateMessage
  mov rcx, rsi
  call DispatchMessageA

  jmp label_MessageLoop

label_Exit:
  ; uFMOD_PlaySong(NULL, NULL, 0)
  xor ecx, ecx
  mov rdx, rcx
  mov r8d, ecx
  call uFMOD_PlaySong

  ; return 0
  xor eax, eax

label_Return:
  mov rsp, rbp
  pop rdi
  pop rsi
  pop r12
  pop r13
  pop rbp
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
