<div align="center">

# HeapScope

**See where your Windows program's memory goes.**

A heap profiler for 64-bit Windows programs. Run your unmodified C, C++ or Rust program under it,
then find out what used the memory, what was never freed, and what changed between two runs.

[![Release](https://img.shields.io/github/v/release/RRI-Atharv37/heapscope?include_prereleases&label=release)](https://github.com/RRI-Atharv37/heapscope/releases)
[![CI](https://github.com/RRI-Atharv37/heapscope/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/RRI-Atharv37/heapscope/actions/workflows/ci.yml)
[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)
![Platform: Windows x64](https://img.shields.io/badge/platform-Windows%20x64-0078D6)

**[Download](https://github.com/RRI-Atharv37/heapscope/releases)** ·
[Quick start](docs/quick-start.md) ·
[Docs](docs/README.md) ·
[Discussions](https://github.com/RRI-Atharv37/heapscope/discussions) ·
[Changelog](CHANGELOG.md)

![Timeline: live memory over time with markers and the peak](docs/images/report-timeline.png)

</div>

## Try it in two minutes

Download the zip from [Releases](https://github.com/RRI-Atharv37/heapscope/releases), unpack it,
open a terminal in that folder and run the demo that comes with it:

```powershell
.\heapscope.exe run -o leak.hstrace -- demo\leak-demo.exe
.\heapscope.exe analyze leak.hstrace
.\heapscope.exe report leak.hstrace -o report.html
```

`analyze` names the demo's two deliberate leaks, with source file and line. `report.html` is the
interactive report shown above. Then do the same with your own program:

```powershell
heapscope run -o app.hstrace -- path\to\app.exe --your --arguments
```

## What you get

- **No changes to your program.** `heapscope run` starts it under the profiler, and
  `heapscope attach --pid N` joins one that is already running. Your own programs need no admin
  rights.
- **Every heap allocation with its call stack.** That covers `malloc`, `new`, `HeapAlloc`, Rust's
  default allocator, and the dynamic or static MSVC runtime. Function names and lines come from
  your PDBs.
- **Leak candidates.** Memory still live at exit, grouped by the call path that allocated it.
  [Suppression rules](docs/report-guide.md) hide memory that is meant to live until exit.
- **Peak and timeline.** When memory peaked, what held it, and markers you add while it runs.
- **Diff.** Compare two runs, or two markers inside one run, to see which call paths grew.
- **One offline HTML report.** Summary, call tree, flame graph, timeline and diff in a single file
  you can attach to a bug. It makes no network requests.
- **Versioned JSON** (`analyze -o summary.json`) for scripts and dashboards
  ([schema](docs/json-schema.md)).
- **Custom allocators.** An optional, MIT-licensed header lets a pool or arena report its own
  allocations ([guide](docs/custom-allocators.md)).

| Flame graph | Diff of two moments |
|---|---|
| ![Flame graph of allocated bytes by call path](docs/images/report-flame.png) | ![Diff view: call paths that grew, shrank, appeared or went away](docs/images/report-diff.png) |

The screenshots are the report of an [Assimp](https://github.com/assimp/assimp) model import.

## Install

1. Download `heapscope-<version>.zip` from the
   [releases page](https://github.com/RRI-Atharv37/heapscope/releases). To check it, compare its
   SHA-256 with the one in the release notes: `Get-FileHash heapscope-<version>.zip`
2. Unpack it anywhere and add the folder to `PATH`. `heapscope.exe` and `heapscope_capture.dll` must
   stay together. There is no installer, and you uninstall by deleting the folder.
3. Follow the [quick start](docs/quick-start.md).

Build your program with debug info (a `.pdb` next to the `.exe`) to see function names and lines
instead of `module+0x1234`.

<details>
<summary><b>Blocked by Windows or antivirus?</b></summary>

<br>

The beta binaries are **not code-signed yet** ([code signing policy](CODE_SIGNING_POLICY.md)).
HeapScope works by loading a DLL into the program it profiles and hooking heap functions in
`ntdll`, which security software watches for. So you may see:

- **SmartScreen, "Windows protected your PC":** choose *More info*, then *Run anyway*.
- **Smart App Control, "An Application Control policy has blocked this file"** (Windows 11): it
  has no per-file override.
- **Defender or another scanner quarantining `heapscope_capture.dll`:** restore it and add an
  exclusion for the folder.

Details and what to do in each case are in
[troubleshooting](docs/troubleshooting.md#blocked-by-windows-or-antivirus).

</details>

## Good to know (beta)

- **Overhead:** programs that allocate heavily ran 5 to 8 times slower with a full capture, and
  about 1.8 times slower with `--sample 10`. Most programs are much less affected
  ([capture options](docs/capture-options.md)).
- **Not recorded yet:** `VirtualAlloc`, kernel handles, child processes. 32-bit and ARM64 programs
  are not supported.
- **Not for games with anti-cheat:** injecting a DLL looks like tampering
  ([FAQ](docs/faq.md#can-i-use-it-on-games-or-programs-with-anti-cheat)).
- **Privacy:** nothing leaves your machine. Traces and reports do contain the profiled program's
  command line and path, so check them before sharing.

Found a bug or a confusing result? [Open an issue](https://github.com/RRI-Atharv37/heapscope/issues/new/choose)
or post in [Discussions](https://github.com/RRI-Atharv37/heapscope/discussions).

## Coming later: fail CI on memory regressions

`heapscope-ci` is a separate, paid tool that will fail a build when peak memory or leaks grow
against a baseline stored in your repository. It is **not available yet**.
[docs/ci-gate.md](docs/ci-gate.md) shows how it will work. If you would use it, say so in
[Discussions](https://github.com/RRI-Atharv37/heapscope/discussions). Everything in this
repository is free and stays free.

## Documentation

| | |
|---|---|
| [Quick start](docs/quick-start.md) | Install, first trace, first report |
| [Capture options](docs/capture-options.md) | `run`, `attach`, `--sample`, `--min-lifetime`, markers |
| [Report guide](docs/report-guide.md) | Reading the report, leak candidates, suppressions |
| [Custom allocators](docs/custom-allocators.md) | The optional `heapscope.h` header |
| [JSON summary](docs/json-schema.md) | The versioned output for scripts |
| [Troubleshooting](docs/troubleshooting.md) · [FAQ](docs/faq.md) | When something goes wrong |
| [Trace format](docs/trace-format.md) · [CI gate](docs/ci-gate.md) | Reference |

## Build from source

You need Windows 10/11 x64, Rust (MSVC toolchain; `rust-toolchain.toml` pins the version), Visual
Studio Build Tools with the Windows SDK, and CMake for the sample programs.

```powershell
cargo build --workspace --release
cmake -S samples -B build/samples
cmake --build build/samples --config RelWithDebInfo
cargo test --workspace
```

The tool is then `target\x86_64-pc-windows-msvc\release\heapscope.exe`, with
`heapscope_capture.dll` next to it. The samples are small C++ programs with known allocation
behaviour that the tests check against:

```powershell
heapscope run -o leak.hstrace -- build\samples\RelWithDebInfo\leak.exe
```

<details>
<summary><b>Repository layout</b></summary>

<br>

| Path | What |
|---|---|
| `crates/heapscope-cli` | the `heapscope` command-line tool |
| `crates/heapscope-capture` | `heapscope_capture.dll`, injected into the profiled process |
| `crates/heapscope-trace` | the `.hstrace` format: writer and streaming reader |
| `crates/heapscope-control` | the control block the CLI and the injected DLL share |
| `crates/heapscope-symbols` | PDB and symbol-server resolution after capture |
| `crates/heapscope-analysis` | call tree, peak, leaks, diff, filters, JSON summary |
| `crates/heapscope-report` | writes the self-contained HTML report |
| `report` | the report's front end (TypeScript) |
| `include/heapscope` | optional MIT-licensed C/C++ header for custom allocators |
| `samples` | small C++ programs with known allocation behaviour |
| `ci-templates`, `examples/ci-demo` | templates and a demo project for the CI gate |

</details>

## Contributing and security

Contributions and bug reports are welcome. See [Contributing](CONTRIBUTING.md),
the [code of conduct](CODE_OF_CONDUCT.md), the [security policy](SECURITY.md) and the
[code signing policy](CODE_SIGNING_POLICY.md).

## Licence

GPL-3.0-only, see [LICENSE](LICENSE). Profiling a program does not put it under the GPL
([FAQ](docs/faq.md#does-profiling-make-my-program-gpl)). Two parts are MIT so you can copy them into
your own code: the header in `include/heapscope` ([LICENSE-MIT](include/heapscope/LICENSE-MIT)) and
the CI templates in `ci-templates` ([LICENSE](ci-templates/LICENSE)). Third-party code that ships
in the binaries is listed in [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt).
