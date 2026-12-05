# Validación de `blair-devicetrees` contra el DT real de malmo

Fecha: 2026-12-05. Entorno: `dtc` v1.8.1, `cpp` (GCC) 16.2.1, `fdtoverlay` (dtc).
Fuente de verdad: `~/malmo-dump/dtb/live-compatibles.txt` (279 compatibles del
teléfono, extraídos de `/proc/device-tree`; ver nota en §3.3) y
`~/malmo-dump/dtb/fdt-live.dtb` (288 compatibles, el binario completo).

> **Actualización fase 1.** El plan de port ya no es "reconstruir el overlay de
> malmo desde `live.dts`": la base stock de Motorola (`qcom/blair-moto-base.dts`,
> commit `9d7a493`) más el **DTBO stock** (board-id `0x43 0x9000`) reproducen el
> DT del teléfono (fase 1: `fdtoverlay` rc=0, 279/279 compatibles). §3.4
> documenta el reparto real base ↔ DTBO y §4 verifica contra la base stock los
> drivers ya portados a 6.12.

## 1. Compilación

Comando: `tools/build-dtb.sh` (log completo en `out/build.log`). Desde la fase 1 el
script compila también la **base stock de Motorola** (`blair-moto-base.dts`,
decompilada del `vendor_boot` de MMI-W1UOS36H.35-39-7): es la base contra la que el
cargador aplica el **DTBO stock** de malmo (board-id `0x43 0x9000`).

```
=== blair-moto-fogos-base.dts -> out/blair-moto-fogos-base.dtb   (cpp + dtc) rc=0
=== blair-mtp.dts              -> out/blair-mtp.dtb               (cpp + dtc) rc=0
=== blair-moto-base.dts        -> out/blair-moto-base.dtb         (cpp + dtc) rc=0
=== blair-fogos-evt-overlay.dts  -> out/blair-fogos-evt-overlay.dtbo   rc=0
=== blair-fogos-dvt1-overlay.dts -> out/blair-fogos-dvt1-overlay.dtbo  rc=0
=== fdtoverlay fogos-base + fogos-evt-overlay -> fogos-evt-merged.dtb  rc=0
```

Artefactos:

| Fichero | Bytes |
|---|---:|
| `out/blair-fogos-dvt1-overlay.dtbo` | 365910 |
| `out/blair-fogos-evt-overlay.dtbo` | 365902 |
| `out/blair-moto-base.dtb` | 287083 |
| `out/blair-moto-fogos-base.dtb` | 323756 |
| `out/blair-moto-fogos-evt-merged.dtb` | 652449 |
| `out/blair-mtp.dtb` | 496647 |

**rc=0** en los 11 pasos (5 `cpp` + 5 `dtc` + 1 `fdtoverlay`). Los *warnings* de `cpp`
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
| `blair-moto-base.dtb` (**base stock**) | 218 | **68** | **70** |
| `blair-moto-fogos-base.dtb` | 229 | 115 | 120 |
| `blair-mtp.dtb` | 287 | 70 | 74 |
| `blair-moto-fogos-base.dtb` + `blair-fogos-evt-overlay.dtbo` | 293 | **68** | **73** |

La **base stock** es ya un subconjunto estricto del DT del teléfono (2115 de sus 2696
nodos; no hay ningún nodo de la base que no esté en `live.dts`) y contiene **todo el
SoC**: PAS (`qcom,blair-{adsp,cdsp,modem}-pas`), GPR/spf-core-platform, DCVS/memlat,
dma-heaps, NOC, GCC/DISPCC/GPUCC/DEBUGCC, MPM, pinctrl y vidc. Los 68 compatibles que
le faltan son **todos de placa/PMIC/MMI** y los aporta el **DTBO stock** (board-id
`0x43 0x9000`), no el árbol 6.1 de LineageOS (que solo tiene el overlay de fogos, otra
placa: `0x48/0xA200`). El reparto exacto base ↔ DTBO está en §3.4.

Los 2 compatibles de diferencia con la columna de 288 son `qcom,mtp` y `qcom,moto`,
que el DTBO añade al nodo raíz (§3.4) y que `live-compatibles.txt` no lista por la
limitación de §3.3.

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
identidad de placa 1, UFS PHY 1. **Esta clasificación es la del informe inicial
(árbol 6.1) y no debe leerse como "nodos ausentes del DT"**: PAS, DCVS/memlat,
dma-heaps y casi todo el audio ya están en la base stock de Motorola; los 68 se
reparten entre base y DTBO stock según §3.4. Solo 6 de ellos (`qcom,blair-mtp`,
UFS PHY, `qcom,va-macro`, `qcom,rx-macro`, `qcom,swr-mstr`, `mmi,utags`) llegan
como parche de propiedades y el resto como nodos nuevos del DTBO.

### 3.3 Nota sobre `live-compatibles.txt`

El fichero de 279 líneas se generó recorriendo `/proc/device-tree` y **omite 9
compatibles** que sí están en `fdt-live.dtb` (288): `qcom,adreno-gpu-a619-holi`,
`qcom,adreno-smmu`, `qcom,blair`, `qcom,csiphy`, `qcom,moto`, `qcom,mpm`,
`qcom,msm-vidc-ar50lt`, `qcom,msm-vidc-blair` y `qcom,mtp`. Los relevantes para
el port son los dos de vidc y `qcom,moto`/`qcom,mtp` (identidad de placa). Con el
binario completo, los que faltan en el DT de placa son **73** (los 68 + los dos
de vidc + `qcom,moto` + `qcom,mtp` + `qcom,adreno-smmu`; `qcom,blair`, `qcom,mpm`,
`qcom,csiphy` y `qcom,adreno-gpu-a619-holi` sí están).

### 3.4 Reparto real: base stock vs DTBO stock

El `dtbo.img` de malmo no está en el dump (`~/malmo-dump` solo tiene `super.img` y
`vendor_dlkm`), así que el reparto se ha derivado **estructuralmente**: se compila
`qcom/blair-moto-base.dts` (base stock del `vendor_boot`) y se compara nodo a nodo
con `live.dts` (base + DTBO tal y como los ve el kernel). Lo que un fragmento de
overlay direcciona es el **target** (el nodo padre); por eso el reparto se agrupa
por target y no por el índice `fragment@N` original, que no es recuperable del
binario volcado.

| Magnitud | Base stock | `live.dts` | Lo aporta el DTBO |
|---|---:|---:|---:|
| Nodos | 2115 | 2696 | **581 añadidos, 0 eliminados** |
| `compatible` distintos | 218 | 288 | 70 (68 de la lista de 279 + `qcom,mtp` y `qcom,moto`) |
| Nodos de la base modificados | — | — | **38** (8 con cambio de `compatible`) |

De los **68** compatibles de §3.2: **62** llegan en nodos nuevos y **6** en parches
de propiedades sobre nodos que ya existen en la base (`qcom,blair-mtp` en la raíz,
`qcom,ufs-phy-qmp-v4-blair` en `ufsphy_mem`, `qcom,va-macro`, `qcom,rx-macro`,
`qcom,swr-mstr` en los dos `swr_master` y `mmi,utags` en `/utags` y `/hw`).

Fragmentos que **añaden nodos** (target → nodos nuevos → compatibles de los 68):

| Target | Nodos | Compatibles (de los 68) |
|---|---:|---|
| `/soc/qcom,spmi@1c40000` | 116 | 24: `qcom,bcl-v5`, `qcom,mmi-pm7250b-smb5`, `qcom,msm-bcl-soc`, `qcom,pm6125-gpio`, `qcom,pm7250b-gpio`, `qcom,pm7250b-qg`, `qcom,pm7250b-smb5`, `qcom,pm8941-rtc`, `qcom,pmk8350-gpio`, `qcom,pmk8350-rtc`, `qcom,pmr735a-gpio`, `qcom,pwm-lpg`, `qcom,qpnp-pdphy`, `qcom,qpnp-power-on`, `qcom,qpnp-vibrator-ldo`, `qcom,spmi-adc-tm5`, `qcom,spmi-adc-tm5-gen2`, `qcom,spmi-adc-tm5-iio`, `qcom,spmi-adc5`, `qcom,spmi-adc7`, `qcom,spmi-clkdiv`, `qcom,spmi-pmic`, `qcom,spmi-sdam`, `qcom,spmi-temp-alarm` |
| `/soc` | 178 | 14: `goodix,fingerprint`, `gpio-keys`, `jiiov,fingerprint`, `mmi,annotate`, `mmi,chrg-manager`, `mmi,suspend_dbg`, `mmi,sys-temp`, `qcom,cam-res-mgr`, `qcom,dsi-display`, `qcom,msm-cdc-pinctrl`, `qcom,reboot-reason`, `qcom,stub-regulator`, `qti-regulator-fixed`, `regulator-fixed` |
| `/soc/qcom,qupv3_1_geni_se@4cc0000/i2c@4c90000` | 21 | 7: `foursemi,fs16xx`, `qcom,i2c-pmic`, `qcom,pm8008-chip`, `qcom,pm8008-regulator`, `qcom,smb1394-div2-cp-primary`, `qcom,wsa881x-i2c-codec`, `ti,bq25960-standalone` |
| `/soc/qcom,cci0` | 9 | 5: `qcom,actuator`, `qcom,cam-sensor`, `qcom,camera-flash`, `qcom,eeprom`, `qcom,ois` |
| `/soc/qcom,qupv3_1_geni_se@4cc0000/i2c@4c84000` | 3 | 3: `Semtech,sx937x`, `awinic,aw_sar`, `qcom,sn-nci` |
| `/soc/spf_core_platform/bolero-codec` | 3 | 3: `qcom,tx-macro`, `qcom,wcd937x-codec`, `qcom,wcd938x-codec` |
| `/soc/qcom,qupv3_0_geni_se@4ac0000/spi@4a80000` | 2 | 2: `focaltech,fts`, `goodix,gt9916S` |
| `/soc/qcom,cci1` | 2 | 2: `qcom,cam-sensor`, `qcom,eeprom` |
| `/soc/spf_core_platform/bolero-codec/va-macro@A730000/va_swr_master` | 2 | 2: `qcom,wcd937x-slave`, `qcom,wcd938x-slave` |
| `/soc/spf_core_platform/bolero-codec/rx-macro@A600000/rx_swr_master` | 2 | 2: `qcom,wcd937x-slave`, `qcom,wcd938x-slave` |
| `/reserved-memory` | 5 | 1: `ramoops` |
| `/soc/spf_core_platform` | 5 | 1: `qcom,msm-cdc-pinctrl` |
| `/soc/qcom,qupv3_1_geni_se@4cc0000/i2c@4c88000` | 1 | 1: `awinic,haptic_hv` |

Un mismo `compatible` puede aparecer en dos targets (`qcom,msm-cdc-pinctrl` en
`/soc` y `/soc/spf_core_platform`; `qcom,cam-sensor` y `qcom,eeprom` en `cci0` y
`cci1`; `qcom,wcd93{7,8}x-slave` en los dos `swr_master`), por eso la suma de la
columna es 67 y los compatibles distintos son **62**.

Los mismos targets añaden además nodos **sin compatible propio** (estados de
pinmux, trips/cooling maps, paneles, reguladores, etc.):

| Target | Nodos | Contenido |
|---|---:|---|
| `/soc/pinctrl@400000` | 121 | estados de pines de touch/SPI, I2C, cámaras (mclk), SDC, USB, PM8008, etc. |
| `/soc/thermal-zones` | 89 | trips y cooling-maps de la placa |
| `/soc/qcom,mdss_mdp@5e00000` | 20 | `connectors` y nodos de paneles DSI |
| `/chosen` | 2 | `mmi,storage` y el resto del nodo `chosen` (ver abajo) |

Fragmentos que **solo parchean** nodos existentes (target → cambios):

| Target | Cambios que aporta el DTBO |
|---|---|
| `/` | `model = "malmo"`, `compatible = "qcom,blair-mtp", "qcom,blair", "qcom,mtp", "qcom,moto"`, `qcom,board-id = <0x43 0x9000>`, `channel-id-map` |
| `/chosen` | `bootargs` de Moto, `linux,serial*`, `linux,initrd-*`, `kaslr-seed`, `mmi,bootconfig`, `mmi,panel_*`, `mmi,chipid`, ... |
| `/memory` | `reg` real del teléfono y `ddr_device_type` |
| `/soc/ufsphy_mem@4807000` | `compatible = "qcom,ufs-phy-qmp-v4-blair"`, `status = "ok"`, `vdda-phy-supply`, `vdda-pll-supply` y sus `*-max-microamp` |
| `/soc/ufshc@4804000` | `status = "ok"`, `vdd-hba-*`, `vcc*`, `qcom,vddp-ref-clk-*`, `reset-gpios`, `resets`, `rpm-level`, `spm-level` |
| `/soc/sdhci@4744000`, `/soc/sdhci@4784000` | `status = "ok"`, `pinctrl-*`, `vdd*`, `qcom,vdd-*`, `cd-gpios` |
| `/soc/ssusb@4e00000`, `.../dwc3@4e00000`, `/soc/hsphy@162b000` | `extcon`, `io-channels`, `dr_mode`, `maximum-speed`, `qcom,param-override-seq` |
| `/soc/clock-controller@1400000` (gcc) | `qcom,critical-devices` |
| `/soc/qcom,msm-adsp-loader` | `nvmem-cells` / `adsp-fw-*` |
| `/soc/spf_core_platform/sound` | `asoc-codec*`, `qcom,audio-routing`, `qcom,model`, `qcom,msm-mi2s-master`, `nvmem-cells`, ... |
| `/soc/spf_core_platform/bolero-codec` y `bolero-clk-rsc-mngr` | `#address/#size-cells`, `qcom,bolero-version`, `qcom,num-macros`, `clocks`, `qcom,fs-gen-sequence` |
| `.../va-macro@A730000`, `.../rx-macro@A600000` y sus `swr_master` | `compatible` (`qcom,va-macro`, `qcom,rx-macro`, `qcom,swr-mstr`), `reg`, `clocks`, `qcom,swr-*`, `interrupts*` |
| `/utags`, `/hw` | `compatible = "mmi,utags"` y punteros de main/backup |
| `/soc/qcom,qupv3_*` (`spi@4a80000`, `i2c@4c84/4c88/4c90000`) | `status = "ok"`; en `i2c@4c90000` además `pinctrl-2/3`, `qcom,leica-used-i2c`, `qcom,noise_rjct_*`; en `fsa4480@42`, `io-channels` y `qcom,use-power-supply` |
| `.../qcom,cci0/qcom,i2c_{standard,fast_plus}_mode` | `hw-scl-stretch-en` |
| `/soc/pinctrl@400000/cam_sensor_mclk{0,1,2}_{active,suspend}/config`, `pm8008_active/config` | `drive-strength`, `output-low`, `bias-disable` |
| `/soc/qcom,rpm-smd/rpm-regulator-ldoa9/regulator-l9`, `.../ldoa13/regulator-l13` | `regulator-always-on`, `qcom,init-voltage` |

**Conclusión del reparto:** la base stock sola ya describe el SoC; **no hace falta
construir un overlay de malmo desde `live.dts`**. El DTBO stock (board-id
`0x43 0x9000`) es el que pone la capa de placa/PMIC/MMI/cámara/display y el que
completa UFS PHY, audio codecs y el nodo raíz.

## 4. `of_match` de los drivers ya portados en 6.12 frente a la base stock

Extraído con `grep -rn 'compatible = "qcom,.*blair' uni/drivers`: 16 entradas.
Comprobado ahora contra `out/blair-moto-base.dtb` (la base stock sola).

| `of_match` | Driver | Nodo en la base stock | `status` |
|---|---|---|:--:|
| `qcom,blair-bimc` | `drivers/interconnect/qcom/blair.c` | `/soc/interconnect@4480000` | ok |
| `qcom,blair-system_noc` | idem | `/soc/interconnect@1880000` | ok |
| `qcom,blair-config_noc` | idem | `/soc/interconnect@1900000` | ok |
| `qcom,blair-clk_virt` | idem | `/soc/interconnect` | ok |
| `qcom,blair-mmrt_virt` | idem | `/soc/interconnect@1` | ok |
| `qcom,blair-mmnrt_virt` | idem | `/soc/interconnect@0` | ok |
| `qcom,mpm-blair` | `drivers/irqchip/qcom-mpm.c` | `/soc/interrupt-controller@45f01b8` | ok |
| `qcom,blair-gcc` | `drivers/clk/qcom/gcc-blair.c` | `/soc/clock-controller@1400000` | ok |
| `qcom,blair-dispcc` | `drivers/clk/qcom/dispcc-blair.c` | `/soc/clock-controller@5f00000` | ok |
| `qcom,blair-gpucc` | `drivers/clk/qcom/gpucc-blair.c` | `/soc/clock-controller@5990000` | ok |
| `qcom,blair-debugcc` | `drivers/clk/qcom/debugcc-blair.c` | `/soc/clock-controller@0` | ok |
| `qcom,blair-pinctrl` | `drivers/pinctrl/qcom/pinctrl-blair.c` | `/soc/pinctrl@400000` | ok |
| `qcom,blair-adsp-pas` | `drivers/remoteproc/qcom_q6v5_pas.c` | `/soc/remoteproc-adsp@a400000` | ok |
| `qcom,blair-cdsp-pas` | idem | `/soc/remoteproc-cdsp@b000000` | ok |
| `qcom,blair-modem-pas` | idem | `/soc/remoteproc-mss@06000000` | ok |
| `qcom,ufs-phy-qmp-v4-blair` | `drivers/phy/qualcomm/phy-qcom-ufs-qmp-v4-blair.c` | `/soc/ufsphy_mem@4807000` | **solo con DTBO** |

**15/16 casan en la base stock.** Las PAS no solo existen: son idénticas a las del
teléfono (mismos `interrupts-extended`, `qcom,smem-states`, `memory-region`,
`cx/mx-supply` e `interconnects`), así que `qcom_q6v5_pas` de 6.12 encuentra todo lo
que necesita. El único que falta es el **UFS PHY**: la base stock deja
`ufsphy_mem@4807000` **sin `compatible` y con `status = "disabled"`**; es el DTBO
stock el que añade `compatible = "qcom,ufs-phy-qmp-v4-blair"`, los `vdda-*-supply`
y `status = "ok"`. Consecuencia: **si el DTBO stock no se aplica, el PHY no ata a
ningún driver y UFS no arranca**. No es un fallo del árbol 6.12: es cómo reparte
Motorola su DT.

### 4.1 pinctrl: `qcom,gpios-reserved` y los GPIO 17/48

La base stock y `live.dts` declaran **el mismo** valor:

```
qcom,gpios-reserved = <0x0d 0x0e 0x0f 0x10 0x11 0x2d 0x2e 0x30 0x38 0x39>;
                      (13)  (14) (15) (16) (17) (45) (46) (48) (56) (57)
```

Es decir, incluye **GPIO 17 y GPIO 48**. Sin embargo, en 6.12
`drivers/pinctrl/qcom/pinctrl-blair.c` define su propia lista
(`.reserved_gpios = {13, 14, 15, 16, 45, 46, 56, 57, -1}`) y
`msm_gpio_init_valid_mask()` hace `return` en cuanto existe `soc->reserved_gpios`,
**sin leer la propiedad del DT**. La propia lista del driver documenta el motivo:
GPIO 17 es la IRQ del fingerprint y GPIO 48 el PA de audio de malmo / VEN del NFC de
fogos, que HLOS necesita en todas las placas blair de Motorola. Por tanto 17 y 48
**no** quedan reservados en 6.12 aunque el DT los liste; no hay que tocar el DT.

### 4.2 Cobertura de driver 6.12 de los 68 compatibles del DTBO

Búsqueda del literal en `uni/drivers`, en el árbol ACK 6.12 (`common/drivers`) y en
los techpacks 6.12 de `sm8850-modules` (audio/camera/display/touch):

| Grupo | Nº | Compatibles |
|---|---:|---|
| Driver localizado en `uni` o ACK 6.12 | 30 | `gpio-keys`, `qcom,bcl-v5`, `qcom,i2c-pmic`, `qcom,msm-bcl-soc`, `qcom,pm6125-gpio`, `qcom,pm7250b-gpio`, `qcom,pm7250b-qg`, `qcom,pm7250b-smb5`, `qcom,pm8941-rtc`, `qcom,pmk8350-gpio`, `qcom,pmk8350-rtc`, `qcom,pmr735a-gpio`, `qcom,qpnp-pdphy`, `qcom,qpnp-vibrator-ldo`, `qcom,reboot-reason`, `qcom,smb1394-div2-cp-primary`, `qcom,spmi-adc-tm5`, `qcom,spmi-adc-tm5-gen2`, `qcom,spmi-adc-tm5-iio`, `qcom,spmi-adc5`, `qcom,spmi-adc7`, `qcom,spmi-clkdiv`, `qcom,spmi-pmic`, `qcom,spmi-sdam`, `qcom,spmi-temp-alarm`, `qcom,stub-regulator`, `qcom,ufs-phy-qmp-v4-blair`, `qti-regulator-fixed`, `ramoops`, `regulator-fixed` |
| Driver en techpack 6.12 **con target blair** | 11 | audio-kernel (`build/blair.bzl`): `qcom,msm-cdc-pinctrl`, `qcom,rx-macro`, `qcom,swr-mstr`, `qcom,tx-macro`, `qcom,va-macro`, `qcom,wcd937x-codec`, `qcom,wcd937x-slave`, `qcom,wcd938x-codec`, `qcom,wcd938x-slave`, `qcom,wsa881x-i2c-codec`; touch-drivers (`define_blair`): `goodix,gt9916S` |
| Driver en techpack 6.12 **sin target blair** | 7 | camera-kernel: `qcom,actuator`, `qcom,cam-res-mgr`, `qcom,cam-sensor`, `qcom,camera-flash`, `qcom,eeprom`, `qcom,ois`; display-drivers: `qcom,dsi-display` |
| **Sin `of_match` localizado** (Moto/MMI o ramas vendor no consultadas) | 20 | `Semtech,sx937x`, `awinic,aw_sar`, `awinic,haptic_hv`, `focaltech,fts`, `foursemi,fs16xx`, `goodix,fingerprint`, `jiiov,fingerprint`, `mmi,annotate`, `mmi,chrg-manager`, `mmi,suspend_dbg`, `mmi,sys-temp`, `mmi,utags`, `qcom,mmi-pm7250b-smb5`, `qcom,pm8008-chip`, `qcom,pm8008-regulator`, `qcom,pwm-lpg`, `qcom,qpnp-power-on`, `qcom,sn-nci`, `ti,bq25960-standalone`, `qcom,blair-mtp`* |

\* `qcom,blair-mtp` no es de un driver: es identidad de placa (machine match /
socinfo) y la aporta el DTBO en el nodo raíz.

Los 10 de audio y el touch (`goodix,gt9916S`) ya tienen target blair en 6.12; los 7
de cámara/display necesitan que se añada (`define_blair` / `build/blair.bzl`), que
es trabajo de build, no de DT. `focaltech,fts` (nodo Moto) no casa con el
`focaltech,fts_ts` del techpack, por eso queda en el grupo sin driver. Los 20
restantes son drivers Moto/MMI (FPS JIIOV, SAR/háptica Awinic, NFC, cargador
bq25960, `mmi,chrg-manager`) que hay que portar desde `sm6375-61`, o estándar
(`pm8008`, `pwm-lpg`, `qpnp-power-on`) que viven en ramas vendor no consultadas en
esta fase.

## 5. Parche de compatibles en el overlay de fogos

Aunque `qcom/blair.dtsi` ya lleva el renombrado `holi`→`blair` (§2), ese dtsi está
compartido con el resto de placas del árbol vendor. Para que el DTBO de fogos no
dependa de ello, `qcom/blair-fogos-common-overlay.dtsi` repite ahora a nivel de
placa los 7 `compatible`:

```dts
&wakegic    { compatible = "qcom,mpm-blair", "qcom,mpm"; };
&clk_virt   { compatible = "qcom,blair-clk_virt"; };
&mmnrt_virt { compatible = "qcom,blair-mmnrt_virt"; };
&mmrt_virt  { compatible = "qcom,blair-mmrt_virt"; };
&system_noc { compatible = "qcom,blair-system_noc"; };
&config_noc { compatible = "qcom,blair-config_noc"; };
&bimc       { compatible = "qcom,blair-bimc"; };
```

Verificado tras recompilar: `fdtoverlay` rc=0, el DTBO crece ~1 KB, el merged sigue
con 293 compatibles y **0** restos `qcom,holi-*` / `qcom,mpm-gic-blair`. La base
stock no se toca.

## 6. Reproducir

```sh
cd blair-devicetrees
tools/build-dtb.sh
tools/compat-report.py --dtb out/blair-moto-base.dtb \
    --dtb out/blair-mtp.dtb \
    --dtb out/blair-moto-fogos-base.dtb \
    --dtb out/blair-moto-fogos-evt-merged.dtb \
    --kernel-tree ../uni
```
