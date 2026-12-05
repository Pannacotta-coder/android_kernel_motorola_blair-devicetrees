#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0
#
# Standalone build of the blair (SM6375) / malmo devicetrees with
# cpp + dtc, without a kernel tree. Results and a full log go to out/.
#
#   tools/build-dtb.sh
#
# Environment: OUT (output directory), CPP, DTC.

set -euo pipefail

DT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
OUT=${OUT:-"$DT_DIR/out"}
CPP=${CPP:-cpp}
DTC=${DTC:-dtc}
FDTOVERLAY=${FDTOVERLAY:-fdtoverlay}

mkdir -p "$OUT"
LOG=$OUT/build.log
: > "$LOG"

CPPFLAGS=(-nostdinc -undef -D__DTS__ -x assembler-with-cpp
	  -I "$DT_DIR/qcom" -I "$DT_DIR/include")

run() {
	echo "\$ $*" >>"$LOG"
	if "$@" >>"$LOG" 2>&1; then
		echo "  -> rc=0" >>"$LOG"
		return 0
	fi
	local rc=$?
	echo "  -> rc=$rc" >>"$LOG"
	return "$rc"
}

# build <source.dts> <output.dtb|.dtbo>
build() {
	local src=$1 out=$2
	local pre="$OUT/$(basename "${out%.*}").pre.dts"
	echo "=== $src -> $(basename "$out")" >>"$LOG"
	run "$CPP" "${CPPFLAGS[@]}" -o "$pre" "$DT_DIR/qcom/$src"
	# -@ emits __symbols__ so the bootloader/fdtoverlay can apply DTBOs.
	run "$DTC" -f -q -@ -I dts -O dtb -o "$out" "$pre"
}

build blair-moto-fogos-base.dts  "$OUT/blair-moto-fogos-base.dtb"
build blair-mtp.dts              "$OUT/blair-mtp.dtb"
# Stock Motorola base (decompiled from the vendor_boot of MMI-W1UOS36H.35-39-7).
# The malmo board layer (board-id 0x43/0x9000) lives in the stock DTBO partition.
build blair-moto-base.dts        "$OUT/blair-moto-base.dtb"
build blair-fogos-evt-overlay.dts   "$OUT/blair-fogos-evt-overlay.dtbo"
build blair-fogos-dvt1-overlay.dts  "$OUT/blair-fogos-dvt1-overlay.dtbo"

# Board DT as the bootloader sees it: base + overlay.
echo "=== fdtoverlay blair-moto-fogos-base.dtb + blair-fogos-evt-overlay.dtbo" >>"$LOG"
run "$FDTOVERLAY" -i "$OUT/blair-moto-fogos-base.dtb" \
	-o "$OUT/blair-moto-fogos-evt-merged.dtb" \
	"$OUT/blair-fogos-evt-overlay.dtbo"

echo "build OK (rc=0); log: $LOG"
ls -l "$OUT"/*.dtb "$OUT"/*.dtbo
