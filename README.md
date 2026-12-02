# HeapScope

A heap profiler for native Windows programs. Run your unmodified 64-bit C or C++ program under it and
see where the memory went, what was never freed, and what changed between two runs.

**[Download the latest release](https://github.com/RRI-Atharv37/heapscope/releases)** ·
[quick start](docs/quick-start.md) · [changelog](CHANGELOG.md)

![Timeline: live memory over time with markers and the peak](docs/images/report-timeline.png)

| Flame graph | Diff of two moments |
|---|---|
| ![Flame graph of allocated bytes by call path](docs/images/report-flame.png) | ![Diff view: call paths that grew, shrank, appeared or went away](docs/images/report-diff.png) |

The screenshots are the report of an [Assimp](https://github.com/assimp/assimp) model import.

**Status:** `0.1.0-beta`. `heapscope run` and `heapscope attach` record allocations into a trace
file ([format](docs/trace-format.md), [options](docs/capture-options.md)); `analyze`, `diff` and
`report` read it (a self-contained HTML page with summary, call tree, flame graph, timeline and
diff view). Everything in this repository is free and stays free.

**Coming later:** `heapscope-ci`, a separate paid tool that fails a CI build when memory use
regresses against a baseline. It is not available yet; [docs/ci-gate.md](docs/ci-gate.md) shows how
it will work. If you would use it, say so in
[Discussions](https://github.com/RRI-Atharv37/heapscope/discussions).

## Install

1. Download `heapscope-<version>.zip` from the
   [releases page](https://github.com/RRI-Atharv37/heapscope/releases) and, if you want to check
   it, compare its SHA-256 with the one in the release notes:
   `Get-FileHash heapscope-<version>.zip -Algorithm SHA256`
2. Unpack it anywhere and put the folder on `PATH`. `heapscope.exe` and `heapscope_capture.dll`
   must stay together. There is no installer; to uninstall, delete the folder.
3. Follow the [quick start](docs/quick-start.md): first report in a few minutes.

Questions and feedback: [GitHub Discussions](https://github.com/RRI-Atharv37/heapscope/discussions).

### Blocked by Windows or antivirus?

The beta binaries are **not code-signed yet** ([code signing policy](CODE_SIGNING_POLICY.md)), and
HeapScope works by loading a DLL into the program it profiles and hooking heap functions in
`ntdll`, which security software watches for. So you may see:

- **SmartScreen, "Windows protected your PC":** choose *More info*, then *Run anyway*.
- **Smart App Control, "An Application Control policy has blocked this file"** (Windows 11): it
  has no per-file override.
- **Defender or another scanner quarantining `heapscope_capture.dll`:** restore it and add an
  exclusion for the folder.

Details and what to do in each case are in
[troubleshooting](docs/troubleshooting.md#blocked-by-windows-or-antivirus).

## Docs

[Quick start](docs/quick-start.md) · [capture options](docs/capture-options.md) ·
[report guide](docs/report-guide.md) · [custom allocators](docs/custom-allocators.md) ·
[JSON summary](docs/json-schema.md) · [CI gate](docs/ci-gate.md) · [trace format](docs/trace-format.md) ·
[troubleshooting](docs/troubleshooting.md) · [FAQ](docs/faq.md) · [index](docs/README.md)

## Build from source

Requirements: Windows 10/11 x64, Rust (MSVC toolchain, pinned to an exact version by `rust-toolchain.toml`),
Visual Studio Build Tools with the Windows SDK (for the version resource), and CMake for the samples.

```
cargo build --workspace
cargo test --workspace
cargo clippy --workspace --all-targets -- -D warnings
```

The sample programs used for testing are built separately:

```
cmake -S samples -B build/samples
cmake --build build/samples --config RelWithDebInfo
```

## Try it

```
heapscope run -o leak.hstrace -- build\samples\RelWithDebInfo\leak.exe
heapscope attach --pid 1234 -o growth.hstrace --duration 30s
```

`heapscope_capture.dll` must be next to `heapscope.exe`. Windows 11 Smart App Control may block unsigned
local builds; see [troubleshooting](docs/troubleshooting.md#blocked-by-windows-or-antivirus).

## Layout

| Path | What |
|---|---|
| `crates/heapscope-cli` | the `heapscope` command-line tool |
| `crates/heapscope-capture` | `heapscope_capture.dll`, injected into the profiled process |
| `crates/heapscope-trace` | the `.hstrace` format: writer and streaming reader |
| `crates/heapscope-control` | the control block the CLI and the injected DLL share |
| `include/heapscope` | optional MIT-licensed C/C++ header for custom allocators, see [custom allocators](docs/custom-allocators.md) |
| `ci-templates` | GitHub Actions and Azure Pipelines templates for the CI gate |
| `examples/ci-demo` | a small project with a clean and a regressed build, for trying the gate |
| `samples` | small C++ programs with known allocation behaviour |

## Contributing and security

[Contributing](CONTRIBUTING.md) · [code of conduct](CODE_OF_CONDUCT.md) · [security policy](SECURITY.md) ·
[code signing policy](CODE_SIGNING_POLICY.md)

## Licence

GPL-3.0-only, see [LICENSE](LICENSE). Two parts are MIT so you can copy them into your own code:
the header in `include/heapscope` ([LICENSE-MIT](include/heapscope/LICENSE-MIT)) and the CI
templates in `ci-templates` ([LICENSE](ci-templates/LICENSE)). Third-party code that ships in the
binaries is listed in [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt).
