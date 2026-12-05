# Validación de `blair-devicetrees` contra el DT real de malmo

Fecha: 2026-12-05. Entorno: `dtc` v1.8.1, `cpp` (GCC) 16.2.1, `fdtoverlay` (dtc).
Fuente de verdad: `~/malmo-dump/dtb/live-compatibles.txt` (279 compatibles del
teléfono, extraídos de `/proc/device-tree`; ver nota en §3.3) y
`~/malmo-dump/dtb/fdt-live.dtb` (288 compatibles, el binario completo).

## 1. Compilación

Comando: `tools/build-dtb.sh` (log completo en `out/build.log`).

```
=== blair-moto-fogos-base.dts -> blair-moto-fogos-base.dtb
$ cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I ./qcom -I ./include -o ./out/blair-moto-fogos-base.pre.dts ./qcom/blair-moto-fogos-base.dts
  -> rc=0
$ dtc -f -q -@ -I dts -O dtb -o ./out/blair-moto-fogos-base.dtb ./out/blair-moto-fogos-base.pre.dts
  -> rc=0
=== blair-mtp.dts -> blair-mtp.dtb
$ cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I ./qcom -I ./include -o ./out/blair-mtp.pre.dts ./qcom/blair-mtp.dts
  -> rc=0
$ dtc -f -q -@ -I dts -O dtb -o ./out/blair-mtp.dtb ./out/blair-mtp.pre.dts
  -> rc=0
=== blair-fogos-evt-overlay.dts -> blair-fogos-evt-overlay.dtbo
$ cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I ./qcom -I ./include -o ./out/blair-fogos-evt-overlay.pre.dts ./qcom/blair-fogos-evt-overlay.dts
  -> rc=0
$ dtc -f -q -@ -I dts -O dtb -o ./out/blair-fogos-evt-overlay.dtbo ./out/blair-fogos-evt-overlay.pre.dts
  -> rc=0
=== blair-fogos-dvt1-overlay.dts -> blair-fogos-dvt1-overlay.dtbo
$ cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp -I ./qcom -I ./include -o ./out/blair-fogos-dvt1-overlay.pre.dts ./qcom/blair-fogos-dvt1-overlay.dts
  -> rc=0
$ dtc -f -q -@ -I dts -O dtb -o ./out/blair-fogos-dvt1-overlay.dtbo ./out/blair-fogos-dvt1-overlay.pre.dts
  -> rc=0
=== fdtoverlay blair-moto-fogos-base.dtb + blair-fogos-evt-overlay.dtbo
$ fdtoverlay -i ./out/blair-moto-fogos-base.dtb -o ./out/blair-moto-fogos-evt-merged.dtb ./out/blair-fogos-evt-overlay.dtbo
  -> rc=0
```

Artefactos:

| Fichero | Bytes |
|---|---:|
| `out/blair-fogos-dvt1-overlay.dtbo` | 364929 |
| `out/blair-fogos-evt-overlay.dtbo` | 364921 |
| `out/blair-moto-fogos-base.dtb` | 323756 |
| `out/blair-moto-fogos-evt-merged.dtb` | 652449 |
| `out/blair-mtp.dtb` | 496647 |

**rc=0** en los 9 pasos (4 `cpp` + 4 `dtc` + 1 `fdtoverlay`). Los *warnings* de `cpp`
(macros `VCO_CLK_1`, `PLL_OUT_DIV_1_CLK`, ... redefinidas entre
`mdss-10nm-pll-clk.h` y `mdss-5nm-pll-clk.h`) son preexistentes del árbol 6.1 y no
afectan al resultado.

## 2. Los 7 compatibles parcheados

Comprobado sobre el DTB generado (`dtc -I dtb -O dts`):

| Nodo | Valor en el DTB | ¿Presente? |
|---|---|:--:|
| `wakegic` | `qcom,mpm-blair`, `qcom,mpm` | OK |
| `clk_virt` | `qcom,blair-clk_virt` | OK |
| `mmnrt_virt` | `qcom,blair-mmnrt_virt` | OK |
| `mmrt_virt` | `qcom,blair-mmrt_virt` | OK |
| `system_noc` | `qcom,blair-system_noc` | OK |
| `config_noc` | `qcom,blair-config_noc` | OK |
| `bimc` | `qcom,blair-bimc` | OK |

No queda ningún `qcom,holi-*` de interconnect ni `qcom,mpm-gic-blair` en
`blair.dtsi`. El único `holi` restante es `qcom,holi-cpucp-l3-cpu` (nodo
`cpucp_l3_cpu`, ausente en el teléfono; driver no portado).

El include de interconnect sigue siendo `holi.h`:

```
$ sed -n '1,12p' qcom/blair.dtsi
#include <dt-bindings/clock/qcom,dispcc-blair.h>
#include <dt-bindings/clock/qcom,gcc-blair.h>
#include <dt-bindings/clock/qcom,gpucc-blair.h>
#include <dt-bindings/clock/qcom,rpmcc.h>
#include <dt-bindings/interconnect/qcom,cpucp-l3.h>
#include <dt-bindings/interconnect/qcom,holi.h>
#include <dt-bindings/interconnect/qcom,icc.h>
#include <dt-bindings/interrupt-controller/arm-gic.h>
#include <dt-bindings/soc/qcom,dcc_v2.h>
#include <dt-bindings/soc/qcom,ipcc.h>
#include <dt-bindings/gpio/gpio.h>
#include <dt-bindings/regulator/qcom,rpmh-regulator-levels.h>
```

## 3. Compatibles del teléfono frente al DTB

### 3.1 Recuento

| DTB | `compatible` | Faltan vs `live-compatibles.txt` (279) | Faltan vs `fdt-live.dtb` (288) |
|---|---:|---:|---:|
| `blair-moto-fogos-base.dtb` | 229 | 115 | 120 |
| `blair-mtp.dtb` | 287 | 70 | 74 |
| `blair-moto-fogos-base.dtb` + `blair-fogos-evt-overlay.dtbo` | 293 | **68** | **73** |

El DT de placa (base + overlay) es el que más se acerca al teléfono. Los 68 que
faltan están todos en la tabla de §3.2 y **ninguno es del SoC**: son nodos de
placa/MMI que el árbol 6.1 de LineageOS no trae (el overlay de malmo de Motorola
no está en `base-61`; `base-61` solo tiene el de fogos, que es otra placa:
`0x48/0xA200` frente a `0x43/0x9000` de malmo).

### 3.2 Los 68 compatibles del teléfono que faltan en el DT de placa

| # | `compatible` | Categoría | ¿En fuentes 6.1? |
|---:|---|---|---|
| 1 | `arm,coresight-cti` | plataforma/SPMI-ADC/misc | no |
| 2 | `awinic,aw_sar` | MMI touch/sensores/fingerprint | sí (otro DTB/overlay) |
| 3 | `awinic,haptic_hv` | MMI touch/sensores/fingerprint | no |
| 4 | `domain-idle-state` | cpufreq/DCVS/memlat/idle | no |
| 5 | `focaltech,fts` | MMI touch/sensores/fingerprint | sí (otro DTB/overlay) |
| 6 | `foursemi,fs16xx` | MMI touch/sensores/fingerprint | no |
| 7 | `goodix,gt9916S` | MMI touch/sensores/fingerprint | sí (otro DTB/overlay) |
| 8 | `google,debug-kinfo` | MMI touch/sensores/fingerprint | no |
| 9 | `jiiov,fingerprint` | MMI touch/sensores/fingerprint | no |
| 10 | `mmi,chrg-manager` | MMI touch/sensores/fingerprint | sí (otro DTB/overlay) |
| 11 | `mmi,suspend_dbg` | MMI touch/sensores/fingerprint | no |
| 12 | `qcom,adsp-notify` | PAS / remoteproc | no |
| 13 | `qcom,audio-pkt` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 14 | `qcom,audio-pkt-core-platform` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 15 | `qcom,audio_prm` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 16 | `qcom,bam-v1.7.0` | audio (LPASS/GPR/codecs) | no |
| 17 | `qcom,blair-adsp-pas` | PAS / remoteproc | no |
| 18 | `qcom,blair-cdsp-pas` | PAS / remoteproc | no |
| 19 | `qcom,blair-modem-pas` | PAS / remoteproc | no |
| 20 | `qcom,blair-mtp` | identidad de placa | sí (otro DTB/overlay) |
| 21 | `qcom,bwmon4` | cpufreq/DCVS/memlat/idle | no |
| 22 | `qcom,cpu-hotplug` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 23 | `qcom,cpu-vendor-hooks` | plataforma/SPMI-ADC/misc | no |
| 24 | `qcom,cpufreq-cdev` | cpufreq/DCVS/memlat/idle | no |
| 25 | `qcom,cpufreq-epss` | cpufreq/DCVS/memlat/idle | no |
| 26 | `qcom,dcvs` | cpufreq/DCVS/memlat/idle | no |
| 27 | `qcom,dcvs-hw` | cpufreq/DCVS/memlat/idle | no |
| 28 | `qcom,dcvs-path` | cpufreq/DCVS/memlat/idle | no |
| 29 | `qcom,dload-mode` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 30 | `qcom,dma-heaps` | IOMMU/dma-heaps/mem-buf | no |
| 31 | `qcom,fsa4480-i2c` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 32 | `qcom,geni-debug-uart` | plataforma/SPMI-ADC/misc | no |
| 33 | `qcom,geni-se-qup` | plataforma/SPMI-ADC/misc | no |
| 34 | `qcom,gic-intr-routing` | plataforma/SPMI-ADC/misc | no |
| 35 | `qcom,gpr` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 36 | `qcom,iommu-debug-test` | IOMMU/dma-heaps/mem-buf | no |
| 37 | `qcom,iommu-debug-usecase` | IOMMU/dma-heaps/mem-buf | no |
| 38 | `qcom,iommu-dma` | IOMMU/dma-heaps/mem-buf | no |
| 39 | `qcom,logbuf-vendor-hooks` | plataforma/SPMI-ADC/misc | no |
| 40 | `qcom,lpm-cluster-dev` | cpufreq/DCVS/memlat/idle | no |
| 41 | `qcom,mem-buf` | IOMMU/dma-heaps/mem-buf | sí (otro DTB/overlay) |
| 42 | `qcom,mem-buf-msgq` | IOMMU/dma-heaps/mem-buf | no |
| 43 | `qcom,memlat` | cpufreq/DCVS/memlat/idle | no |
| 44 | `qcom,memlat-grp` | cpufreq/DCVS/memlat/idle | no |
| 45 | `qcom,memlat-mon` | cpufreq/DCVS/memlat/idle | no |
| 46 | `qcom,minidump` | PAS / remoteproc | no |
| 47 | `qcom,msm-audio-ion-cma` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 48 | `qcom,ois` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 49 | `qcom,pil-reloc-info` | PAS / remoteproc | no |
| 50 | `qcom,pmu` | IOMMU/dma-heaps/mem-buf | no |
| 51 | `qcom,reboot-reason` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 52 | `qcom,rpm-stats` | plataforma/SPMI-ADC/misc | no |
| 53 | `qcom,show-resume-irqs` | plataforma/SPMI-ADC/misc | no |
| 54 | `qcom,slim-ngd-v1.5.0` | audio (LPASS/GPR/codecs) | no |
| 55 | `qcom,sn-nci` | plataforma/SPMI-ADC/misc | sí (otro DTB/overlay) |
| 56 | `qcom,spf-core-platform` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 57 | `qcom,spf_core` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 58 | `qcom,spmi-adc-tm5` | plataforma/SPMI-ADC/misc | no |
| 59 | `qcom,spmi-adc-tm5-gen2` | plataforma/SPMI-ADC/misc | no |
| 60 | `qcom,spmi-adc-tm5-iio` | plataforma/SPMI-ADC/misc | no |
| 61 | `qcom,thermal-pause` | plataforma/SPMI-ADC/misc | no |
| 62 | `qcom,ufs-phy-qmp-v4-blair` | UFS PHY | no |
| 63 | `qcom,va-minidump` | PAS / remoteproc | no |
| 64 | `qcom,wcd938x-codec` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 65 | `qcom,wcd938x-slave` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 66 | `qcom,wsa881x-i2c-codec` | audio (LPASS/GPR/codecs) | sí (otro DTB/overlay) |
| 67 | `slim217,221` | audio (LPASS/GPR/codecs) | no |
| 68 | `ti,bq25960-standalone` | MMI touch/sensores/fingerprint | sí (otro DTB/overlay) |

Reparto por categoría: PAS/remoteproc 7, audio 13, cpufreq/DCVS/memlat 11,
IOMMU/dma-heaps 7, plataforma/SPMI-ADC/misc 18, MMI touch/sensores/fingerprint 10,
identidad de placa 1, UFS PHY 1. De los 68, 23 sí existen en algún fichero del
árbol 6.1 (otra placa/overlay, p. ej. `blair-mtp.dts` o `holi-audio-overlay.dtsi`)
y 45 no existen en ninguna fuente disponible.

### 3.3 Nota sobre `live-compatibles.txt`

El fichero de 279 líneas se generó recorriendo `/proc/device-tree` y **omite 9
compatibles** que sí están en `fdt-live.dtb` (288): `qcom,adreno-gpu-a619-holi`,
`qcom,adreno-smmu`, `qcom,blair`, `qcom,csiphy`, `qcom,moto`, `qcom,mpm`,
`qcom,msm-vidc-ar50lt`, `qcom,msm-vidc-blair` y `qcom,mtp`. Los relevantes para
el port son los dos de vidc y `qcom,moto`/`qcom,mtp` (identidad de placa). Con el
binario completo, los que faltan en el DT de placa son **73** (los 68 + los dos
de vidc + `qcom,moto` + `qcom,mtp` + `qcom,adreno-smmu`; `qcom,blair`, `qcom,mpm`,
`qcom,csiphy` y `qcom,adreno-gpu-a619-holi` sí están).

## 4. `of_match` de los drivers ya portados en 6.12 (`uni` @ `blair-fase1`)

Extraído con `grep -rn 'compatible = "qcom,.*blair' uni/drivers`: 16 entradas.

| `of_match` | Driver | Nodo en el DT de placa |
|---|---|:--:|
| `qcom,blair-bimc` | `drivers/interconnect/qcom/blair.c` | OK |
| `qcom,blair-system_noc` | idem | OK |
| `qcom,blair-config_noc` | idem | OK |
| `qcom,blair-clk_virt` | idem | OK |
| `qcom,blair-mmrt_virt` | idem | OK |
| `qcom,blair-mmnrt_virt` | idem | OK |
| `qcom,mpm-blair` | `drivers/irqchip/qcom-mpm.c` | OK |
| `qcom,blair-gcc` | `drivers/clk/qcom/gcc-blair.c` | OK |
| `qcom,blair-dispcc` | `drivers/clk/qcom/dispcc-blair.c` | OK |
| `qcom,blair-gpucc` | `drivers/clk/qcom/gpucc-blair.c` | OK |
| `qcom,blair-debugcc` | `drivers/clk/qcom/debugcc-blair.c` | OK |
| `qcom,blair-pinctrl` | `drivers/pinctrl/qcom/pinctrl-blair.c` | OK |
| `qcom,ufs-phy-qmp-v4-blair` | `drivers/phy/qualcomm/phy-qcom-ufs-qmp-v4-blair.c` | **MISS**: el DT 6.1 declara `qcom,ufs-phy-qmp-v4-yupik` (el driver yupik también existe en 6.12, así que el nodo ata, pero no con el PHY de blair) |
| `qcom,blair-adsp-pas` | `drivers/remoteproc/qcom_q6v5_pas.c` | **MISS**: no hay nodo remoteproc en el DT 6.1 |
| `qcom,blair-cdsp-pas` | idem | **MISS** |
| `qcom,blair-modem-pas` | idem | **MISS** |

**12/16 casan.** Los 4 que faltan son de dos nodos que el DT del teléfono sí tiene
y el árbol 6.1 no: UFS PHY (1 línea de fix) y PAS (3 nodos que hay que añadir).

## 5. Reproducir

```sh
cd blair-devicetrees
tools/build-dtb.sh
tools/compat-report.py --dtb out/blair-mtp.dtb \
    --dtb out/blair-moto-fogos-base.dtb \
    --dtb out/blair-moto-fogos-evt-merged.dtb \
    --kernel-tree ../uni
```
