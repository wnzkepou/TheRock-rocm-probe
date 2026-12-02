# Windows ROCm build for the RX 6800

This repository is a personal, experimental TheRock fork documenting a
Windows ROCm build for the AMD Radeon RX 6800. The fork contains changes to
TheRock and its `rocm-systems` and `rocm-libraries` submodules; it is not an
official AMD release or a general Windows installation guide. For general
TheRock setup, see the upstream
[Windows support guide](https://github.com/ROCm/TheRock/blob/main/docs/development/windows_support.md).

## Get this fork

Clone the feature branch with its pinned submodules:

```powershell
git clone --recurse-submodules --branch rx6800-windows-rocm `
  https://github.com/wnzkepou/TheRock-rocm-probe.git
cd TheRock-rocm-probe
```

The parent repository pins the matching commits from the personal
[`rocm-systems`](https://github.com/wnzkepou/rocm-systems/tree/rx6800-windows-rocm)
and
[`rocm-libraries`](https://github.com/wnzkepou/rocm-libraries/tree/rx6800-windows-rocm)
forks. Keep those pins when building this branch; updating submodules
independently may drop the compatibility fixes.

## Status

- TheRock feature branch: `rx6800-windows-rocm`.
- The `rocm-systems` and `rocm-libraries` submodules are pinned to the
  corresponding commits on their matching feature branches.
- Host: Windows 10, Visual Studio 2022, AMD Radeon RX 6800.
- GPU target list: `gfx1030;gfx1031` (the RX 6800 reports `gfx1030`).
- The Windows-applicable components selected in this build were built and
  installed with `ninja install-rocm`.
- Install tree: `C:\Workspaces\TheRock-rocm-probe\install`.
- The installed `bin\rocminfo.exe` successfully enumerates the RX 6800 as
  `gfx1030`. The install includes ROCr/HIP and the enabled math, ML, compiler,
  and supporting components.
- The selected `install-rocm` target completed on Windows 11 Pro on
  30 November–1 December 2026 (Ryzen 9 5950X, 64 GB RAM). The top-level Ninja used two
  jobs and nested CMake builds used 12 jobs, keeping the aggregate compile
  limit at 24 workers. ccache 4.9.1 reported 30,022 cacheable calls, 1,245 hits,
  and 1.9 GB stored in its 20 GB cache.
- Ollama was separately verified using the locally built ROCr/HIP runtime:
  it identified the RX 6800, offloaded all 29 model layers, and reported the
  model in VRAM. That validation required staging runtime DLLs in Ollama's
  ROCm backend and using its versioned backend name, `rocm_v7_1`.
- For the initial manual Ollama validation, the persistent user environment
  included `GPU_ENABLE_PAL=0`, `OLLAMA_LLM_LIBRARY=rocm_v7_1`,
  `OLLAMA_VULKAN=0`, and `HIP_VISIBLE_DEVICES=0`; `GGML_VK_VISIBLE_DEVICES`
  was removed. After restarting the desktop app, it detected the RX 6800 as
  its ROCm `gfx1030` device, not the NVIDIA T600. A `qwen2.5-coder:7b`
  prompt succeeded, `ollama ps` reported `100% GPU`, and the runner logged
  all 29 model layers offloaded. The provided installer now clears
  device-index filters and leaves runtime GPU discovery automatic.
- The fresh Ollama 0.40.19 check staged and hash-verified all six runtime DLLs.
  A `qwen2.5-coder:7b` prompt returned the exact text `RX6800-ROCm-ready`, and
  `ollama ps` reported `100% GPU`.
- A project-local `.venv` was set up with Python 3.14.10 and the repository's
  `requirements.txt`. Dependency consistency (`pip check`), key imports,
  pytest, and Meson were verified successfully. Create an equivalent
  environment from the repository root with:

  ```powershell
  py -3 -m venv .venv
  .\.venv\Scripts\Activate.ps1
  python -m pip install -r requirements.txt
  ```
- Component probes added `rocDecode`/AMD Mesa, FFTW3, and host BLAS to the
  active build configuration. Their artifact targets built successfully, and
  the updated configuration was installed to the prefix above with
  `ninja install-rocm`. After installation, `rocminfo.exe` continued to report
  the RX 6800 as `gfx1030`.

This is not every TheRock feature. RPP and emulation are unsupported on native
Windows. WSL ROCDXG is enabled only in the Linux/WSL stage, not in the native
Windows build. The WSL library was built and installed separately inside Ubuntu
26.04.1. Several optional components were also rejected or remain disabled for
upstream compatibility. See the probe results below. Inspect
`build-rocm1030\CMakeCache.txt` for the native Windows selection.

## WSL ROCDXG build for RX 6800

`THEROCK_ENABLE_WSL_ROCDXG=ON` is a Linux/WSL-stage setting: the wrapper rejects
native Windows hosts, so do not enable it in the Windows RX 6800 cache profile.
The canonical stage arguments can be inspected from the repository root with:

```powershell
python build_tools\configure_stage.py --stage=wsl-rocdxg `
  --dist-amdgpu-families=gfx1030 --platform=linux
```

The generated arguments include `-DTHEROCK_ENABLE_WSL_ROCDXG=ON`. The full
multi-arch stage also fetches Linux `base` and `core-hip` inbound artifacts;
that artifact-fetch/publish workflow is distinct from this local bridge build
and was not run on this machine. The local build below compiles and installs
the bridge but does not produce or publish the complete multi-arch stage
artifact.
For a local build of the bridge itself, Ubuntu WSL needs CMake, Ninja, a C/C++
toolchain, `patchelf`, and Meson. Install the Linux packaging tools if needed:

```bash
sudo apt-get update
sudo apt-get install -y cmake ninja-build patchelf meson
```

From PowerShell at the repository root, configure the wrapper against the
mounted Windows SDK shared headers, then build and install into a WSL-local
prefix:

```powershell
wsl.exe -d Ubuntu -- cmake `
  -S /mnt/c/Workspaces/TheRock-rocm-probe/core/wsl-rocdxg `
  -B /home/alesh/therock-wsl-rocdxg/wrapper-build -G Ninja `
  -DCMAKE_BUILD_TYPE=RelWithDebInfo `
  -DCMAKE_INSTALL_LIBDIR=lib `
  -DCMAKE_INSTALL_PREFIX=/home/alesh/rocm-wsl-rocdxg-install `
  -DTHEROCK_ROCM_SYSTEMS_SOURCE_DIR=/mnt/c/Workspaces/TheRock-rocm-probe/rocm-systems `
  '-DTHEROCK_WSL_WIN_SDK=/mnt/c/Program Files (x86)/Windows Kits/10/Include/10.0.28000.0/shared'

wsl.exe -d Ubuntu -- bash -lc `
  'export CMAKE_BUILD_PARALLEL_LEVEL=12; cmake --build /home/alesh/therock-wsl-rocdxg/wrapper-build --target build --parallel 12'
wsl.exe -d Ubuntu -- cmake --install /home/alesh/therock-wsl-rocdxg/wrapper-build
```

The verified install contains `lib/librocdxg.so.1.1.0`, its versioned symlinks,
and CMake/pkg-config metadata under `/home/alesh/rocm-wsl-rocdxg-install`.
`file` identified it as an x86-64 ELF shared object and `ldd` resolved its
runtime dependencies. This separate Linux prefix is not merged into the native
Windows install; the Windows Ollama ROCm DLL setup remains independent.

## Additional host verification: RX 6700 XT

A second native installation was completed on Windows 11 Pro with an AMD
Radeon RX 6700 XT on 12 November 2026. This is separate from the historical
RX 6800 results above.

- The portable initial-cache profile is
  [`WindowsRX6700XTBuildOptions.cmake`](../rx6700xt-windows-rocm/WindowsRX6700XTBuildOptions.cmake).
  It preserves the tested `gfx1030;gfx1031` target list and Windows feature
  selection. Use a fresh build directory to keep this profile separate from
  the RX 6800 build:

  ```powershell
  cmake -S . -B build-rocm1030-rx6700xt -G Ninja `
    -C docs/development/rx6700xt-windows-rocm/WindowsRX6700XTBuildOptions.cmake `
    -DCMAKE_INSTALL_PREFIX=C:/path/to/install
  ```

- The existing `build-rocm1030` configuration targeted `gfx1030;gfx1031`;
  `ninja install-rocm` completed, and the installed `rocminfo.exe` reported
  `AMD Radeon RX 6700 XT` as `gfx1031`.
- Python 3.14.10 and the project requirements were installed in `.venv`;
  `pip check` passed.
- ccache 4.14.2 was configured for the build. Its final stats showed 17,992
  hits from 63,426 cacheable calls and a 2.1 GB cache. Root Ninja used `-j 2`
  with nested parallelism set to 4, for up to eight aggregate compile workers.
- Ollama 0.40.16 was already installed. After
  `build_tools\install_ollama_rocm.ps1` staged the six runtime DLLs, their
  SHA-256 hashes matched the TheRock install and the local Ollama API
  responded. Without an override, Ollama logged that it dropped `gfx1031`
  because its rocBLAS target map did not support it. With the user-level
  `HSA_OVERRIDE_GFX_VERSION=10.3.0` override, Ollama enumerated the RX 6700 XT
  as `gfx1030`. This override affects other HSA applications as well.
  Detection and API response were verified; no model was downloaded and no
  inference was run.
- Generated artifact and flattening commands used the existing `C:\b` build
  junction to keep deeply nested libhipcxx paths below Windows' path limit.
  The Windows SDK `x64` tools directory was also added to `PATH` so nested
  link steps could locate `mt.exe`. These were local generated-build
  workarounds, not source changes.

## Component probe results

Each optional feature below was enabled individually, with previously
successful optional features retained. Configure-time rejections were turned
back off before the next probe. The successful media and optional artifacts
were built for the existing `gfx1030;gfx1031` configuration.

| Area | Flags / component | Result |
| --- | --- | --- |
| CV | `THEROCK_ENABLE_CV_LIBS=ON`, `THEROCK_ENABLE_RPP=ON` | Configure rejected: `RPP is not supported on Windows`. Both remain off. |
| Media | `THEROCK_ENABLE_MEDIA_LIBS=ON`, `THEROCK_ENABLE_ROCDECODE=ON`, `THEROCK_ENABLE_SYSDEPS_AMD_MESA=ON` | `artifact-rocdecode` and the AMD Mesa sysdep built successfully and were installed. Mesa source was initialized at the parent-pinned submodule commit after the first build attempt found it absent. These options remain on. |
| Emulation | `THEROCK_ENABLE_ROCJITSU=ON`; Mirage enabled separately | Each configure was rejected with “not supported on Windows.” Both remain off. |
| WSL / ROCDXG | `THEROCK_ENABLE_WSL_ROCDXG=ON` for the Linux/WSL stage | Ubuntu 26.04.1 built and installed `librocdxg.so.1.1.0` against the Windows SDK 10.0.28000.0 shared headers. The native Windows profile keeps `WSL_ROCDXG=OFF`; see the local WSL build steps above. |
| Optional success | `THEROCK_ENABLE_FFTW3=ON` | `artifact-fftw3` built and installed successfully; remains on. |
| Optional success | `THEROCK_ENABLE_HOST_BLAS=ON` | `artifact-host-blas` (OpenBLAS) built and installed successfully; remains on. |
| Optional rejection | `CORE_HRR`, `CORE_AMDSMI`, `ELFIO`, `HOST_SUITE_SPARSE` | Each was enabled individually and rejected during feature validation as unsupported on Windows. They remain off. |
| Optional rejection | `AQLPROFILE`, `PROFILER_HUB`, `ROCPROFILER_COMPUTE`, `ROCPROFSYS`, `ROCPROFV3`, `ROCR_DEBUG_AGENT`, `ROCGDB` | Each was enabled individually and rejected during feature validation as unsupported on Windows. They remain off. |
| Optional rejection | `HIPFILE`, `RCCL`, `RDC`, `ROCSHMEM`, `ROCJPEG`, `ROCJITSU_HOTSWAP` | Each was enabled individually and rejected during feature validation as unsupported on Windows. They remain off. |

Names in the optional rejection rows are suffixes of the corresponding
`THEROCK_ENABLE_<name>` CMake cache flags.
For the optional rejection rows, the CMake feature validator reported the
specific feature as “not supported on Windows”; no build target was attempted.
The test-only switches (`CORE_KFDTESTS`, `CORE_RUNTIME_TESTS`,
`ROCR_DEBUG_AGENT_TESTS`, and `ROCPROFILER_SYSTEMS_EXAMPLES`) were not probed:
they add tests/examples rather than standalone runtime components. Linux system
dependency switches and the `HOST_MATH` umbrella option were also left alone;
they are dependencies or aggregate selections, not independent components.
The supported math, compiler, and ML components from the original build were
not re-probed as part of this optional-component pass.

## Important local source changes

The feature branch contains Windows/shared-HSA compatibility changes. These
are experimental fork changes and are not implied to be upstream TheRock
behavior:

- `core/CMakeLists.txt` selects shared ROCr and disables PAL when
  `THEROCK_FLAG_HSA_WINDOWS_SHARED_RUNTIME` is enabled.
- `rocm-systems/projects/clr/rocclr/cmake/ROCclrHSA.cmake` makes the Windows
  HIP runtime load the shared ROCr runtime.
- `rocm-systems/projects/clr/rocclr/cmake/FindAMD_HSA_LOADER.cmake` guards
  against duplicate registration of the `oclelf` subdirectory.
- `rocm-systems/projects/clr/rocclr/device/rocm/rocdevice.cpp` routes the
  shader-engine query through ROCclr's dynamic HSA wrapper.
- `rocm-systems/projects/rocr-runtime/runtime/hsa-runtime/hsacore.dll.def`
  exports `hsa_amd_agent_set_attribute`, which ROCclr needs.
- `rocm-libraries/projects/hipblaslt/device-library/matrix-transform/matrix_transform.h`
  has a Windows/HIP vector-access compatibility fix.

The source changes are committed in this fork and its two modified submodules.
The generated `build-rocm1030` tree contains local build files and workarounds;
only its portable initial-cache options file is committed.

## Approximate build process

1. Follow TheRock's upstream Windows support guide and install the required
   Visual Studio 2022 C++ tools, Windows SDK, CMake, Ninja, Git, and Python.
2. Clone this fork using the instructions above. Initialize its Python
   environment, install `requirements.txt`, and fetch the remaining pinned
   sources using `build_tools\fetch_sources.py`. The `rocm-systems` and
   `rocm-libraries` submodules are already pinned by the parent checkout; the
   math-library build also uses the pinned `libhipcxx` source.
3. Configure a Ninja build with the committed
   `build-rocm1030\WindowsRX6800BuildOptions.cmake` initial-cache file. It
   records the `gfx1030;gfx1031` targets, the experimental shared-HSA option,
   and the tested Windows feature selection. Set the install prefix for the
   local machine:

   ```powershell
   cmake -S . -B build-rocm1030 -G Ninja `
     -C build-rocm1030/WindowsRX6800BuildOptions.cmake `
     -DCMAKE_INSTALL_PREFIX=C:/path/to/install
   ```

   `THEROCK_ENABLE_ALL=ON` alone does not override existing feature choices
   in an already-configured build tree. The generated `CMakeCache.txt`,
   manifests, binaries, and local workaround edits are intentionally not
   committed.
4. Build and install from a Visual Studio developer environment. For this
   checkout, the equivalent command is:

   ```cmd
   set "PATH=C:\Program Files\Git\usr\bin;%PATH%"
   call "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" -arch=amd64 -host_arch=amd64
   set "CMAKE_BUILD_PARALLEL_LEVEL=12"
   set "LIBHIPCXX_COPY_TO_BUILD=OFF"
   cd /d C:\Workspaces\TheRock-rocm-probe\build-rocm1030
   ninja install-rocm -j 2
   ```

   The RX 6800 initial-cache profile enables ccache for C and C++; install
   ccache and make it available on `PATH` before configuring. Two top-level
   jobs with up to 12 nested jobs keep the aggregate compile limit at 24.
   The tested cache recorded 30,022 cacheable calls and 1,245 hits; the low hit
   rate reflects this largely first-time build.
   Put Git's Unix tools on `PATH` before `VsDevCmd.bat`; the developer command
   script resets portions of `PATH`. Git's `patch.exe` was needed by a
   dependency patch during this build.
5. If CMake regenerates a nested project's `CMake`/Ninja rules and a Windows
   resource compile (`rc.exe`) fails on preprocessor line markers, inspect
   that project's generated `CMakeFiles\rules.ninja`. For the affected
   `cmake_llvm_rc` rule, adding `-P` to the Clang preprocessing phase
   (`-x c -E -P -- $in ++`) resolved the failure here. This is a generated
   build-file workaround: it may need to be reapplied after reconfiguration.
6. Confirm the installed runtime can see the GPU:

   ```powershell
   $env:PATH = 'C:\Workspaces\TheRock-rocm-probe\install\bin;' + $env:PATH
   $env:ROCM_PATH = 'C:\Workspaces\TheRock-rocm-probe\install'
   & 'C:\Workspaces\TheRock-rocm-probe\install\bin\rocminfo.exe'
   ```

   Look for the AMD Radeon RX 6800 and `gfx1030` in the HSA agents.

## Build-specific caveats

- To build Ollama itself against this TheRock installation, run
  `build_tools\build_ollama_rocm.ps1`. The script clones
  `https://github.com/ollama/ollama.git` with its submodules into a separate
  `ollama-rocm-build\source` checkout beside the TheRock repository, then
  builds Ollama and the `rocm_v7_1` backend with the TheRock HIP compiler and
  `CMAKE_PREFIX_PATH` set to `install`. `AMDGPU_TARGETS=gfx1030` controls
  compiled kernel support only; it does not select a runtime GPU or bus ID.
  The resulting `ollama.exe` is in the source checkout, and the backend
  payload plus required TheRock runtime DLLs are in
  `ollama-rocm-build\build-rocm\lib\ollama\rocm_v7_1`. This is a local build
  output; the script does not replace the installed Ollama application.
  Existing source checkouts must use the official Ollama origin and have a
  clean worktree. Pass `-UpdateSource` to fast-forward a clean local branch.
  Ollama source fetching and the first native build require network access.
- To install Ollama and stage the runtime built by TheRock, run
  `build_tools\install_ollama_rocm.ps1` from a PowerShell prompt at the
  repository root. It installs Ollama with `winget` only if Ollama is absent,
  verifies the versioned `rocm_v7_1` backend, backs up any differing runtime
  DLLs, then stages `amdhip64_7.dll`, `amd_comgr.dll`, `hsa-runtime64.dll`,
  `rocm_kpack.dll`, `hiprtc0718.dll`, and `hiprtc-builtins0718.dll` from
  `install\bin`. It persists
  `GPU_ENABLE_PAL=0`, `OLLAMA_LLM_LIBRARY=rocm_v7_1`, and `OLLAMA_VULKAN=0`
  for the current user. It clears existing HIP/ROCr/Vulkan device-index
  filters; it does not set a GPU index or PCI/bus address, so ROCm performs
  automatic device discovery. Exit Ollama before running the script, then
  reopen it afterward so the new environment takes effect. Use `-WhatIf` to
  preview the actions without changing files or environment variables.
- HIPBLASLt in the pinned source does not support `gfx1030`; TheRock falls back
  to `gfx1100`. Do not force its target list to `gfx1030`/`gfx1031`. Three
  HIPBLASLt test/benchmark executables containing only `gfx1100` code had to
  be omitted from this local `gfx1030` test-artifact package so the artifact
  splitter could finish: `hipblaslt-bench-groupedgemm-fixed-mk.exe`,
  `hipblaslt-bench.exe`, and
  `sample_hipblaslt_groupedgemm_fixed_mk_ext.exe`. Only their generated
  unsplit test-artifact copies were excluded; the built source-stage binaries
  and HIPBLASLt runtime library were left unchanged.
- `THEROCK_ENABLE_HIPKERNELPROVIDER=OFF` and
  `HIPKERNELPROVIDER_ENABLE_FLYDSL=OFF` are retained for this build profile.
  The upstream FlyDSL descriptor set references an unknown RMSNorm descriptor
  ID and prevents the provider package from validating on this Windows build.
- ROCR now declares `THEROCK_BUNDLED_LIBLZMA` as a runtime dependency, fixing
  a strict dependency-provider failure in the upstream refresh.
- libhipcxx and hipthreads use `COPY_TO_BUILD=OFF` in the TheRock math recipe
  to avoid Windows symlink-copy failures.
- Windows' long-path limit affected generated HIPBLASLt/TensileLite paths.
  Short junctions (`C:\tr` and `C:\h`) and edits to generated Ninja paths
  were used locally. Keep those junctions while generated build manifests
  depend on them; do not edit the canonical source/glob manifests to shorten
  paths.
- Re-running the full install after changing the feature selection required
  setting `LIBHIPCXX_COPY_TO_BUILD=OFF` in the generated top-level Ninja
  command. This uses libhipcxx's documented no-copy mode and avoids a Windows
  symlink-copy error during reconfiguration; the source checkout was not
  changed.
- External-project builds should use TheRock's sanitized environment. If
  running a nested build manually, unset any machine-wide `ROCM_PATH`,
  `ROCM_DIR`, `HIP_PATH`, and `HIP_DIR` so installed ROCm headers do not leak
  into this build.
- Ollama validation is separate from installing TheRock. Do not copy
  replacement DLLs into another ROCm installation without first backing up
  the originals and testing with an isolated setup. The successful Ollama
  result above was measured on this machine with the `rocm_v7_1` backend; it
  is not inferred from `rocminfo` alone and does not guarantee compatibility
  on other Windows systems or Ollama versions.
