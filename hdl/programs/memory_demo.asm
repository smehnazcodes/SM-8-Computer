    LDI B, 1
    LDI A, 0xFF
    ADD             ; A wraps to 0 and sets both status flags.
    LDI A, 0x5A
    STA 0xFE
    LDI A, 0xA5
    STA 0xFF
    LDI A, 0
    LDA 0xFE
    LDA 0xFF
    HALT
