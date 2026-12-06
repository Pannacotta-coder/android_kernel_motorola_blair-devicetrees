# SPDX-License-Identifier: GPL-2.0

# add-overlay defines the target with following naming convention:
# <base>-<board>-dtbs = base.dtb board.dtbo
#
# Combined dtb target is also generated using the fdt_overlay tool.
# dtb-y += <base>-<board>.dtb

add-overlays = $(foreach o,$1,$(foreach b,$2,$(eval $(basename $b)-$(basename $o)-dtbs = $b $o) $(basename $b)-$(basename $o).dtb))

# The dt-bindings used by the DTs are shipped in include/ (see README.md).
# The DT bindings live in $(src)/../include.  The 6.12 ACK tree has no
# KBUILD_DTC_INCLUDE hook in scripts/Makefile.lib, so append to DTC_INCLUDE.
DTC_INCLUDE += $(src)/../include

# blair-dtb-y is the list of DTBs to install for a non-overlay build.
# blair-overlays-dtb-y is the list of DTBs and DTBOs to install for an
# overlay build (see DTB_TYPES in scripts/Makefile.dtbinst).

ifneq ($(CONFIG_ARCH_QTI_VM), y)

# Motorola malmo (Moto G85 5G, SM6375/blair).
#
# The fogos board DTBOs sit on top of the fogos board base from the msm-6.1
# LineageOS tree. blair-mtp.dtb is kept as well: the live DT of the phone
# reports "qcom,blair-mtp" as its first compatible, which is what the 6.1 tree
# produces from blair-mtp.dts.
BLAIR_BASE_DTB += blair-moto-fogos-base.dtb
BLAIR_MTP_DTB += blair-mtp.dtb
# Phase 1: Motorola production base decompiled from the stock vendor_boot.
# The board overlay (blair-malmo-overlay.dtbo, board-id <0x43 0x9000>) is the
# stock dtbo decompiled plus the 6.12 changes (PON), and replaces the stock
# dtbo partition.
BLAIR_STOCK_BASE_DTB += blair-moto-base.dtb

BLAIR_BOARDS += \
		blair-fogos-evt-overlay.dtbo \
		blair-fogos-dvt1-overlay.dtbo

# Phase 1: only the Motorola production base is built.  The fogos/mtp bases and
# overlays stay in the tree as source reference, but 6.12 derives .dtbo only from
# .dtso (the 6.1 overlays here are .dts) and they are not on the boot path yet.
blair-dtb-$(CONFIG_ARCH_BLAIR) += $(BLAIR_STOCK_BASE_DTB)

dtb-y += $(blair-dtb-y)

# Motorola malmo board overlay (board-id <0x43 0x9000>): stock dtbo as source
# plus the 6.12 changes (PON).  Built into dtbo.img by kleaf.
dtbo-$(CONFIG_ARCH_BLAIR) += blair-malmo-overlay.dtbo

# Every base DTB needs __symbols__ so the bootloader/fdtoverlay can apply the
# board overlays on top of it. The fogos base is listed in a -dtbs tuple, so
# 6.12's scripts/Makefile.lib adds -@ to it automatically; blair-mtp has no
# overlay in this tree and needs the flag explicitly.
DTC_FLAGS_blair-mtp := -@
DTC_FLAGS_blair-moto-base := -@
# The overlay itself needs __symbols__/fixups: it targets &spmi_bus and the
# labels of the base (see the comments at the top of the .dts).
DTC_FLAGS_blair-malmo-overlay := -@

endif

# dtbo-y is built from `dtbs` through scripts/Makefile.dtbs' %.dtbo: %.dtso
# rule (Makefile.lib adds $(obj)/ to every always-y entry).
always-y        := $(dtb-y) $(dtbo-y)
clean-files     := *.dtb *.dtbo
