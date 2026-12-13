#!/bin/sh
# Run inside the Qt6 builder after building the ARM application.
set -eu
qt=/usr/include/arm-linux-gnueabi/qt6
sdk=build/sdk/_deps/pocketbook-sdk-qt6-src/sdk/SDK-B288/usr/arm-obreey-linux-gnueabi/sysroot/usr/local/include
build_test() {
    clang++ -std=c++20 -I"$qt" -I"$qt/QtCore" -I"$sdk" -Ibuild/native/HackerNews_autogen/include "$@" \
        tests/wifi.cpp src/wifi.cpp build/native/HackerNews_autogen/mocs_compilation.cpp \
        -l:libQt6Core.so.6 -o build/test-wifi
}
build_test
build/test-wifi missing-symbols
build_test -rdynamic
build/test-wifi "$@"
