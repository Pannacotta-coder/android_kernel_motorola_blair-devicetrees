_platform_map = {
    "blair": {
        "dtb_list": [
            # Phase 1: Motorola production base (decompiled from the stock
            # vendor_boot).  The stock dtbo partition stays for the first
            # boots; blair-malmo-overlay.dtbo carries the 6.12 PON change.
            {"name": "blair-moto-base.dtb"},
        ],
        "dtbo_list": [
            # Motorola malmo board overlay: stock dtbo as source plus the 6.12
            # changes (PON).  Built by kleaf and packaged into dtbo.img.
            {"name": "blair-malmo-overlay.dtbo"},
            # keep sorted
            {"name": "blair-fogos-dvt1-overlay.dtbo"},
            {"name": "blair-fogos-evt-overlay.dtbo"},
        ],
    },
    # The 6.12 SoC tree (unified/BUILD.bazel) defines every LA target eagerly,
    # and each define_*() calls get_dtb_list() at *load* time, so this map has
    # to answer for all of them even though this repo only ships blair DTs.
    # These placeholders keep the SoC BUILD.bazel loading; their DTBs live in
    # the corresponding *-devicetrees repos, which this tree does not vend.
    # Keep sorted.
    "autogvm": {"dtb_list": [], "dtbo_list": []},
    "bengal": {"dtb_list": [], "dtbo_list": []},
    "canoe": {"dtb_list": [], "dtbo_list": []},
    "canoe-oemvm": {"dtb_list": [], "dtbo_list": []},
    "canoe-tuivm": {"dtb_list": [], "dtbo_list": []},
    "glymur": {"dtb_list": [], "dtbo_list": []},
    "hamoa": {"dtb_list": [], "dtbo_list": []},
    "hamoa_la": {"dtb_list": [], "dtbo_list": []},
    "lahaina": {"dtb_list": [], "dtbo_list": []},
    "malabar": {"dtb_list": [], "dtbo_list": []},
    "malabar-oemvm": {"dtb_list": [], "dtbo_list": []},
    "malabar-tuivm": {"dtb_list": [], "dtbo_list": []},
    "monaco": {"dtb_list": [], "dtbo_list": []},
    "seraph": {"dtb_list": [], "dtbo_list": []},
    "seraph-tuivm": {"dtb_list": [], "dtbo_list": []},
    "shikra": {"dtb_list": [], "dtbo_list": []},
    "shikra-oemvm": {"dtb_list": [], "dtbo_list": []},
    "shikra-tuivm": {"dtb_list": [], "dtbo_list": []},
    "shikra_auto": {"dtb_list": [], "dtbo_list": []},
    "shikra_tiny": {"dtb_list": [], "dtbo_list": []},
    "sun": {"dtb_list": [], "dtbo_list": []},
    "sun-oemvm": {"dtb_list": [], "dtbo_list": []},
    "sun-tuivm": {"dtb_list": [], "dtbo_list": []},
    "vienna": {"dtb_list": [], "dtbo_list": []},
    "waipio": {"dtb_list": [], "dtbo_list": []},
}

def _get_dtb_lists(target, dt_overlay_supported):
    if not target in _platform_map:
        fail("{} not in device tree platform map!".format(target))

    ret = {
        "dtb_list": [],
        "dtbo_list": [],
        "custom_dtbo_img_list": [],
    }

    for dtb_node in [target] + _platform_map[target].get("binary_compatible_with", []):
        ret["dtb_list"].extend(_platform_map[dtb_node].get("dtb_list", []))
        if dt_overlay_supported:
            ret["dtbo_list"].extend(_platform_map[dtb_node].get("dtbo_list", []))
            ret["custom_dtbo_img_list"].extend(_platform_map[dtb_node].get("custom_dtbo_img_list", []))
        else:
            for dtb in _platform_map[dtb_node].get("dtb_list", []):
                dtb_base = dtb["name"].replace(".dtb", "")
                for dtbo in _platform_map[dtb_node].get("dtbo_list", []):
                    dtbo_base = dtbo["name"].replace(".dtbo", "")
                    ret["dtb_list"].append({"name": "{}-{}.dtb".format(dtb_base, dtbo_base)})

    return ret

def get_dtb_list(target, dt_overlay_supported = True):
    return [dtb["name"] for dtb in _get_dtb_lists(target, dt_overlay_supported).get("dtb_list", [])]

def get_dtbo_list(target, dt_overlay_supported = True):
    return [dtb["name"] for dtb in _get_dtb_lists(target, dt_overlay_supported).get("dtbo_list", [])]

def get_custom_dtbo_img_list(target, dt_overlay_supported = True):
    return _get_dtb_lists(target, dt_overlay_supported).get("custom_dtbo_img_list", [])
