    JMP entry       ; Forward jump: skip both HALT and the unwanted load.
done:
    HALT
    LDI A, 0xEE
entry:
    LDI A, 0x2A
    JMP done        ; Backward jump: stop without changing B.
    LDI B, 0x99
    HALT
