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
  - 当前运行固件：`legacy-mesh-woeoff-dcf957a0`（基于 `r0-dcf957a0`，旧 `zte-meshd` 有线纳管，WOE off，含 `luci-app-prism`、LED 修复和无线灯常亮）
  - LAN：`192.168.1.1/24`
- 从猫：ZTE G1612（原厂固件，AP 模式，DHCP 关闭）
  - 5G 当前 `ch48 / 160MHz`，手机连接已恢复 WiFi6 HE160 2400Mbps
  - SSID：`xiaodu` / `xiaodu-5G`
- 编译环境：`dev2`（`192.168.1.18`，openEuler 22.03 LTS-SP4，2 vCPU / 7.2 GiB RAM / 5 GiB swap）
  - 源码：`/root/zwrt-build/ZWRT`

## 当前保留的两个固件包（2026-12-23）

其他测试包已清理，本机 `firmware-builds/` 目前只保留以下两个包：

### A. 当前主猫：WOE off 旧 meshd 有线纳管版

- `squashfs-sysupgrade.bin`：19,794,195 字节，sha256 `cfc09e4a2008e357bd98e8b8205894097d494f49f3d0963687b22823b94bfd0c`
- 基线：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
- 特点：旧 `zte-meshd` + `luci-app-zte-mesh`，支持网线回传纳管原厂 G1612；`zte_woe_en=0`；保留 `luci-app-prism`、本批 LED GPIO 修复、无线灯常亮；不含新 zmesh/prplmesh/EasyTier
- 本机目录：`firmware-builds/legacy-mesh-woeoff-dcf957a0/`

### B. WOE on 旧 meshd 有线纳管基础版

- `squashfs-sysupgrade.bin`：19,794,195 字节，sha256 `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318`
- 基线：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
- 特点：与 A 版的旧 `zte-meshd` 有线纳管、prism、LED 修复相同，仅 WOE 保持开启
- 本机目录：`firmware-builds/legacy-mesh-dcf957a0/`

两个保留包都包含本批 LED 修复（电源/无线 GPIO 互换、无线灯常亮）与 `luci-app-prism`。详细步骤见 [`legacy-mesh-build.md`](./legacy-mesh-build.md)。

**GitHub Release**：[`v2026.12.23-g7615v2-legacy-mesh`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.23-g7615v2-legacy-mesh)，已上传两个 `squashfs-sysupgrade.bin` 及对应 `sha256sums-*.txt`。仓库主分支不提交固件二进制。

### 实验包：`t3_ranged=0x77`（#323，当前主猫暂未刷入）

- 本机目录：`firmware-builds/legacy-mesh-woeoff-t3r77-dcf957a0/`
- `squashfs-sysupgrade.bin`：19,794,195 字节，sha256 `3c2ffe2523e66659f79517362bf017465158ca65740777c09975ccb02de6e3f5`
- 在 WOE off 旧 meshd 包基础上，为 `zte-fttrd` 增加 UCI 选项 `zte_fttr.global.t3_preranged` / `t3_ranged`，实验包默认均为 `0x77`；可运行时覆盖。
- 补丁见 [`g7615v2-t3-ranged-test.patch`](./g7615v2-t3-ranged-test.patch)，验证通过前不覆盖稳定包、不直接上传 Release。

## 当前修改

| 文件 / 包 | 修改 | 状态 |
| --- | --- | --- |
| `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-g7615v2.dts` | `led_power` 改为 `gpio1.6`，`led-wlan` 改为 `gpio1.13`；`led-wlan` 去掉 `phy0tpt`，改为 `default-on` 常亮 | 已进保留的两个固件包 |
| `target/linux/zte/image/boards/community/zte_g7615v2.mk` | 保留旧 `zte-meshd` + `luci-app-zte-mesh` 有线纳管配置 | 已进保留的两个固件包 |
| `.config` / `/etc/modules.d/mt7915e` | 两个包均启用 `CONFIG_PACKAGE_luci-app-prism=y` 且不加入 EasyTier；WOE off 包设置 `zte_woe_en=0`，基础版保持开启 | 已构建并运行验证 |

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

- 主猫是家庭生产网络，刷机前先备份配置；当前运行 `legacy-mesh-woeoff-dcf957a0`。
- `EasyTier` 不加入固件。
- 旧固件的 `/etc/init.d/ledswap` 只是临时运行时对调；标准 `sysupgrade` 不会保留它。
- 上游 `next` 已检查到 `e715f825e0`：仍无修复 #411/#414/#323 的提交；#323 当前只有 `t3_ranged=0x77` 的下一实验建议，暂不继续测试。
