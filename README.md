# BK3231S SKD (ported to CMAKE project)

This code was ported from [AriesTian's BM3231](https://github.com/AriesTian/BM3231) repository. Most of it remained untouched, only some fixes and changes required for smooth building using GCC were applied (plus some actual code fixes and additional debug measures).
If you want to use it, build it with CMAKE to generate firmware image (ARM compiler is needed, recommendation is `arm-none-eabi` flavor of GCC). By doing that, three files will appear in `build/bin` directory: an ELF binary (`fw` file), raw binary blob (`fw.bin` file) and flash image with per-block CRCs and attached default configuration, padded to the size of BK3231S's internal flash memory (`fw.img` file). The last one is the one you'd be using to flash your device.

## Building on Windows

The helper script finds the Arm GNU toolchain automatically (it looks in `tools\arm-gnu-toolchain`, then in the sibling `stm32-fly` checkout, then on `PATH`):

```powershell
.\build_gcc.ps1            # configure + build
.\build_gcc.ps1 rebuild    # wipe build\ and build from scratch
.\build_gcc.ps1 clean      # wipe build\ only
```

Requirements: the Arm GNU Toolchain (`arm-none-eabi-gcc`), CMake 3.16+, Ninja and Python 3. CMake and Ninja can be installed with:

```powershell
py -3 -m pip install "cmake<4" ninja
```

In VS Code, `Ctrl+Shift+B` runs the default build task, and the CMake Tools extension uses `CMakePresets.json` (preset `gcc-arm`) for configure/build. If the toolchain is moved, update the path in `CMakePresets.json` and `.vscode\c_cpp_properties.json`, or just use `build_gcc.ps1`, which keeps detecting it automatically.

**As of now, Bluetooth communication doesn't work (JDY-31 module used for tests doesn't appear while looking for BT devices on PC/smartphone). Use it at your own risk, as there is no guarantee for this code to work (properly/at all). Dumping previous firmware before flashing new image is recommended so that you could get back to default working state of device you're going to program using this code.**