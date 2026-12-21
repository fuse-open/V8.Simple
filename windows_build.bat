@echo off
setlocal
cd /d "%~dp0"
set "ARCH=%~1"
if "%ARCH%"=="" set "ARCH=x64"
set "CONFIG=%~2"
if "%CONFIG%"=="" set "CONFIG=Release"
call building-v8\win-gn.bat %ARCH% %CONFIG% || exit /b 1
where msbuild >nul 2>nul || (echo Run from a Visual Studio 2022 Developer Command Prompt. & exit /b 1)
set "VS_PLATFORM=x64"
if /I "%ARCH%"=="arm64" set "VS_PLATFORM=ARM64"
msbuild V8Simple.vcxproj /p:Configuration=%CONFIG% /p:Platform=%VS_PLATFORM% /m || exit /b 1
copy /Y "lib\windows\%ARCH%\%CONFIG%\V8Simple.dll" "lib\V8Simple.dll" >nul || exit /b 1
dotnet build V8Simple.net.csproj -c Release -o lib || exit /b 1
echo Built lib\V8Simple.dll and lib\V8Simple.net.dll
