# Quick start

HeapScope records every heap allocation a Windows program makes, then tells you where the memory
went and what was never freed. It works on 64-bit programs, with no source changes.

## 1. Install

Download `heapscope-<version>.zip` from the
[releases page](https://github.com/RRI-Atharv37/heapscope/releases), unpack it and put the folder
on `PATH`; `heapscope.exe` and `heapscope_capture.dll` must stay together. The beta binaries are
not code-signed yet, so SmartScreen, Windows 11 Smart App Control or antivirus may warn about or
block them; see [troubleshooting](troubleshooting.md#blocked-by-windows-or-antivirus) for what that
looks like and what to do. If anything goes wrong later, start there.

To build from source instead, you need Rust, the Visual Studio Build Tools with the Windows SDK,
and CMake for the samples:

```bash
cargo build --release
cmake -S samples -B build/samples
cmake --build build/samples --config RelWithDebInfo
```

The tool is then `target\x86_64-pc-windows-msvc\release\heapscope.exe` (the build targets the 64-bit
MSVC triple explicitly), and the demo program below is
`build\samples\RelWithDebInfo\leak-demo.exe`.

## 2. Record a run

The zip comes with a small demo program, `demo\leak-demo.exe` (with its `.pdb`), that leaks
memory on purpose. Open a terminal in the folder you unpacked and run:

```bash
heapscope run -o leak.hstrace -- demo\leak-demo.exe
```

Everything after `--` is your program and its arguments. The trace is written to `leak.hstrace`.
`leak-demo.exe` deliberately leaks 100 blocks of 1 KiB (`operator new`) and 10 blocks of 64 KiB
(`malloc`), so the analysis below should list those two call paths (`leak_site_a`, `leak_site_b`)
as leak candidates, about 740 KiB in total, plus a little loader and runtime noise. If it does,
everything works. Then try it on your own program the same way:
`heapscope run -o app.hstrace -- path\to\app.exe --its --arguments`.

Build your own program with debug info (a `.pdb` next to the exe, or on `_NT_SYMBOL_PATH`) or the
report shows `module+0xoffset` instead of function names and lines.

To profile a program that is already running, use `heapscope attach --pid 1234 --duration 30s`;
that shows growth since the attach, not leaks. `--sample N` lowers the
overhead and `--min-lifetime` shrinks traces of allocation-heavy programs; see [capture options](capture-options.md).

## 3. Read the result

```bash
heapscope analyze leak.hstrace
```

You get the totals and peak, the top allocation sites with source locations, and **leak
candidates**: allocations still live when the program ended, grouped by call path. A candidate is
evidence, not proof; see the [report guide](report-guide.md) for what it means and how to silence
memory that is meant to live until exit (`--suppressions rules.txt`).

## Open it in a browser

```bash
heapscope report leak.hstrace -o report.html
```

`report.html` is one file that opens offline in any browser (`analyze --html report.html` writes it
alongside the console report). The Summary tab has the headline numbers, top call paths and leak
candidates; Call tree lets you expand, sort and search every call path; Flame graph shows the same
tree as boxes you can click to zoom into. A banner above every tab says when the numbers are
estimates or lower bounds (sampled, attached late, short-lived allocations folded, events lost).

## 4. Compare two runs

```bash
heapscope diff before.hstrace after.hstrace
heapscope diff app.hstrace --markers start stop
```

## 5. Use it from scripts

```bash
heapscope analyze leak.hstrace -o summary.json
```

writes a versioned JSON summary, described in [json-schema.md](json-schema.md).

## 6. Fail a build on a regression (paid tier, coming later)

`heapscope-ci` will compare a run with a baseline stored in your repository and fail CI when peak
memory or leaks grew. It is a separate paid tool and is not available yet. How it will work, the
templates for GitHub Actions and Azure Pipelines, rules and exit codes are in
[ci-gate.md](ci-gate.md).
