<#
.SYNOPSIS
    Builds the BK3231S firmware with CMake + Ninja + arm-none-eabi-gcc on Windows.

.DESCRIPTION
    The script does not require the Arm toolchain to be on PATH: it first looks
    in this repository (tools\arm-gnu-toolchain\*), then in the sibling
    stm32-fly checkout used during bring-up, and finally on PATH.

.PARAMETER Action
    build    - configure (if needed) and build (default)
    rebuild  - delete the build directory and build from scratch
    clean    - delete the build directory

.EXAMPLE
    .\build_gcc.ps1
    .\build_gcc.ps1 rebuild
    .\build_gcc.ps1 clean
#>
[CmdletBinding()]
param(
    [ValidateSet('build', 'rebuild', 'clean')]
    [string]$Action = 'build'
)

$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$BuildDir = Join-Path $RepoRoot 'build'
$BinDir = Join-Path $BuildDir 'bin'

function Find-ArmToolchain {
    $patterns = @(
        (Join-Path $RepoRoot 'tools\arm-gnu-toolchain\*\bin\arm-none-eabi-gcc.exe'),
        (Join-Path (Split-Path -Parent $RepoRoot) 'stm32-fly\tools\arm-gnu-toolchain\*\bin\arm-none-eabi-gcc.exe')
    )

    foreach ($pattern in $patterns) {
        $gcc = Get-ChildItem -Path $pattern -File -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($gcc) { return $gcc.FullName }
    }

    $gccCommand = Get-Command 'arm-none-eabi-gcc' -ErrorAction SilentlyContinue
    if ($gccCommand) { return $gccCommand.Source }

    return $null
}

function Remove-BuildOutput {
    if (Test-Path $BuildDir) {
        Remove-Item -Path $BuildDir -Recurse -Force
    }
}

if ($Action -eq 'clean' -or $Action -eq 'rebuild') {
    Remove-BuildOutput
    Write-Host 'Build directory cleaned.' -ForegroundColor Yellow
    if ($Action -eq 'clean') { return }
}

$gcc = Find-ArmToolchain
if (-not $gcc) {
    throw @'
arm-none-eabi-gcc.exe was not found.

Install the Arm GNU toolchain and either:
  - put it under <repo>\tools\arm-gnu-toolchain\<version>\bin\, or
  - add its bin directory to PATH.
'@
}

# Make sure the compiler's own bin directory is first in PATH,
# so that cc1, as, ld and objcopy are all found.
$env:PATH = (Split-Path -Parent $gcc) + ';' + $env:PATH

$cmake = (Get-Command 'cmake' -ErrorAction SilentlyContinue).Source
if (-not $cmake) {
    throw "CMake not found. Install it with:  py -3 -m pip install 'cmake<4' ninja"
}

$ninja = (Get-Command 'ninja' -ErrorAction SilentlyContinue).Source
if (-not $ninja) {
    throw 'Ninja not found. Install it with:  py -3 -m pip install ninja'
}

$python = (Get-Command 'python' -ErrorAction SilentlyContinue).Source
if (-not $python) {
    throw 'Python 3 not found. prepare_image.py needs it to generate fw.img.'
}

Write-Host "Toolchain : $gcc"
Write-Host "CMake     : $cmake"
Write-Host "Ninja     : $ninja"
Write-Host "Python    : $python"
Write-Host ''

& $cmake -S $RepoRoot -B $BuildDir -G Ninja `
    '-DCMAKE_BUILD_TYPE=Release' `
    "-DCMAKE_C_COMPILER=$gcc" `
    "-DCMAKE_ASM_COMPILER=$gcc" `
    "-DCMAKE_MAKE_PROGRAM=$ninja"
if ($LASTEXITCODE -ne 0) {
    throw "CMake configure failed with exit code $LASTEXITCODE."
}

& $cmake --build $BuildDir --parallel
if ($LASTEXITCODE -ne 0) {
    throw "Build failed with exit code $LASTEXITCODE."
}

$image = Join-Path $BinDir 'fw.img'
if (-not (Test-Path $image)) {
    throw "Expected flash image was not generated: $image"
}

Write-Host ''
Write-Host 'Firmware artifacts:' -ForegroundColor Green
Get-ChildItem -Path $BinDir -File | Format-Table Name, Length -AutoSize
Write-Host "Flash image: $image" -ForegroundColor Green
