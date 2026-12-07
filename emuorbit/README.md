# EmuOrbit MAME cores for Android

This tree contains the corresponding source for the ARM64 Capcom arcade core shipped by EmuOrbit. The pinned upstream is [Libretro MAME 0.289 at cbcc8281](https://github.com/libretro/mame/tree/cbcc82810e126c0fdb6fbae4ecef66bf71ff3dde). The upstream COPYING notice applies GNU GPL version 2 to MAME as a whole. Individual files retain their own licenses.

The Capcom filter selects CPS-1, CPS-2 and CPS-3. In `src/osd/modules/input/input_retro.cpp`, the Capcom build uses a consistent six-button cabinet layout. The [Neo Geo MVS source tag](https://github.com/MateusSouzaAlves/MAME.GLP/tree/mame-0.289-emuorbit-mvs.1-source) carries the four-button cabinet variant shipped in the separate MVS core.

## Build on Windows

Use PowerShell, Python, Git for Windows (`usr/bin`) and Android NDK 29.0.14206865. Download the [pinned upstream ZIP](https://codeload.github.com/libretro/mame/zip/cbcc82810e126c0fdb6fbae4ecef66bf71ff3dde). Its SHA-256 is `5e3640d13fc70517666df43a304d0e4f3bf103f4967b4d7a6da3ecb618ae60b1`.

Run the recipe once per board with a separate output directory. It verifies the ZIP, applies the corresponding input change, builds the filtered target, checks the generated driver list and verifies 16 KiB ARM64 ELF load alignment.

```powershell
pwsh -File emuorbit/build_mvs_core.ps1 -Board CapcomCps -SourceArchive PATH_TO_UPSTREAM_ZIP -Ndk PATH_TO_NDK -GitUsrBin PATH_TO_GIT_USR_BIN -Output BUILD_CAPCOM -TempDirectory TEMP_DIRECTORY
pwsh -File emuorbit/build_mvs_core.ps1 -Board NeoGeoMvs -SourceArchive PATH_TO_UPSTREAM_ZIP -Ndk PATH_TO_NDK -GitUsrBin PATH_TO_GIT_USR_BIN -Output BUILD_MVS -TempDirectory TEMP_DIRECTORY
```

| Core | Distributed ARM64 library | SHA-256 |
| --- | --- | --- |
| Capcom CPS-1, CPS-2 and CPS-3 | `libemuorbit_capcomcps.so` | `a8d74b5d2f374a4bfc2dbee0d93bf2eb4c7763f7f62525062b2315ff442d3a02` |
| Neo Geo MVS | `libemuorbit_neogeomvs.so` | `a8933bb06049824f28fe5d97d013aebb6d75d09281471741b47a7bf19d016c87` |

The `emuorbit/` build recipe and filters are supplied under GPL-2.0-or-later. The source release contains no EmuOrbit application code, game ZIPs, or BIOS ZIPs.
