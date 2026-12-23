"use strict";

const columns = "cycle,time_ns,pc,ir,fetch_valid,a,b,z,c,running,halted,illegal_opcode".split(",");
const byteFields = ["pc", "ir", "a", "b"];
const bitFields = ["fetch_valid", "z", "c", "running", "halted", "illegal_opcode"];
const signals = ["fetch_valid", "z", "c", "running"];
const fieldNames = {
    time_ns: "Simulation time", pc: "PC", ir: "Instruction register", fetch_valid: "Fetch valid",
    a: "Register A", b: "Register B", z: "Zero flag", c: "Carry flag", running: "Running",
    halted: "Halted", illegal_opcode: "Illegal opcode",
};
const byId = (id) => document.getElementById(id);
const canvas = byId("timeline");
const context = canvas.getContext("2d");
const scrubber = byId("scrubber");
let rows = [];
let selected = 0;
let timer = null;
let comparison = null;
let differences = new Map();
let firstDifferenceIndex = -1;
let addition = null;

const additionPhases = [
    "The program is in RAM. The CPU is waiting to start.",
    "Start: the controller requests the first instruction.",
    "RAM reads the LDI A opcode at address 00.",
    "The instruction register receives LDI A (10).",
    "The controller decodes LDI A and requests its operand.",
    "RAM reads the first number at address 01.",
    "The first number arrives as an operand, not an opcode.",
    "Register A captures the first number.",
    "RAM reads the LDI B opcode at address 02.",
    "The instruction register receives LDI B (11).",
    "The controller decodes LDI B and requests its operand.",
    "RAM reads the second number at address 03.",
    "The second number arrives as an operand.",
    "Register B captures the second number.",
    "RAM reads the ADD opcode at address 04.",
    "The instruction register receives ADD (20). The ALU adds A and B.",
    "A captures the 8-bit result, and the status register captures Z and C.",
    "RAM reads the HALT opcode at address 05.",
    "The instruction register receives HALT (FF).",
    "The controller halts. No more bytes are fetched.",
];

function parseTrace(csv) {
    const [header, ...lines] = csv.trim().split(/\r?\n/).filter((line) => line.trim());
    if (header?.trim() !== columns.join(",")) {
        throw new Error("Choose the trace.csv produced by the SM-8 runner.");
    }
    if (lines.length === 0) throw new Error("The trace has no clock cycles.");

    let previousCycle = -1;
    let previousTime = -1;
    return lines.map((line, index) => {
        const values = line.split(",").map((value) => value.trim().toLowerCase());
        const row = Object.fromEntries(columns.map((name, field) => [name, values[field]]));
        const cycle = Number(row.cycle);
        const time = Number(row.time_ns);
        if (values.length !== columns.length ||
            !/^\d+$/.test(row.cycle) || !Number.isSafeInteger(cycle) || cycle <= previousCycle ||
            !/^\d+$/.test(row.time_ns) || !Number.isSafeInteger(time) || time < previousTime ||
            byteFields.some((name) => !/^[0-9a-fxz]{2}$/.test(row[name])) ||
            bitFields.some((name) => !/^[01xz]$/.test(row[name]))) {
            throw new Error(`Invalid trace values on data row ${index + 1}.`);
        }
        previousCycle = cycle;
        previousTime = time;
        row.cycle = cycle;
        row.time_ns = time;
        return row;
    });
}

function stopPlayback() {
    clearInterval(timer);
    timer = null;
}

function selectCycle(index) {
    stopPlayback();
    selected = Math.max(0, Math.min(rows.length - 1, index));
    render();
}

function showTrace(text, source) {
    showRows(parseTrace(text), source);
}

function showRows(loadedRows, source, operands = null) {
    stopPlayback();
    rows = loadedRows;
    selected = 0;
    addition = operands;
    byId("source").textContent = source;
    byId("load-error").hidden = true;
    scrubber.max = rows.length - 1;
    compareTraces();
    render();
}

function buildAdditionTrace(left, right) {
    const hexByte = (value) => value.toString(16).padStart(2, "0");
    const sum = left + right;
    const lowByte = sum & 0xff;
    // This fixed LDI A / LDI B / ADD / HALT program never branches, so
    // operands change the data and flags, not the recorded RTL cycle timing.
    return parseTrace(byId("addition-trace").textContent).map((row) => {
        if (row.cycle >= 6 && row.cycle <= 8) row.ir = hexByte(left);
        if (row.cycle >= 12 && row.cycle <= 14) row.ir = hexByte(right);
        if (row.cycle >= 7) row.a = hexByte(row.cycle < 16 ? left : lowByte);
        if (row.cycle >= 13) row.b = hexByte(right);
        if (row.cycle >= 16) {
            row.z = lowByte === 0 ? "1" : "0";
            row.c = sum > 255 ? "1" : "0";
        }
        return row;
    });
}

function renderAddition(row) {
    const detail = byId("addition-step");
    detail.hidden = addition === null;
    if (!addition) return;

    const { left, right } = addition;
    const result = row.cycle >= 16
        ? ` ${left} + ${right} = ${left + right}; A holds ${Number.parseInt(row.a, 16)}, Z=${row.z}, C=${row.c}.`
        : "";
    detail.textContent = `Cycle ${row.cycle}: ${additionPhases[row.cycle]}${result}`;
}

function compareTraces() {
    differences = new Map();
    firstDifferenceIndex = -1;
    byId("comparison").hidden = comparison === null;
    if (!comparison) return;

    const reference = new Map(rows.map((row) => [row.cycle, row]));
    const compared = new Map(comparison.rows.map((row) => [row.cycle, row]));
    const cycles = new Set([...reference.keys(), ...compared.keys()]);
    let firstDifference = Infinity;
    for (const cycle of cycles) {
        const original = reference.get(cycle);
        const alternate = compared.get(cycle);
        const fields = original && alternate
            ? Object.keys(fieldNames).filter((field) => original[field] !== alternate[field])
            : [];
        if (!original || !alternate || fields.length) {
            differences.set(cycle, { original, alternate, fields });
            firstDifference = Math.min(firstDifference, cycle);
        }
    }

    const summary = byId("comparison-summary");
    summary.dataset.different = String(differences.size > 0);
    firstDifferenceIndex = rows.findIndex((row) => row.cycle === firstDifference);
    byId("first-difference").hidden = firstDifferenceIndex < 0;
    if (differences.size === 0) {
        summary.textContent = `${comparison.name}: all ${cycles.size} cycle samples match.`;
    } else {
        const location = firstDifferenceIndex < 0 ? " (absent from the reference trace)" : "";
        summary.textContent = `${comparison.name}: ${differences.size} of ${cycles.size} cycle samples differ. First difference: cycle ${firstDifference}${location}.`;
    }
}

function renderComparison(row) {
    if (!comparison) return;
    const difference = differences.get(row.cycle);
    const detail = byId("comparison-detail");
    const values = byId("comparison-values");
    values.hidden = !difference?.alternate;
    if (!difference) {
        detail.textContent = `Cycle ${row.cycle}: no differences.`;
    } else if (!difference.alternate) {
        detail.textContent = `Cycle ${row.cycle}: missing from the comparison trace.`;
    } else {
        detail.textContent = `Differences at cycle ${row.cycle}:`;
        byId("difference-fields").replaceChildren(...difference.fields.map((field) => {
            const tr = document.createElement("tr");
            for (const label of [fieldNames[field], row[field], difference.alternate[field]]) {
                tr.insertCell().textContent = label;
            }
            return tr;
        }));
    }
}

function showBits(field, value) {
    const bits = Array.from(value, (digit) => {
        if (digit === "x" || digit === "z") return digit.toUpperCase().repeat(4);
        return Number.parseInt(digit, 16).toString(2).padStart(4, "0");
    }).join("");
    byId(field + "-bits").replaceChildren(...Array.from(bits, (bit) => {
        const cell = document.createElement("span");
        cell.textContent = bit;
        cell.classList.toggle("on", bit === "1");
        return cell;
    }));
}

function nearbyWindow(limit) {
    const length = Math.min(limit, rows.length);
    return {
        start: Math.max(0, Math.min(rows.length - length, selected - Math.floor(length / 2))),
        length,
    };
}

function renderTable() {
    const { start, length } = nearbyWindow(7);
    byId("cycles").replaceChildren(...rows.slice(start, start + length).map((row, offset) => {
        const index = start + offset;
        const tr = document.createElement("tr");
        tr.classList.toggle("selected", index === selected);
        const different = differences.has(row.cycle);
        tr.classList.toggle("different", different);
        const link = document.createElement("button");
        link.type = "button";
        link.textContent = row.cycle;
        link.setAttribute("aria-label", `Go to cycle ${row.cycle}${different ? ", traces differ" : ""}`);
        if (index === selected) link.setAttribute("aria-current", "true");
        link.addEventListener("click", () => {
            selectCycle(index);
            byId("cycles").querySelector('[aria-current="true"]').focus();
        });
        tr.insertCell().append(link);
        for (const field of ["pc", "ir", "a", "b", "z", "c", "fetch_valid"]) {
            tr.insertCell().textContent = row[field].toUpperCase();
        }
        return tr;
    }));
}

function timelineWindow() {
    return nearbyWindow(Math.min(72, Math.max(12, Math.floor(canvas.clientWidth / 8))));
}

function renderTimeline() {
    const width = canvas.clientWidth;
    const height = canvas.clientHeight;
    const ratio = window.devicePixelRatio || 1;
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    context.setTransform(ratio, 0, 0, ratio, 0, 0);

    const { start, length } = timelineWindow();
    const cellWidth = width / length;
    const visible = rows.slice(start, start + length);
    const colors = getComputedStyle(canvas);
    const amber = colors.getPropertyValue("--amber");
    const mint = colors.getPropertyValue("--mint");
    context.fillStyle = colors.getPropertyValue("--raised");
    context.fillRect((selected - start) * cellWidth, 0, cellWidth, 116);
    context.fillStyle = colors.getPropertyValue("--error");
    visible.forEach((row, index) => {
        if (differences.has(row.cycle)) context.fillRect(index * cellWidth, 0, cellWidth, 3);
    });

    signals.forEach((signal, track) => {
        const top = track * 29;
        context.strokeStyle = colors.getPropertyValue("--border");
        context.beginPath();
        context.moveTo(0, top + 28.5);
        context.lineTo(width, top + 28.5);
        context.stroke();

        context.strokeStyle = track === 0 ? amber : mint;
        context.lineWidth = 2;
        context.beginPath();
        visible.forEach((row, index) => {
            const x = index * cellWidth;
            const y = top + (row[signal] === "1" ? 7 : row[signal] === "0" ? 21 : 14);
            if (index === 0) context.moveTo(x, y);
            else context.lineTo(x, y);
            context.lineTo(x + cellWidth, y);
        });
        context.stroke();
        context.lineWidth = 1;
    });

    const cursor = (selected - start + .5) * cellWidth;
    context.strokeStyle = amber;
    context.beginPath();
    context.moveTo(cursor, 0);
    context.lineTo(cursor, 116);
    context.stroke();
    context.fillStyle = colors.getPropertyValue("--muted");
    context.font = '11px Consolas, monospace';
    context.textAlign = "left";
    context.fillText(`Cycle ${visible[0].cycle}`, 0, 132);
    context.textAlign = "right";
    context.fillText(`Cycle ${visible.at(-1).cycle}`, width, 132);
}

function render() {
    const row = rows[selected];
    const previous = rows[selected - 1];
    const status = row.illegal_opcode === "1" ? "fault"
        : row.halted === "1" ? "halted" : row.running === "1" ? "running" : "idle";
    byId("status").dataset.state = status;
    byId("status").textContent = { fault: "Illegal opcode", halted: "Halted", running: "Running", idle: "Idle" }[status];
    for (const field of [...byteFields, "z", "c"]) {
        const value = row[field].toUpperCase();
        const element = byId(field);
        element.textContent = byteFields.includes(field) ? "0x" + value : value;
        element.classList.toggle("changed", Boolean(previous && previous[field] !== row[field]));
        element.dataset.value = row[field];
    }
    for (const field of ["pc", "a", "b"]) showBits(field, row[field]);
    byId("ir-note").textContent = row.fetch_valid === "1" ? "Byte arrived this cycle" : "Latched byte";
    byId("time-label").textContent = `${row.time_ns} ns · simulation time`;
    byId("cycle-label").textContent = `Cycle ${row.cycle} / ${rows.at(-1).cycle}`;
    scrubber.value = selected;
    scrubber.setAttribute("aria-valuetext", `Cycle ${row.cycle}`);
    byId("previous").disabled = selected === 0;
    byId("next").disabled = selected === rows.length - 1;
    byId("play").disabled = rows.length < 2;
    byId("play").textContent = timer === null ? "Play" : "Pause";
    renderTimeline();
    renderTable();
    renderComparison(row);
    renderAddition(row);
}

function showCountdown() {
    cancelReferenceUpload();
    showTrace(byId("countdown-trace").textContent, "countdown.asm · simulator trace");
}

byId("previous").addEventListener("click", () => selectCycle(selected - 1));
byId("next").addEventListener("click", () => selectCycle(selected + 1));
scrubber.addEventListener("input", () => selectCycle(Number(scrubber.value)));
canvas.addEventListener("click", (event) => {
    const { start, length } = timelineWindow();
    const offset = Math.floor(event.offsetX * length / canvas.clientWidth);
    selectCycle(start + Math.max(0, Math.min(length - 1, offset)));
});
byId("play").addEventListener("click", () => {
    if (timer !== null) {
        stopPlayback();
    } else {
        if (selected === rows.length - 1) selected = 0;
        timer = setInterval(() => {
            selected++;
            if (selected === rows.length - 1) stopPlayback();
            render();
        }, 280);
    }
    render();
});
byId("sample").addEventListener("click", showCountdown);
byId("addition-form").addEventListener("submit", (event) => {
    event.preventDefault();
    const left = byId("operand-a").valueAsNumber;
    const right = byId("operand-b").valueAsNumber;
    cancelReferenceUpload();
    showRows(buildAdditionTrace(left, right), `${left} + ${right} · addition trace`, { left, right });
});

function bindTraceInput(id, useTrace) {
    let revision = 0;
    byId(id).addEventListener("change", async (event) => {
        const input = event.currentTarget;
        const file = input.files[0];
        if (!file) return;
        input.value = "";
        const ticket = ++revision;
        try {
            const contents = await file.text();
            if (ticket === revision) {
                useTrace(contents, file.name);
                byId("load-error").hidden = true;
            }
        } catch (error) {
            if (ticket === revision) {
                byId("load-error").textContent = `${file.name}: ${error.message}`;
                byId("load-error").hidden = false;
            }
        }
    });
    return () => { revision++; };
}

const cancelReferenceUpload = bindTraceInput("trace-file", showTrace);
const cancelComparisonUpload = bindTraceInput("comparison-file", (contents, name) => {
    comparison = { rows: parseTrace(contents), name };
    stopPlayback();
    compareTraces();
    render();
});
byId("first-difference").addEventListener("click", () => {
    selectCycle(firstDifferenceIndex);
});
byId("clear-comparison").addEventListener("click", () => {
    cancelComparisonUpload();
    comparison = null;
    byId("load-error").hidden = true;
    compareTraces();
    render();
    byId("comparison-file").focus();
});

new ResizeObserver(renderTimeline).observe(canvas);
showCountdown();
