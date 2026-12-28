.global _start
.text
_start:
    mov %rsp, %rdi
    and $-16, %rsp
    call su_main
    mov %eax, %edi
    mov $60, %eax
    syscall
