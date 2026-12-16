@rem SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Preserve the caller's directory and locale. Only remove incompatible aliases.
for %%L in (C.UTF-8 C.UTF8) do (
    if /i "%LANG%"=="%%L" set "LANG="
    if /i "%LC_ALL%"=="%%L" set "LC_ALL="
    if /i "%LC_CTYPE%"=="%%L" set "LC_CTYPE="
)

for %%I in (Rscript.exe) do set "rscript=%%~$PATH:I"
if defined rscript goto run
if defined R_HOME if exist "%R_HOME%\bin\Rscript.exe" (
    set "rscript=%R_HOME%\bin\Rscript.exe"
    goto run
)
for %%K in (HKCU HKLM) do (
    for /f "tokens=2,*" %%A in ('reg.exe query "%%K\Software\R-core\R" /v InstallPath 2^>nul') do (
        if /i "%%A"=="REG_SZ" if exist "%%B\bin\Rscript.exe" (
            set "rscript=%%B\bin\Rscript.exe"
            goto run
        )
    )
)
for %%D in ("%LocalAppData%\Programs\R" "%ProgramFiles%\R") do (
    for /f "delims=" %%V in ('dir /b /ad /o-n "%%~D\R-*" 2^>nul') do (
        if exist "%%~D\%%V\bin\Rscript.exe" (
            set "rscript=%%~D\%%V\bin\Rscript.exe"
            goto run
        )
    )
)
echo Rscript.exe not found. Install R or set R_HOME to your R installation directory. 1>&2
exit /b 1

:run
"%rscript%" %*
exit /b %errorlevel%
