V8.Simple
===

Simplified interface to the V8 library, suitable for interfacing with other
languages. Includes a C# P/Invoke interface.

The main implementation is in `V8Simple.{cpp,h}`. `V8Simple.cs` is the C#
wrapper.

The macOS, Android, and Windows build paths use the version in
`building-v8/V8_VERSION` (currently 8.9.255.2).

## Build on macOS

Run `building-v8/fetch.sh` to obtain the V8 source and dependencies, then
`building-v8/osx-gn.sh arm64` to build and stage `libv8_monolith.a` in
`deps/libs/osx/arm64`. The build uses GN, Ninja, Apple clang, and Python 3.9.

Run `./osx_build.sh arm64` for Apple Silicon, `./osx_build.sh x64` for Intel,
or `./osx_build.sh universal` when both sets of archives are available. The
default is the host architecture. The script uses only Apple clang, `lipo`,
and the .NET SDK. It writes the architecture-specific libraries to
`lib/osx-arm64` and `lib/osx-x64`, and the selected or universal library to
`lib/libV8Simple.dylib`. The managed assembly is `lib/V8Simple.net.dll`.
Keep the appropriate dylib next to the managed assembly in applications that
use it.

After building the dylib, run `dotnet run --project test/Test.csproj -c Release`
to execute the 12 NUnit checks. The test project copies the dylib into its
output directory.

Build x64 V8 first with `building-v8/osx-gn.sh x64` if needed. The debugger
entry points now use the V8 Inspector protocol, so debugger commands and
messages use its JSON format.

## Build for Android

Install the Android SDK and NDK (NDK 30 is the version used for script checks)
and set `ANDROID_HOME` and `ANDROID_NDK_HOME`. On macOS or Linux, run:

```sh
./building-v8/fetch.sh android
./building-v8/android-gn.sh arm64
./android_build.sh arm64
```

This builds `lib/android-arm64-v8a/libV8Simple.so` from V8 8.9.255.2.
Use `arm` in both build commands for `armeabi-v7a`. Set `ANDROID_API` to raise
the Android API level from the default of 21. The wrapper uses the same C
exports as the macOS library. Android needs its native `.so` packaged under
the corresponding ABI in the consuming app.

## Build for Windows

On a Windows machine, install Visual Studio 2022 with C++ tools, the .NET 10
SDK, Git, depot_tools, and Ninja. The fetch script installs the pinned GN.
Open a Visual Studio Developer Command
Prompt with these tools on `PATH`, then run:

```bat
building-v8\fetch.bat
windows_build.bat x64 Release
```

Use `x86` for a 32-bit build and `Debug` for a debug build. The build writes
`lib\V8Simple.dll` next to `lib\V8Simple.net.dll`, and retains the native DLL
under `lib\windows\x64\Release` (or the selected architecture/configuration).
