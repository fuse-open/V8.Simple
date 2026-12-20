# V8.Simple

Simplified interface to the V8 library, suitable for interfacing with other
languages. Includes a C# P/Invoke interface.

The main implementation is in `V8Simple.{cpp,h}`. `V8Simple.cs` is the C#
wrapper.

V8 is pinned in `building-v8/V8_VERSION` to 15.9.128.73.

Supported native targets are `win-x64`, `win-arm64`, `osx-x64`, `osx-arm64`,
`android-arm64`, and `android-x64`.

The scripts build V8 as a monolithic static library and link it into the
native V8Simple library. They use V8's generated `v8-gn.h` so the wrapper
uses the same public feature flags as the V8 archive. The managed assembly
targets .NET 10.

The builds disable V8's sandbox and process-wide allocator shim. V8 still
links its PartitionAlloc implementation where needed. The wrapper and V8
use the platform C++ standard library consistently.

The macOS configuration uses cppgc's indexed GC metadata mode to avoid a
generated-header ordering issue in V8 15's optional object-section mode.

Temporal is disabled because its Rust archives are not included in V8's
monolithic static archive. ICU support is also disabled.

Set `V8_GEN_ONLY=true` with a GN script to generate build files without
compiling V8. On Windows, use `set V8_GEN_ONLY=true` before `win-gn.bat`.

## macOS

Install Xcode command line tools, Ninja, and the .NET 10 SDK. From the
repository root, fetch the source once, then build each architecture:

```sh
./building-v8/fetch.sh
./building-v8/osx-gn.sh arm64
./osx_build.sh arm64
./building-v8/osx-gn.sh x64
./osx_build.sh x64
```

The native libraries are `lib/osx-arm64/libV8Simple.dylib` and
`lib/osx-x64/libV8Simple.dylib`. Each wrapper build also copies the
last built architecture to `lib/libV8Simple.dylib`.

To create a universal library after building both architectures, run
`./osx_build.sh universal`.

## Android

Use a Linux host and install Ninja. V8 15's GN configuration requires
Linux for Android targets.

`fetch.sh android` downloads V8's Android dependencies, including its
NDK sysroot. The wrapper uses V8's bundled Clang. Set `ANDROID_NDK_HOME`
to use a different NDK sysroot.

The wrapper defaults to Android API 29. Set `ANDROID_API` to raise it.

```sh
./building-v8/fetch.sh android
./building-v8/android-gn.sh arm64
./android_build.sh arm64
./building-v8/android-gn.sh x64
./android_build.sh x64
```

The native libraries are:

- `lib/android-arm64/libV8Simple.so` for Android ABI `arm64-v8a`.
- `lib/android-x64/libV8Simple.so` for Android ABI `x86_64`.

Package each library under its corresponding Android ABI directory in
the consuming app.

## Windows

Install Visual Studio 2022 C++ tools with x64 and ARM64 support, the
.NET 10 SDK, Git, depot_tools, and Ninja.

Open a Visual Studio Developer Command Prompt with depot_tools and
Ninja on `PATH`, then run:

```bat
building-v8\fetch.bat
windows_build.bat x64 Release
windows_build.bat arm64 Release
```

Use `Debug` instead of `Release` for a debug build.

The native libraries are stored under `lib\windows\x64\Release` and
`lib\windows\arm64\Release`. Each wrapper build also copies the last
built DLL to `lib\V8Simple.dll`.

The managed assembly is `lib\V8Simple.net.dll`.

## Checks to run after building

On macOS, with the matching dylib in `lib/`, run:

```sh
dotnet run --project test/Test.csproj -c Release
```

The test project copies the dylib into its output directory.

Consumers can also call `GetV8Version()` to verify that the loaded
native library reports `15.9.128.73`.

The debugger entry points use the V8 Inspector protocol. Debugger
commands and messages are JSON.
