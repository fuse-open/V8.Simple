@echo off
rem V8 8.9's v8_monolith target already produces one static library.
call "%~dp0win-gn.bat" x64 %*
