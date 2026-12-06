# EmuOrbit Neo Geo MVS core

This tree contains the source for the ARM64 Neo Geo MVS Libretro core shipped by EmuOrbit.
The pinned upstream is [libretro/mame at cbcc8281](https://github.com/libretro/mame/tree/cbcc82810e126c0fdb6fbae4ecef66bf71ff3dde), MAME 0.289. MAME as a whole is distributed under GNU GPL version 2 under the upstream COPYING notice. Individual files retain their own licenses.

The EmuOrbit change in src/osd/modules/input/input_retro.cpp fixes the four cabinet buttons to a consistent A/B/C/D layout across Neo Geo games. The filter in emuorbit/mvs.flt selects the Neo Geo MVS drivers. The build script applies the same change when building from the upstream archive.

Reproduce on Windows using Android NDK 29.0.14206865, Git for Windows (usr/bin), PowerShell and Python. Download the source ZIP at https://codeload.github.com/libretro/mame/zip/cbcc82810e126c0fdb6fbae4ecef66bf71ff3dde. The recipe checks the upstream source ZIP SHA-256, builds the filtered target and checks the ARM64 ELF load alignment.

    pwsh -File emuorbit/build_mvs_core.ps1 -SourceArchive PATH_TO_UPSTREAM_ZIP -Ndk PATH_TO_NDK -GitUsrBin PATH_TO_GIT_USR_BIN -Output BUILD_DIRECTORY -TempDirectory TEMP_DIRECTORY

Binary: libemuorbit_neogeomvs.so
SHA-256: a8933bb06049824f28fe5d97d013aebb6d75d09281471741b47a7bf19d016c87

The `emuorbit/` build recipe and filter are supplied under GPL-2.0-or-later. The source release contains no EmuOrbit application code, game ZIPs, or BIOS ZIPs.
