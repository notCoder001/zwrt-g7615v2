# ZWRT G7615V2 定制固件记录

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) 的 **ZTE G7615V2 (ZX279133)** 定制固件修改、问题排查和编译进度，目标是实现网线回传纳管原厂 G1612 从猫、无缝漫游，以及针对本批硬件的 LED/无线修复。

> 仓库不含任何设备密码、SSH 私钥、固件镜像或原厂分区备份。

## 上游基线

- 上游仓库：[`fxfall/ZWRT`](https://github.com/fxfall/ZWRT)
- 跟踪分支：`next`
- 组件基点提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
- 提交时间：`2026-12-22 00:01:30 +0800`
- 提交标题：`zmesh: prevent 5G open WSC password leak and support split-band in TPDS (#386)`
- 同步方式：shallow clone 后 detached HEAD 停在该提交，本地定制以补丁形式叠加
- 旧 meshd 源码来源：`f3f64be1659b6ea7fbb8771d9f4ba053ed55b116`（2026-12-19，上游迁移到 zmesh 前）

## 当前环境

- 主网关：ZTE G7615V2（ZX279133）
  - 当前运行固件：ZWRT 25.12-SNAPSHOT `r0-c0cdf5d`（内核 7.3.9）
  - LAN：`192.168.1.1/24`
- 从猫：ZTE G1612（原厂固件，AP 模式，DHCP 关闭）
  - SSID：`xiaodu` / `xiaodu-5G`
- 编译环境：`dev2`（`192.168.1.18`，openEuler 22.03 LTS-SP4，2 vCPU / 7.2 GiB RAM / 5 GiB swap）
  - 源码：`/root/zwrt-build/ZWRT`

## 两个固件版本（2026-12-22）

### A. 新 zmesh 版（默认，11:43 构建）

- `squashfs-sysupgrade.bin`：23,204,114 字节，sha256 `24fc9c8bac074e73c2ebf1014a0a323a280f4b9471b7d625e17a56ee6dded189`
- `initramfs.itb`：21,868,872 字节，sha256 `3e9e83c757d08d74b7b750b815c1022604e542809582bfcfc871e0c42f99fe15`
- 包数量：299；包含 `luci-app-prism`、`luci-app-zmesh`、`zmeshd`、`zmeshd-ir`、`zmesh-ctl`、`prplmesh`、`prplmesh-helper`；无 EasyTier
- 用途：验证新 zmesh 页面、被动有线 AP 展示；**不支持旧式原厂 G1612 网线纳管**
- dev2 保留目录：`/root/zwrt-build/output-new-zmesh-dcf957a0/`

### B. 旧 meshd 有线纳管版（13:19 构建）

- `squashfs-sysupgrade.bin`：19,794,195 字节，sha256 `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318`
- `initramfs.itb`：18,895,748 字节，sha256 `b34005da76857293bc7905f59aa4e3b4e25b7e3fdd96812cf26c51af6ae558d5`
- 包数量：295；包含 `zte-meshd 3.0.0-r18`、`luci-app-zte-mesh 3.0.0-r11`、`luci-app-prism`、`zte-fttrd`、`luci-app-zte-fttr`；不含新 zmesh/prplmesh/zmesh-agent/EasyTier
- 用途：恢复「Mesh 组网」页面与旧版原厂 G1612 网线回传纳管
- dev2 保留目录：`/root/zwrt-build/output-legacy-mesh-dcf957a0/`

两个版本都包含本批 LED 修复（电源/无线 GPIO 互换、无线灯常亮）与 `luci-app-prism`。详细步骤见 [`legacy-mesh-build.md`](./legacy-mesh-build.md)。

## 当前修改

| 文件 / 包 | 修改 | 状态 |
| --- | --- | --- |
| `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-g7615v2.dts` | `led_power` 改为 `gpio1.6`，`led-wlan` 改为 `gpio1.13`；`led-wlan` 去掉 `phy0tpt`，改为 `default-on` 常亮 | 已进两版固件 |
| `target/linux/zte/image/boards/community/zte_g7615v2.mk` | 新 zmesh 版：追加 `luci-app-zmesh`；旧 meshd 版：恢复 `zte-meshd` + `luci-app-zte-mesh` 并移除新 zmesh/prplmesh | 已进对应固件 |
| `.config` | 两版均启用 `CONFIG_PACKAGE_luci-app-prism=y`；旧 meshd 版启用旧 Mesh 包并禁用新 zmesh/prplmesh | 已构建验证 |

## 仓库内容

- [`PROGRESS.md`](./PROGRESS.md)：按日期记录的问题、实验和编译进度
- [`build-dev2.md`](./build-dev2.md)：dev2 构建环境、关键配置和命令
- [`legacy-mesh-build.md`](./legacy-mesh-build.md)：旧 `zte-meshd` 有线纳管版详细记录与产物校验和
- [`g7615v2-current-changes.patch`](./g7615v2-current-changes.patch)：新 zmesh 版修改补丁
- [`g7615v2-legacy-mesh-changes.patch`](./g7615v2-legacy-mesh-changes.patch)：旧 meshd 版 DTS/mk 修改补丁（旧包目录从 `f3f64be` 恢复）
- [`issue-323-g7615v2-field-data.md`](./issue-323-g7615v2-field-data.md)：issue #323 光路/OMCI 实测数据记录
- [`issue-411-5g-160mhz-tx-failure.md`](./issue-411-5g-160mhz-tx-failure.md)：issue #411 160MHz 下行失效记录
- [`ferroos4-ui-migration-notes.md`](./ferroos4-ui-migration-notes.md)：FerroOS 4 页面设计借鉴/移植评估

## 相关 Issue

- #323：G7615V2 PON/FTTR 原厂数据与光纤互联问题
- #359：G7615V2 有线回传纳管 G1612（旧版 `r0-f3f64be` 验证）
- #411：5G 160MHz 下行失效
- #414：本批 G7615V2 电源/无线 LED GPIO 互换

## 注意

- 主猫是家庭生产网络，刷机前先备份配置；当前主猫仍运行旧固件。
- `EasyTier` 不加入固件。
- 旧固件的 `/etc/init.d/ledswap` 只是临时运行时对调；标准 `sysupgrade` 不会保留它。
