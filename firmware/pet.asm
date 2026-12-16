; Three independent nibbles: hunger, sleep, joy. Values 0..15.
; State, animation phase and game logic belong to the firmware.
    LDI r1, 1
    LDI r2, -256
    LDI r3, -240
    LDI r4, -232
    LDI r5, 15
    LDI r6, 0x666
    LDI r7, 0
    LOAD r8, r2, 2
    JMP draw
loop:
    LOAD r9, r2, 2
    BEQ r8, r9, buttons
    ADD r8, r8, r1
    STAT_DECAY r6, r6, r1
    XOR r7, r7, r1
    JMP draw
buttons:
    LOAD r9, r2, 0
    BEQ r9, r0, loop
    LOAD r9, r2, 1
    BEQ r9, r1, feed
    LDI r10, 2
    BEQ r9, r10, sleep
    LDI r10, 3
    BEQ r9, r10, play
    JMP loop
feed:
    OR r6, r6, r5
    JMP happy
sleep:
    LDI r10, 4
    SHL r10, r5, r10
    OR r6, r6, r10
    JMP happy
play:
    LDI r10, 8
    SHL r10, r5, r10
    OR r6, r6, r10
happy:
    XOR r7, r7, r1
draw:
    ; Original pixel sprite, eyes blink and expression follows zero values.
    LDI r10, 0x3c
    STORE r10, r3, 0
    LDI r10, 0x42
    STORE r10, r3, 1
    LDI r10, 0x81
    BEQ r7, r0, eyes
    LDI r10, 0xa5
eyes:
    STORE r10, r3, 2
    LDI r10, 0x81
    STORE r10, r3, 3
    AND r11, r6, r5
    BEQ r11, r0, sad
    LDI r12, 4
    SHR r11, r6, r12
    AND r11, r11, r5
    BEQ r11, r0, sad
    LDI r12, 8
    SHR r11, r6, r12
    BEQ r11, r0, sad
    LDI r10, 0xa5
    STORE r10, r3, 4
    LDI r10, 0x99
    JMP bottom
sad:
    LDI r10, 0x99
    STORE r10, r3, 4
    LDI r10, 0xa5
bottom:
    STORE r10, r3, 5
    LDI r10, 0x42
    STORE r10, r3, 6
    LDI r10, 0x3c
    STORE r10, r3, 7
    STORE r6, r4, 0
    STORE r7, r4, 2
    STORE r0, r4, 1
    JMP loop
