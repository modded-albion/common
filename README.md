# Masters of Albion: common

The shared code of the mod loader and the mods of Masters of Albion.

## Build

Requirements: Visual Studio with the C++ tools, and the vcpkg checkout of Masters of Albion Reforged.

```bat
tools\preset.bat x64-release
```

```sh
git submodule add *repo_url* external/common
```

```cmake
add_subdirectory(external/common)
target_link_libraries(my_mod PRIVATE moa_mod_sdk moa_mod_game)
```

## Build and test on Linux

```
tools/preset.sh linux-release [configure|compile|test|all]
```

The result is the same Windows code. The presets `linux-release` and `linux-debug` use `cmake/linux/ClangClWindows.cmake`:

- LLVM 23 with clang-cl, lld-link and llvm-ml64. `MOA_LLVM_ROOT` gives its folder.
- The headers and the libraries of MSVC 14.51 and the Windows SDK 10.0.26100. `MOA_WINSYSROOT` gives their folder. They
  come from a Windows installation of Visual Studio.
- CMake, Ninja, vcpkg and Wine. The tests use their own Wine prefix (`cmake/linux/wine-run.sh`).

clang-cl guards only the calls in a `__try` block, not a memory access in the block itself. Put such an access in a
function with `__declspec(noinline)`.

## Tests

 `ctest --preset x64-release`
