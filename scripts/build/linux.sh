#!/usr/bin/env bash
set -euo pipefail
root=$PWD
deps=$root/.deps
build=$root/.build
mkdir -p "$build" "$root/dist"
tar -xf "$deps/postgresql-15.20.tar.bz2" -C "$build"
pg=$build/postgresql-15.20
cd "$pg"
./configure --with-openssl --without-readline --without-zlib CC='gcc -m32' CFLAGS='-O2 -fPIC'
make -j4 -C src/interfaces/libpq all
cd "$root"
ext=$build/extension
mkdir -p "$ext/pgsql"
cp "$deps/sm/extensions/pgsql/"{extension.cpp,extension.h,smsdk_config.h} "$ext/"
cp "$deps/sm/extensions/pgsql/pgsql/"*.{h,cpp} "$ext/pgsql/"
patch --silent -p1 -d "$ext" < extension/verify-full.patch
export SOURCE_DATE_EPOCH=0
g++ -m32 -std=c++17 -O2 -fPIC -fno-rtti -fvisibility=hidden -shared \
    -DLINUX -DPOSIX -D_LINUX -DPLATFORM_X86 \
    -I"$pg/src/interfaces/libpq" -I"$pg/src/include" -I"$ext" \
    -I"$deps/sm/public" -I"$deps/sp/include" -I"$deps/amtl" -I"$deps/amtl/amtl" \
    -I"$deps/mm/core/sourcehook" \
    "$deps/sm/public/smsdk_ext.cpp" "$ext/extension.cpp" "$ext"/pgsql/*.cpp \
    -Wl,--exclude-libs,ALL -Wl,-z,defs \
    -Wl,--start-group "$pg/src/interfaces/libpq/libpq.a" "$pg/src/common/libpgcommon_shlib.a" "$pg/src/port/libpgport_shlib.a" -Wl,--end-group \
    -lssl -lcrypto -lpthread -lm -o "$build/dbi.pgsql.ext.so"
readelf -h "$build/dbi.pgsql.ext.so" | grep 'Intel 80386'
nm -D --defined-only "$build/dbi.pgsql.ext.so" | grep -w GetSMExtAPI
