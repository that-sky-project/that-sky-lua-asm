;; Must be compiled with jasm.

.x64
.model flat, fastcall

HWND typedef ptr QWORD
UINT typedef DWORD
WPARAM typedef QWORD
LPARAM typedef QWORD

.data
  FindWindowW dq 0
  SetWindowLongPtrA dq 0
  SetWindowLongPtrW dq 0
  GetWindowLongPtrA dq 0
  GetWindowLongPtrW dq 0
  CallWindowProcA dq 0
  CallWindowProcW dq 0

  lpPrevWndProc dq 0
  g_lua dq 0

.code
option casemap:none
option win64:0

; void Entry(void)
Entry proc
  fpd = 28h

  push rsi
  sub rsp, fpd

  ; rax = PEB
  mov rax, gs:[60h]
  ; rax = PEB->Ldr
  mov rax, [rax+18h]
  ; rsi = PEB.Ldr->InMemOrderModuleList.Flink
  mov rsi, [rax+10h]

  add rsp, fpd
  pop rsi
  ret

Entry endp

; int FNV1a(const char *)
FNV1a proc
  kBasis = 0811C9DC5h ; offset basis
  kPrime = 001000193h ; prime

  mov eax, kBasis
  mov r8d, kPrime

  ; Direct return if '\0'.
  movzx r9d, byte ptr [rcx]
  test r9d, r9d
  jz label_Done

label_Loop:
  ; c = *s
  movzx r9d, byte ptr [rcx]
  ; s++
  inc rcx

  ; Return if '\0'.
  test r9d, r9d
  jz label_Done

  ; hash ^= c
  xor eax, r9d
  ; hash *= prime
  imul eax, r8d

  jmp label_Loop

label_Done:
  ret

FNV1a endp

; LRESULT WndProcHookA(HWND, UINT, WPARAM, LPARAM)
WndProcHookA proc
  fpd = 38h
  game = -8h

  sub rsp, fpd

  mov r10, r9                     ; r10 = lParam (5th arg, goes on the stack)

  ; Return if lpPrevWndProc is not cached.
  mov rax, [lpPrevWndProc]
  test rax, rax
  jz label_NoPrev

  ; Call previous window process.
  mov qword ptr [rsp+20h], r10    ; lParam
  mov r9, r8                      ; wParam
  mov r8, rdx                     ; uMsg
  mov rdx, rcx                    ; hWnd
  mov rcx, [lpPrevWndProc]        ; lpPrevWndFunc
  call qword ptr [CallWindowProcA]

label_NoPrev:
  add rsp, fpd
  ret

WndProcHookA endp

Thread proc



Thread endp

end
