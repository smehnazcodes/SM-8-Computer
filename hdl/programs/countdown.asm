    LDI A, 3
    LDI B, 1
loop:
    SUB
    JZ done
    JNZ loop
    HALT             ; Not reached: zero and nonzero exhaust the two cases.
done:
    JNZ unexpected   ; A is zero, so this branch must fall through.
    HALT
unexpected:
    LDI B, 0xEE      ; The test fails if this instruction runs.
    HALT
