option casemap:none

; kernel32
includelib kernel32.lib
extern VirtualAlloc:PROC
extern CreateRemoteThread:PROC

; user32
includelib user32.lib
extern MessageBoxA:PROC
extern SetProcessDPIAware:PROC

; uFMOD
includelib ufmod64_static.lib
extern uFMOD_PlaySong:PROC

.data

  szText     DB "Hello from DllMain!", 0
  szCaption  DB "x64 DLL", 0
  szSongName DB "BGM", 0

.code

main proc
  fpd = 28h

  sub rsp, fpd

  call SetProcessDPIAware

  ; xor rcx, rcx
  ; call GetProcessHandle

  lea rcx, [szSongName]     ; Resource ID
  ;mov rcx, 65h
  xor rdx, rdx              ; NULL
  mov r8d, edx              ; XM_RESOURCE
  call uFMOD_PlaySong

  xor rcx, rcx              ; hWnd = NULL
  lea rdx, [szText]         ; lpText
  lea r8,  [szCaption]      ; lpCaption
  mov r9d, 40h              ; uType = MB_OK (0) | MB_ICONINFORMATION (40h)
  call MessageBoxA



  xor eax, eax

  add rsp, fpd
  ret

main endp

END
