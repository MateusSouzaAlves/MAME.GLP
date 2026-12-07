param(
    [Parameter(Mandatory)][string]$SourceArchive,
    [Parameter(Mandatory)][string]$Ndk,
    [Parameter(Mandatory)][string]$GitUsrBin,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$TempDirectory,
    [ValidateRange(1, 32)][int]$Jobs = 6,
    [ValidateSet("NeoGeoMvs", "CapcomCps")][string]$Board = "NeoGeoMvs"
)

$ErrorActionPreference = "Stop"
$tempPath = (New-Item -ItemType Directory -Path $TempDirectory -Force).FullName
$env:TEMP = $tempPath
$env:TMP = $tempPath
$env:ANDROID_NDK_HOME = (Resolve-Path -LiteralPath $Ndk).Path.Replace('\', '/')
$shellPath = (Resolve-Path -LiteralPath $GitUsrBin).Path
$env:PATH = "$shellPath;$env:PATH"
$llvm = "$env:ANDROID_NDK_HOME/toolchains/llvm/prebuilt/windows-x86_64/bin"
$make = "$env:ANDROID_NDK_HOME/prebuilt/windows-x86_64/bin/make.exe"
$outputPath = (New-Item -ItemType Directory -Path $Output -Force).FullName
$jni = (New-Item -ItemType Directory -Path "$outputPath/jni/arm64-v8a" -Force).FullName
$archive = (Resolve-Path -LiteralPath $SourceArchive).Path
$revision = "cbcc82810e126c0fdb6fbae4ecef66bf71ff3dde"
$expected = "5E3640D13FC70517666DF43A304D0E4F3BF103F4967B4D7A6DA3ECB618AE60B1"
$isMvs = $Board -eq 'NeoGeoMvs'
$target = if ($isMvs) { 'neogeomvs' } else { 'capcomcps' }
$filter = if ($isMvs) { 'mvs.flt' } else { 'capcom-cps.flt' }
$filterName = "emuorbit-$filter"
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $expected) {
    throw "MAME source archive does not match $revision"
}
$sourceRoot = (New-Item -ItemType Directory -Path "$outputPath/source" -Force).FullName
$source = "$sourceRoot/mame-$revision"
if (!(Test-Path -LiteralPath "$source/makefile")) {
    python -B -m zipfile -e $archive $sourceRoot
    if ($LASTEXITCODE -ne 0) { throw "Could not extract the pinned MAME source" }
}

# Use a fresh build directory on the first run from the pinned source snapshot.
# Commands use the Android NDK compiler for both compilation and linking.
Push-Location -LiteralPath $source
try {
    # Keep cabinet A/B/C/D consistent with the Android overlay and controller.
    # Upstream per-title fighting profiles otherwise change B/C on some sets.
    $inputPath = Join-Path $source "src/osd/modules/input/input_retro.cpp"
    $input = [IO.File]::ReadAllText($inputPath)
    $layoutMarker = if ($isMvs) { '// EmuOrbit MVS cabinet layout' } else { '// EmuOrbit CPS cabinet layout' }
    if (!$isMvs -and $input.Contains($layoutMarker)) {
        $updated = $input -replace '(?m)^   const auto board_source = core_filename_extract_base\(machine.system\(\).type.source\(\), true\);\r?\n   if \(board_source == "cps1" \|\| board_source == "cps2"(?: \|\| board_source == "cps3")?\)\r?\n      return;', '   return;'
        if ($updated -cne $input) {
            [IO.File]::WriteAllText($inputPath, $updated)
            $input = $updated
        }
    }
    if (!$input.Contains($layoutMarker)) {
        $anchor = '(?m)^   button_mapping\[5\] = RETROPAD_R;\r?$'
        $binding = $input.IndexOf("void Input_Binding(running_machine &machine)")
        if ($binding -lt 0) { throw "MAME input binding anchor changed" }
        $match = [regex]::Match($input.Substring($binding), $anchor)
        if (!$match.Success) { throw "MAME button mapping anchor changed" }
        if ($isMvs) {
            $layout = @"
   // EmuOrbit MVS cabinet layout
   if (core_filename_extract_base(machine.system().type.source(), true) == "neogeo")
   {
      button_mapping[0] = RETROPAD_Y;
      button_mapping[1] = RETROPAD_B;
      button_mapping[2] = RETROPAD_X;
      button_mapping[3] = RETROPAD_A;
      return;
   }
"@
        } else {
            $layout = @"
   // EmuOrbit CPS cabinet layout
   return;
"@
        }
        $layout = $layout.Replace([string][char]13, "").TrimStart()
        $input = $input.Insert($binding + $match.Index + $match.Length, "`n`n   " + $layout)
        [IO.File]::WriteAllText($inputPath, $input)
    }
    Copy-Item -LiteralPath "$PSScriptRoot/$filter" -Destination $filterName -Force
    # Copy-Item preserves the source timestamp. Force make to notice filter updates
    # even when the generated driver list is newer than the filter in the checkout.
    (Get-Item -LiteralPath $filterName).LastWriteTime = Get-Date
    & $make android-arm64 "SHELL=sh.exe" SHELLTYPE=posix TARGETOS=android-arm64 gcc=android-arm64 PLATFORM=arm64 `
        OSD=retro CONFIG=libretro TARGET=mame "SUBTARGET=$target" "SOURCEFILTER=$filterName" `
        GENIE=3rdparty/bx/tools/bin/windows/genie.exe PYTHON_EXECUTABLE=python `
        "CC=$llvm/clang.exe" "CXX=$llvm/clang++.exe" REGENIE=1 NOWERROR=1 `
        NO_USE_MIDI=1 NO_USE_PORTAUDIO=1 "LDOPTS=-Wl,-z,max-page-size=16384" NEW_GIT_VERSION=cbcc8281 "-j$Jobs"
    if ($LASTEXITCODE -ne 0) { throw "$Board build failed with exit $LASTEXITCODE" }

    $drivers = Get-Content -Raw -LiteralPath "build/generated/mame/$target/drivlist.cpp"
    $expectedDrivers = if ($isMvs) { @('neogeo', 'kof2002') } else { @('sf2', 'avsp', 'ddtod', 'sfiii3n', 'jojoba') }
    $excludedDrivers = if ($isMvs) { @('aes', 'pacman', 'sf2') } else { @('neogeo', 'kof2002', 'pacman') }
    foreach ($driver in $expectedDrivers) {
        if ($drivers -notmatch "GAME_EXTERN\($driver\)") { throw "Missing $Board driver $driver" }
    }
    foreach ($driver in $excludedDrivers) {
        if ($drivers -match "GAME_EXTERN\($driver\)") { throw "Unexpected $Board driver $driver" }
    }
    $library = "$jni/libemuorbit_$target.so"
    & "$llvm/llvm-strip.exe" --strip-unneeded -o $library "${target}_libretro_android.dll"
    if ($LASTEXITCODE -ne 0) { throw "Could not stage the stripped $Board library" }
    $elf = & "$llvm/llvm-readelf.exe" -h -l $library
    $load = $elf | Where-Object { $_ -match '^\s*LOAD\s' }
    if ($LASTEXITCODE -ne 0 -or ($elf -join ' ') -notmatch 'AArch64' -or !$load -or ($load -notmatch '0x4000\s*$')) {
        throw "Expected an AArch64 ELF with 16 KiB load segments"
    }
    Get-FileHash -LiteralPath $library
} finally {
    Pop-Location
}
