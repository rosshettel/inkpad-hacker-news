#!/bin/sh
# Experimental single-source fallback for a Mac with Xcode CLT but no SDK.
set -eu
cd "$(dirname "$0")/../.."
mkdir -p build
sed '/^#include/d' src/main.cpp > build/arm.cpp
clang++ -target armv7-linux-gnueabi -march=armv7-a -mfloat-abi=softfp -mfpu=neon \
    -DMINIMAL_LAUNCHER -Os -fno-exceptions -fno-rtti -fno-pic -fno-stack-protector -include tools/offline/native.h \
    -std=c++20 -c build/arm.cpp -o build/arm.o
python3 tools/offline/link.py
python3 tools/package.py build/HackerNews.app
