"""Assemble and simulate an SM-8 program, saving its waveform and cycle trace."""

import argparse
import shutil
import subprocess
from itertools import zip_longest
from pathlib import Path

from sm8asm import assemble, hex_image


SIMULATION_FILES = ("sm8_run.vvp", "trace.csv", "program.vcd")


def simulate(
    project: Path, iverilog: str, vvp: str, sources: list[str], build: Path,
    image: Path, max_cycles: int,
) -> tuple[int, Path]:
    (project / build).mkdir(parents=True, exist_ok=True)
    compiled, trace, waveform = (build / name for name in SIMULATION_FILES)
    subprocess.run(
        [iverilog, "-g2012", "-s", "sm8_run_tb", "-o", str(compiled),
         *sources, "hdl/tb/sm8_run_tb.sv"],
        cwd=project, check=True,
    )
    # Don't compare an old trace if the new simulation fails before opening it.
    (project / trace).write_bytes(b"")
    result = subprocess.run(
        [vvp, str(compiled), f"+program={image.as_posix()}", f"+trace={trace.as_posix()}",
         f"+waveform={waveform.as_posix()}", f"+max_cycles={max_cycles}"],
        cwd=project,
    )
    print(f"Trace: {project / trace}\nWaveform: {project / waveform}", flush=True)
    return result.returncode, project / trace


def compare_traces(rtl_trace: Path, netlist_trace: Path) -> int:
    rtl_rows = rtl_trace.read_text(encoding="ascii").splitlines()
    netlist_rows = netlist_trace.read_text(encoding="ascii").splitlines()
    if len(rtl_rows) < 2 or len(netlist_rows) < 2:
        raise ValueError("one of the simulations did not produce a cycle trace")

    for line, (rtl, netlist) in enumerate(zip_longest(rtl_rows, netlist_rows), start=1):
        if rtl != netlist:
            raise ValueError(f"trace mismatch on CSV line {line}: RTL {rtl!r}, netlist {netlist!r}")

    return len(rtl_rows) - 1


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="assembly source file")
    parser.add_argument("--max-cycles", type=int, default=1000, help="execution cycle limit")
    parser.add_argument("--check-netlist", action="store_true",
                        help="also run the Yosys netlist and compare the cycle traces")
    args = parser.parse_args()

    if not 1 <= args.max_cycles <= 2**31 - 1:
        parser.error("--max-cycles must be a positive 32-bit signed integer")

    iverilog = shutil.which("iverilog")
    vvp = shutil.which("vvp")
    if not iverilog or not vvp:
        parser.error("iverilog and vvp must be on PATH; use your OSS CAD Suite terminal")
    yosys = shutil.which("yosys") if args.check_netlist else None
    if args.check_netlist and not yosys:
        parser.error("yosys must be on PATH for --check-netlist")

    project = Path(__file__).resolve().parents[2]
    build = Path("hdl/build/run")
    image = build / "program.hex"
    netlist_build = build / "netlist"
    netlist = netlist_build / "sm8_synth.v"
    outputs = [image, *(build / name for name in SIMULATION_FILES)]
    if yosys:
        outputs += [netlist, *(netlist_build / name for name in SIMULATION_FILES)]

    try:
        source = args.source.resolve()
        if any(source == (project / output).resolve() for output in outputs):
            raise ValueError("the source must not be in the runner's generated output files")
        program = assemble(source.read_text(encoding="utf-8-sig"))
        (project / build).mkdir(parents=True, exist_ok=True)
        (project / image).write_bytes(hex_image(program))
        sources = [
            path.relative_to(project).as_posix() for path in sorted((project / "hdl/rtl").glob("*.sv"))
        ]
        print("Simulating RTL", flush=True)
        rtl_status, rtl_trace = simulate(
            project, iverilog, vvp, sources, build, image, args.max_cycles,
        )

        if yosys:
            print("Synthesizing a generic gate-level netlist", flush=True)
            (project / netlist_build).mkdir(parents=True, exist_ok=True)
            source_list = " ".join(f'"{path}"' for path in sources)
            script = (f"read_verilog -sv {source_list}; synth -top sm8_cpu -flatten -noabc; "
                      f'check -assert; write_verilog -noattr "{netlist.as_posix()}"')
            subprocess.run([yosys, "-Q", "-T", "-q", "-p", script], cwd=project, check=True)

            print("Simulating synthesized netlist", flush=True)
            netlist_status, netlist_trace = simulate(
                project, iverilog, vvp, [netlist.as_posix()], netlist_build, image, args.max_cycles,
            )
            samples = compare_traces(rtl_trace, netlist_trace)
            if rtl_status != netlist_status:
                raise ValueError(f"exit status differs: RTL {rtl_status}, netlist {netlist_status}")
            print(f"PASS: RTL and synthesized netlist match at all {samples} clock samples.")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"SM-8: {error}\n")

    raise SystemExit(rtl_status)


if __name__ == "__main__":
    main()
