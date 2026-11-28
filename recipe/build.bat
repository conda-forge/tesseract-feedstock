@echo on
:: NB: cmake/ninja can return negative exit codes (e.g. -1), which
:: `if errorlevel 1` does not catch, so compare %ERRORLEVEL% explicitly.

cd tesseract
mkdir build
cd build

cmake -G "Ninja" ^
      %CMAKE_ARGS% ^
      -D CMAKE_BUILD_TYPE=Release ^
      -D CMAKE_PREFIX_PATH=%LIBRARY_PREFIX% ^
      -D CMAKE_INCLUDE_PATH=%LIBRARY_INC% ^
      -D CMAKE_LIBRARY_PATH=%LIBRARY_LIB% ^
      -D CMAKE_INSTALL_PREFIX=%LIBRARY_PREFIX% ^
      -D Leptonica_DIR=%LIBRARY_PREFIX% ^
      -D SW_BUILD=OFF ^
      -D BUILD_TRAINING_TOOLS=OFF ^
      -D BUILD_SHARED_LIBS=ON ^
      -D CMAKE_MODULE_LINKER_FLAGS=-whole-archive ^
      ..
if %ERRORLEVEL% neq 0 exit 1

cmake --build . --config Release --target install
if %ERRORLEVEL% neq 0 exit 1

:: Make a copy of the import library without the embedded version number
:: (e.g. tesseract55.lib -> tesseract.lib).
set "TESS_LIB="
for %%f in ("%LIBRARY_LIB%\tesseract??.lib") do set "TESS_LIB=%%~f"
if not defined TESS_LIB exit 1
copy /Y "%TESS_LIB%" "%LIBRARY_LIB%\tesseract.lib"
if %ERRORLEVEL% neq 0 exit 1

:: Gather all tessdata in %PREFIX%\share\tessdata (where TESSDATA_PREFIX points),
:: matching the layout of the unix builds.
if not exist %PREFIX%\share\tessdata mkdir %PREFIX%\share\tessdata
copy ..\..\tessdata_fast\*.traineddata %PREFIX%\share\tessdata
if %ERRORLEVEL% neq 0 exit 1
copy ..\tessdata\pdf.ttf %PREFIX%\share\tessdata
if %ERRORLEVEL% neq 0 exit 1
move %LIBRARY_PREFIX%\share\tessdata\configs %PREFIX%\share\tessdata\configs
if %ERRORLEVEL% neq 0 exit 1
move %LIBRARY_PREFIX%\share\tessdata\tessconfigs %PREFIX%\share\tessdata\tessconfigs
if %ERRORLEVEL% neq 0 exit 1
rmdir %LIBRARY_PREFIX%\share\tessdata

:: Set TESSDATA_PREFIX via env_vars.d JSON (handled by conda at activation time).
if not exist %PREFIX%\etc\conda\env_vars.d mkdir %PREFIX%\etc\conda\env_vars.d
set "TESS_PREFIX_FWD=%PREFIX:\=/%"
> %PREFIX%\etc\conda\env_vars.d\%PKG_NAME%.json echo {"TESSDATA_PREFIX": "%TESS_PREFIX_FWD%/share/tessdata/"}
if %ERRORLEVEL% neq 0 exit 1
