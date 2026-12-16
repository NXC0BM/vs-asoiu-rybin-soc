; Scan 18 candidate starts. Pattern lives at 0x20, result at 0x30.
    LDI r1, 0
    LDI r2, 18
    LDI r3, 0x20
    LDI r4, 1
    LOAD r5, r3, 0
    LOAD r6, r3, 1
    LOAD r7, r3, 2
loop:
    LOAD r8, r1, 0
    BNE r8, r5, next
    LOAD r8, r1, 1
    BNE r8, r6, next
    LOAD r8, r1, 2
    BEQ r8, r7, found
next:
    ADD r1, r1, r4
    BNE r1, r2, loop
    LDI r1, -1
found:
    LDI r9, 0x30
    STORE r1, r9, 0
    HALT
