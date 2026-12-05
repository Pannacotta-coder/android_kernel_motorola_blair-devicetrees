# blair-devicetrees

Devicetrees de **blair (SM6375)** para **malmo (Moto G85 5G)**, preparados para el
kernel **6.12** (ACK `android16-6.12`, árbol `unified` lineage-24.0).

Este repo es el equivalente para blair de `cliffs-devicetrees` de ctwo: un árbol de
DTs externo al kernel, con la estructura que consume Kleaf (`kernel_dtstree`) y el
target `blair` del SoC tree 6.12.

## 1. Procedencia

| Origen | Repo / rama | Commit | Ruta local |
|---|---|---|---|
| DTs base | `LineageOS/android_kernel_motorola_sm6375` `lineage-22.2` | `d979552f9b2c` | `base-61/arch/arm64/boot/dts/vendor/qcom/` |
| `blair.dtsi` parcheado | copia de trabajo de la fase de compatibles | — | `work/blair-dt/blair.dtsi` |
| DT real del teléfono (verdad) | malmo stock 6.1.145 | — | `~/malmo-dump/dtb/{fdt-live.dtb,live.dts,live-compatibles.txt}` |

Se copió **todo `qcom/`** de `base-61` (1494 ficheros, 14 MB: 136 DTs blair + 14
fogos + `camera/` y `display/`, con sus `bindings/`). No se ha inventado ningún
nodo: el repo es el árbol 6.1 + el parche de compatibles ya acordado + la estructura
de build 6.12.

`include/dt-bindings/` lleva el **subconjunto 6.1** (38 headers) que el preprocesador
pide para estos DTs. Es necesario porque el kernel 6.12 **no** trae
`dt-bindings/interconnect/qcom,holi.h` y `blair.dtsi` lo mantiene a propósito (§3).

## 2. Estructura

```
blair-devicetrees/
├── BUILD.bazel                 # kernel_dtstree("msm_dt")
├── Makefile                    # subdir-y += qcom
├── include/                    # dt-bindings 6.1 que usan estos DTs (+ uapi)
│   ├── dt-bindings/...
│   └── uapi/linux/{input-event-codes.h,msm_ion_ids.h}
├── qcom/
│   ├── Makefile                # CONFIG_ARCH_BLAIR: DTB base + DTBOs
│   ├── platform_map.bzl        # "blair": dtb_list + dtbo_list
│   ├── blair.dtsi              # árbol 6.1 + 7 compatibles (blair/mpm-blair)
│   ├── blair-moto-fogos-base.dts
│   ├── blair-mtp.dts
│   ├── blair-fogos-{evt,dvt1}-overlay.dts
│   ├── camera/, display/       # dtsi + bindings de los techpacks 6.1
│   └── ...                     # resto del árbol qcom 6.1
└── tools/
    ├── build-dtb.sh            # cpp + dtc + fdtoverlay, sin kernel
    └── compat-report.py        # compatibles del DTB vs DT del teléfono / of_match
```

## 3. Cambios respecto al árbol 6.1

### 3.1 Los 7 `compatible` parcheados en `qcom/blair.dtsi`

| Nodo | 6.1 (`base-61`) | Repo | Driver 6.12 |
|---|---|---|---|
| `wakegic` | `qcom,mpm-gic-blair`, `qcom,mpm` | `qcom,mpm-blair`, `qcom,mpm` | `drivers/irqchip/qcom-mpm.c` |
| `clk_virt` | `qcom,holi-clk_virt` | `qcom,blair-clk_virt` | `drivers/interconnect/qcom/blair.c` |
| `mmnrt_virt` | `qcom,holi-mmnrt_virt` | `qcom,blair-mmnrt_virt` | idem |
| `mmrt_virt` | `qcom,holi-mmrt_virt` | `qcom,blair-mmrt_virt` | idem |
| `system_noc` | `qcom,holi-system_noc` | `qcom,blair-system_noc` | idem |
| `config_noc` | `qcom,holi-config_noc` | `qcom,blair-config_noc` | idem |
| `bimc` | `qcom,holi-bimc` | `qcom,blair-bimc` | idem |

Son los 7 compatibles que el teléfono declara como `qcom,blair-*` y que el driver
6.12 espera. Queda **un** `qcom,holi-*` legítimo en `blair.dtsi`:
`qcom,holi-cpucp-l3-cpu` (nodo `cpucp_l3_cpu`, que el DT del teléfono no tiene y
cuyo driver no se ha portado; no molesta).

### 3.2 `holi.h` se mantiene

`qcom/blair.dtsi:6` sigue siendo:

```c
#include <dt-bindings/interconnect/qcom,holi.h>
```

No es un descuido: los DTs usan 10 IDs (`MASTER_APPSS_PROC`, `MASTER_BLSP_1`,
`MASTER_CPUCP_L3_APPS`, `MASTER_LPASS_ANOC`, `MASTER_QUP_2`, `MASTER_QUP_CORE_2`,
`MASTER_SENSORS_AHB`, `MASTER_USB2`, `MASTER_USB3`, `MASTER_USB3_1`) que **no**
están en `qcom,blair.h` de 6.12. Los IDs numéricos son idénticos a blair, el
`of_match` no. Por eso se cambian solo los `compatible`, no el include.

### 3.3 Estructura de build

- `BUILD.bazel`: `kernel_dtstree(name = "msm_dt", ...)`, igual que ctwo.
- `Makefile`: `subdir-y += qcom` y `DTC_FLAGS += -q`.
- `qcom/Makefile`: `CONFIG_ARCH_BLAIR` → base `blair-moto-fogos-base.dtb` (con sus
  overlays `blair-fogos-{evt,dvt1}-overlay.dtbo`) y `blair-mtp.dtb`. Añade
  `KBUILD_DTC_INCLUDE=$(src)/../include` para que el build 6.12 encuentre los
  dt-bindings del repo (el hook `KBUILD_DTC_INCLUDE` de `scripts/Makefile.lib` del
  ACK 6.12). Los DTB base se compilan con `-@` (`__symbols__`) para poder aplicar
  los DTBO.
- `qcom/platform_map.bzl`: mapa `"blair"` con los dos DTB base y los dos DTBO de
  placa, con la misma API que el de ctwo (`get_dtb_list` / `get_dtbo_list`).

## 4. Compilación

### 4.1 Standalone (la que se ha ejecutado)

```sh
cd blair-devicetrees
tools/build-dtb.sh
```

Hace, por cada DTB/DTBO: `cpp -nostdinc -undef -D__DTS__ -I qcom -I include` y
`dtc -f -q -@ -I dts -O dtb`, y después `fdtoverlay` del base + overlay de placa.
Log completo en `out/build.log` (gitignored).

Resultado (**rc=0** en los 9 pasos):

| Artefacto | Tamaño |
|---|---:|
| `out/blair-moto-fogos-base.dtb` | 323 756 B |
| `out/blair-mtp.dtb` | 496 647 B |
| `out/blair-fogos-evt-overlay.dtbo` | 364 921 B |
| `out/blair-fogos-dvt1-overlay.dtbo` | 364 929 B |
| `out/blair-moto-fogos-evt-merged.dtb` (base + overlay) | 652 449 B |

Los únicos mensajes son *warnings* de `cpp` por macros de PLL de display
redefinidas entre `mdss-10nm-pll-clk.h` y `mdss-5nm-pll-clk.h`; ya ocurren en el
build 6.1 (no son errores).

### 4.2 En el build 6.12

El repo está listo para que el SoC tree 6.12 lo use como `vendor/qcom`:

- `kernel_dtstree("msm_dt")` en `BUILD.bazel`.
- `qcom/platform_map.bzl` → `get_dtb_list("blair")` =
  `["blair-mtp.dtb", "blair-moto-fogos-base.dtb"]`, `get_dtbo_list("blair")` =
  los dos `blair-fogos-*-overlay.dtbo`.
- Kbuild: `CONFIG_ARCH_BLAIR` debe estar activo (rama `blair-target`).

No se ha ejecutado el build de Kleaf real (fuera del alcance de esta tarea: no se
toca `uni` ni el `kernel_platform`).

## 5. Validación contra el DT del teléfono

Herramienta: `tools/compat-report.py` (ver `VALIDACION.md` para el detalle).

| DTB | `compatible` | Faltan vs teléfono (279) |
|---|---:|---:|
| `blair-moto-fogos-base.dtb` | 229 | 115 |
| `blair-mtp.dtb` | 287 | 70 |
| `blair-moto-fogos-base.dtb` + overlay evt | 293 | **68** |

Los 7 compatibles parcheados aparecen **7/7** como `qcom,blair-*` en el DTB
(0 quedan como `qcom,holi-*`/`qcom,mpm-gic-blair`).

De los 16 `of_match` con "blair" de los drivers ya portados en 6.12, **12 casan**
con el DT de placa y **4 no**:

| Driver 6.12 | `of_match` | En el DT |
|---|---|---|
| noc (6 nodos) | `qcom,blair-{bimc,system_noc,config_noc,clk_virt,mmrt_virt,mmnrt_virt}` | sí (6/6) |
| mpm | `qcom,mpm-blair` | sí |
| gcc / dispcc / gpucc / debugcc | `qcom,blair-{gcc,dispcc,gpucc,debugcc}` | sí (4/4) |
| pinctrl | `qcom,blair-pinctrl` | sí |
| UFS PHY | `qcom,ufs-phy-qmp-v4-blair` | **no**: el overlay 6.1 pone `qcom,ufs-phy-qmp-v4-yupik` |
| PAS (3) | `qcom,blair-{adsp,cdsp,modem}-pas` | **no**: el árbol 6.1 no tiene nodos remoteproc de blair |

Los 68 compatibles que faltan son **todos de placa/MMI**, no del SoC (ver §6). El
árbol 6.1 de LineageOS no los trae; el DT real los tiene porque el overlay de
malmo de Motorola no está en `base-61`.

## 6. Qué falta y siguiente paso

1. **Overlay de placa de malmo** (lo que explica los 68 compatibles): PAS
   (7), audio/GPR/codecs (13), cpufreq/DCVS/memlat (11), IOMMU/dma-heaps (7),
   plataforma/SPMI-ADC/misc (18), MMI touch/sensores/fingerprint (10), identidad
   de placa `qcom,blair-mtp` (1) y UFS PHY (1). El árbol 6.1 solo tiene el overlay
   de **fogos**, y malmo no es fogos (board-id `0x43/0x9000` vs `0x48/0xA200`).
2. **Nodos remoteproc/PAS**: el driver 6.12 está portado pero no hay nodo. Se
   pueden extraer de `~/malmo-dump/dtb/live.dts` (`/soc@0/remoteproc@*`) o de la
   dtsi de Moto del árbol stock; es el bloqueo nº 1 para módem/adsp/cdsp.
3. **UFS PHY**: cambiar en el overlay de placa
   `qcom,ufs-phy-qmp-v4-yupik` → `qcom,ufs-phy-qmp-v4-blair` (el teléfono y el
   driver portado usan blair). Es una línea, no se ha aplicado aquí para que el
   repo siga siendo "copia 6.1 + los 7 compatibles acordados".
4. **display / vidc / audio** (fase 5): el DT de placa usa `qcom,holi-vidc` y
   `qcom,holi-asoc-snd`; el teléfono declara `qcom,msm-vidc-blair`,
   `qcom,msm-vidc-ar50lt` y `qcom,holi-asoc-snd` (audio sí coincide). Los
   techpacks 6.12 de video/display aún no están portados.
5. **Build 6.12 real**: activar `ARCH_BLAIR`, montar el `kernel_platform` y
   compilar `//vendor/qcom/sm8850:...` o el target equivalente; hasta entonces
   esto es compilación de DTs, no arranque.

## 7. Reproducir la validación

```sh
tools/build-dtb.sh
tools/compat-report.py --dtb out/blair-mtp.dtb \
    --dtb out/blair-moto-fogos-base.dtb \
    --dtb out/blair-moto-fogos-evt-merged.dtb \
    --kernel-tree ../uni
```
