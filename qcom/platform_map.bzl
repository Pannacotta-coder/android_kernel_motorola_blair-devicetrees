_platform_map = {
    "blair": {
        "dtb_list": [
            # keep sorted
            # Base that matches the phone's root compatible
            # ("qcom,blair-mtp", see live DT of malmo).
            {"name": "blair-mtp.dtb"},
            # Board base for the fogos/malmo variants: the 6.1 tree builds the
            # blair-fogos-*-overlay.dtbo overlays on top of this one.
            {"name": "blair-moto-fogos-base.dtb"},
        ],
        "dtbo_list": [
            # keep sorted
            {"name": "blair-fogos-dvt1-overlay.dtbo"},
            {"name": "blair-fogos-evt-overlay.dtbo"},
        ],
    },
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
