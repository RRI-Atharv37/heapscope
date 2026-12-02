# Troubleshooting

## Blocked by Windows or antivirus

The beta binaries are not code-signed yet (see the
[code signing policy](../CODE_SIGNING_POLICY.md)), so Windows has no publisher to trust. HeapScope
also loads `heapscope_capture.dll` into the program it profiles and hooks heap functions in `ntdll`
(with MinHook), which is the same technique some malware uses, so scanners look at it closely.
None of the blocks below is a HeapScope bug, and none means the file is damaged.

**Check the download first.** Each release lists the SHA-256 of the zip in its notes and ships it
as `<zip>.sha256`. Compare it with what you downloaded:

```
Get-FileHash heapscope-<version>.zip -Algorithm SHA256
```

If the hash differs, do not run the file; download it again from the
[releases page](https://github.com/RRI-Atharv37/heapscope/releases).

**SmartScreen: "Windows protected your PC".** Shown the first time you start a downloaded,
unsigned program. Choose *More info*, then *Run anyway*. To avoid it for the whole folder, unblock
the zip before unpacking it (right-click > Properties > *Unblock*, or `Unblock-File` in PowerShell).

**Smart App Control: "An Application Control policy has blocked this file"** (or the file just does
not run). On Windows 11 PCs where Smart App Control is on, it blocks unsigned executables and DLLs
and offers no "run anyway". It decides per file and can seem random: a build that ran a minute ago
may be refused after a rebuild, and the first load of `heapscope_capture.dll` can take a second or
two while Windows checks it. When the DLL is the file that is blocked, `heapscope run` fails with
`LoadLibrary failed in the target`. Options:

- Use a machine, VM or CI runner that does not have it enabled (hosted CI runners do not).
- Rebuild from source and try again; a new build gets a new verdict.
- Turn Smart App Control off (Windows Security > App & browser control). It cannot be turned back
  on without resetting Windows, so decide deliberately.

Signed releases will remove this; until then, expect it on new Windows 11 PCs.

**Defender or another scanner quarantines `heapscope.exe` or `heapscope_capture.dll`.** The usual
signs are a file that disappears after unpacking, `heapscope_capture.dll` not found, or
`LoadLibrary failed in the target`. Restore the file from the scanner's quarantine and add an
exclusion for the folder that holds HeapScope. On a company PC, endpoint protection may block DLL
injection outright; that needs your administrator. If Defender flags a release, please open an
issue so it can be reported to Microsoft as a false positive.

## The program or DLL will not start

If Windows or a scanner refused the file, see
[Blocked by Windows or antivirus](#blocked-by-windows-or-antivirus) above.

**`heapscope_capture.dll` not found.** It must sit next to `heapscope.exe`, or be named by its full
path in the `HEAPSCOPE_DLL` environment variable (a relative path is refused).

**"the capture DLL belongs to a different HeapScope build".** `heapscope.exe` and
`heapscope_capture.dll` come from different versions and cannot talk to each other. Use the pair
from one download, and check that `HEAPSCOPE_DLL` is not pointing at an old copy.

## Function names are missing

Frames shown as `module+0x1a2b` mean no symbols were found for that module. HeapScope resolves them
after capture from `.pdb` files:

- Build your program with debug info (`/Zi` and `/DEBUG`; Release builds can have it too) and keep
  the `.pdb` next to the exe.
- For Windows and third-party DLLs, set `_NT_SYMBOL_PATH`, for example
  `srv*C:\symbols*https://msdl.microsoft.com/download/symbols`. The first analysis downloads them.
- Analyse on the machine that has the binaries and PDBs. The trace records module paths and build
  ids, not symbols.

Unresolved frames are not an error; the report still works and diffs of the same build still match.

## Admin rights

`heapscope run` needs none for a program you start yourself. `attach` can only open processes
you may open: a target that is elevated, protected, or owned by another user is refused with the
Windows error. Run `heapscope` from an elevated prompt for an elevated target. Protected
processes (anti-malware services, some system services) cannot be attached at all.

## `attach` limits

| You see | Why |
|---|---|
| refused: 32-bit process | HeapScope captures 64-bit processes only |
| refused: access denied | target is elevated, protected, or another user's; try an elevated prompt |
| `cannot start a thread in the target` | anti-cheat or endpoint protection blocks remote threads. Do not attach to programs protected by anti-cheat; it may get your account banned |
| refused: already captured | a process can be captured once per lifetime; restart it |

See [capture options](capture-options.md#attach) for the full list.

## "Why does attach not show leaks at exit?"

Because it did not see the program start. Only allocations made after the attach are tracked, so
memory allocated earlier looks like it never existed. An attached trace answers "what grew since I
attached, and between my markers", not "what is still live at exit". The report is titled
accordingly. To find leaks, use `heapscope run`, so the capture sees every allocation.

## The profiled program crashes or exits early

- The program keeps its own exit code; `heapscope run` exits with it. Check the console output of
  the program first.
- If the program is killed or crashes, the trace is still readable up to the last quarter second but
  has no footer, and the report says the capture did not shut down cleanly. "Live at exit" then
  means "live where the trace stops".
- A crash inside `heapscope_capture.dll` itself is a bug: please report it with the program, the
  command line and the Windows version.
- Programs that start child processes: only the first process is captured.

## Numbers differ from what I expected

- **Debug CRT adds 52 bytes per block.** Under the Debug CRT every block carries a header and guard
  bytes, so Debug and Release builds of the same code report different sizes. Compare like with like.
- **A clean program still shows leak candidates.** The loader and the C runtime keep a few
  allocations (tens of KB) alive until exit. The built-in suppressions hide the known ones; hide
  more with `--suppressions`. See the [report guide](report-guide.md#suppressions).
- **Sizes are what the program asked for**, not what the heap reserved, so they will not match
  Task Manager or the process working set.
- **Events lost** in the summary means the program allocated faster than the trace could be written.
  Re-run with `--sample` or `--min-lifetime`.
- **Numbers are labelled estimated** when the trace was sampled; see [FAQ](faq.md#sample-or-min-lifetime).

## Very large traces or a slow program

HeapScope records a call stack for every allocation, so allocation-heavy programs slow down. Pick
the option that fits ([FAQ](faq.md#sample-or-min-lifetime)): `--min-lifetime` for churn,
`--sample N` when overhead matters most, a lower `--stack-depth` when stacks are deep.
