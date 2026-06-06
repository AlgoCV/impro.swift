# impro.swift — Swift bindings for ImPro

Swift wrappers for the [ImPro](https://github.com/AlgoCV/ipas.zig)
image-processing C library:

- `CImPro` — system module exposing the C headers (`impro.c/include/impro.h`).
- `ImPro` — Swift owning wrappers over the C ABI.

## Linking against the C library

The prebuilt, desktop-only C binaries live in the [`impro.c`](../impro.c) binary
distribution, vendored here as the `impro.c` git submodule:

```sh
git submodule update --init
swift test
```

`Package.swift` selects `impro.c/lib/<os>-<arch>/libimpro.a` based on the build
platform. Set `IMPRO_LIB_DIR` to override the directory that contains
`libimpro.a` (e.g. to point at a fresh `zig build` output).
