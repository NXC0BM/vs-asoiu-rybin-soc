; Mailbox events 0..0x7fff are signed 15-bit input.
; 0x8000 add, 0x8001 subtract, 0x8002 clear.
; RAM[0x40..0x4f] is the stack. r2 points to next free cell.
    .equ stack, 0x40
    LDI r1, stack
    MOV r2, r1
    LDI r3, stack + 16
    LDI r4, -256
    LDI r5, -232
    LDI r6, 1
    LDI r7, 2
    LDI r8, 15
    SHL r9, r6, r8
    LDI r8, 14
    SHL r10, r6, r8
    JMP empty
poll:
    LOAD r11, r4, 0
    BEQ r11, r0, poll
    LOAD r11, r4, 1
    AND r12, r11, r9
    BNE r12, r0, operation
    BEQ r2, r3, full
    AND r12, r11, r10
    BEQ r12, r0, push
    OR r11, r11, r9
push:
    STORE r11, r2, 0
    ADD r2, r2, r6
    JMP show
operation:
    XOR r12, r11, r9
    BEQ r12, r7, clear
    SLT r13, r12, r7
    BEQ r13, r0, bad
    SUB r13, r2, r1
    SLT r14, r13, r7
    BNE r14, r0, under
    LOAD r13, r2, -2
    LOAD r14, r2, -1
    BEQ r12, r0, plus
    SUB r11, r13, r14
    ; Signed overflow: operands differ in sign, result differs from lhs.
    XOR r15, r13, r14
    JMP overflow_check
plus:
    ADD r11, r13, r14
    ; Signed overflow: operands have the same sign, result differs from lhs.
    XOR r15, r13, r14
    NOT r15, r15
overflow_check:
    XOR r14, r13, r11
    AND r15, r15, r14
    AND r15, r15, r9
    BNE r15, r0, overflow
    SUB r2, r2, r6
    STORE r11, r2, -1
show:
    SUB r13, r2, r1
    JMP publish
clear:
    MOV r2, r1
empty:
    MOV r11, r0
    MOV r13, r0
    JMP publish
under:
    LDI r13, 0x101
    JMP error
full:
    LDI r13, 0x102
    JMP error
overflow:
    LDI r13, 0x103
    JMP error
bad:
    LDI r13, 0x104
error:
    MOV r11, r0
    BEQ r2, r1, publish
    LOAD r11, r2, -1
publish:
    STORE r11, r5, 0
    STORE r13, r5, 2
    STORE r0, r5, 1
    JMP poll
