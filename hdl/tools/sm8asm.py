"""Assemble SM-8 instructions into one hexadecimal byte per line."""

import argparse
import re
from pathlib import Path


SINGLE_BYTE_OPCODES = {
    "NOP": 0x00,
    "ADD": 0x20,
    "SUB": 0x21,
    "AND": 0x22,
    "OR": 0x23,
    "XOR": 0x24,
    "HALT": 0xFF,
}
LDI_OPCODES = {"A": 0x10, "B": 0x11}
ADDRESS_OPCODES = {"JMP": 0x30, "JZ": 0x31, "JNZ": 0x32, "LDA": 0x40, "STA": 0x41}
LABEL_NAME = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
MEMORY_SIZE = 256


def parse_byte(text: str) -> int:
    if re.fullmatch(r"0x[0-9a-f]+|0b[01]+|[0-9]+", text, re.IGNORECASE) is None:
        raise ValueError(f"expected a decimal, 0x hex, or 0b binary byte; got {text!r}")
    base = 0 if text.lower().startswith(("0x", "0b")) else 10
    value = int(text, base)
    if not 0 <= value <= 255:
        raise ValueError(f"immediate value {text!r} is outside 0–255")
    return value


def encode_instruction(line: str) -> tuple[bytes, str | None]:
    fields = line.split(maxsplit=1)
    mnemonic = fields[0].upper()
    if mnemonic == "LDI":
        if len(fields) == 1:
            raise ValueError("expected LDI A, <byte> or LDI B, <byte>")
        register, comma, immediate = fields[1].partition(",")
        register = register.strip().upper()
        if not comma or register not in LDI_OPCODES:
            raise ValueError("expected LDI A, <byte> or LDI B, <byte>")
        return bytes((LDI_OPCODES[register], parse_byte(immediate.strip()))), None

    if mnemonic in ADDRESS_OPCODES:
        if len(fields) == 1:
            raise ValueError(f"expected {mnemonic} <address or label>")
        target = fields[1]
        opcode = ADDRESS_OPCODES[mnemonic]
        if LABEL_NAME.fullmatch(target):
            return bytes((opcode, 0)), target.upper()
        return bytes((opcode, parse_byte(target))), None

    if mnemonic not in SINGLE_BYTE_OPCODES:
        raise ValueError(f"unknown instruction {mnemonic!r}")
    if len(fields) != 1:
        raise ValueError(f"{mnemonic} takes no operands")
    return bytes((SINGLE_BYTE_OPCODES[mnemonic],)), None


def assemble(source: str) -> bytes:
    program = bytearray()
    labels: dict[str, int] = {}
    pending_targets: list[tuple[int, str, int]] = []
    for line_number, raw_line in enumerate(source.splitlines(), start=1):
        line = raw_line.partition(";")[0].strip()
        if not line:
            continue
        try:
            if ":" in line:
                name, _, line = line.partition(":")
                name = name.strip()
                if LABEL_NAME.fullmatch(name) is None:
                    raise ValueError(f"invalid label name {name!r}")
                name = name.upper()
                if name in labels:
                    raise ValueError(f"duplicate label {name!r}")
                if len(program) >= MEMORY_SIZE:
                    raise ValueError(f"label {name!r} is beyond the last RAM address")
                labels[name] = len(program)
                line = line.strip()
                if not line:
                    continue

            encoded, label = encode_instruction(line)
            program.extend(encoded)
            if len(program) > MEMORY_SIZE:
                raise ValueError(f"program exceeds {MEMORY_SIZE} bytes of RAM")
            if label is not None:
                pending_targets.append((len(program) - 1, label, line_number))
        except ValueError as error:
            raise ValueError(f"line {line_number}: {error}") from None

    if not program:
        raise ValueError("program contains no instructions")

    for byte_index, label, line_number in pending_targets:
        if label not in labels:
            raise ValueError(f"line {line_number}: undefined label {label!r}")
        program[byte_index] = labels[label]

    return bytes(program)


def hex_image(program: bytes) -> bytes:
    return "".join(f"{byte:02X}\n" for byte in program).encode("ascii")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="assembly source file")
    parser.add_argument("-o", "--output", type=Path, required=True, help="output hex file")
    args = parser.parse_args()

    try:
        if args.source.resolve() == args.output.resolve():
            raise ValueError("source and output must be different files")
        program = assemble(args.source.read_text(encoding="utf-8-sig"))
        args.output.write_bytes(hex_image(program))
    except (OSError, ValueError) as error:
        parser.exit(1, f"{args.source}: {error}\n")

    print(f"Assembled {len(program)} bytes -> {args.output}")


if __name__ == "__main__":
    main()
