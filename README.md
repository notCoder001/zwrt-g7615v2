# ZWRT G7615V2 定制固件记录

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) 的 **ZTE G7615V2 (ZX279133)** 定制固件修改、问题排查和编译进度，目标是实现网线回传纳管原厂 G1612 从猫、无缝漫游，以及针对本批硬件的 LED/无线修复。

> 仓库不含任何设备密码、SSH 私钥、固件镜像或原厂分区备份。

## 上游基线

- 上游仓库：[`fxfall/ZWRT`](https://github.com/fxfall/ZWRT)
- 跟踪分支：`next`
- 组件基点提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`
- 提交时间：`2026-12-22 00:01:30 +0800`
- 提交标题：`zmesh: prevent 5G open WSC password leak and support split-band in TPDS (#386)`
- 同步方式：shallow clone 后 detached HEAD 停在该提交，本地定制以补丁形式叠加；后续上游 `next` 更新时 rebase/重新应用补丁

## 当前环境

- 主网关：ZTE G7615V2（ZX279133）
  - 当前运行固件：ZWRT 25.12-SNAPSHOT `r0-c0cdf5d`（`all-20261220-1826-c0cdf5d6`，内核 7.3.9）
  - LAN：`192.168.1.1/24`
- 从猫：ZTE G1612（原厂固件，AP 模式，DHCP 关闭）
  - SSID：`xiaodu` / `xiaodu-5G`
  - 通过主猫 FTTR/网线回传接入
- 编译环境：`dev2`（局域网 `192.168.1.18`，openEuler 22.03 LTS-SP4，x86_64，2 vCPU / 7.2 GiB RAM / 5 GiB swap）
  - 源码：`/root/zwrt-build/ZWRT`
  - 基线提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`

## 当前修改

| 文件 | 修改 | 状态 |
| --- | --- | --- |
| `target/linux/zte/files/arch/arm64/boot/dts/zte/zx279133-zte-g7615v2.dts` | 本批 G7615V2 的电源/无线 LED GPIO 互换：`led_power` 改为 `gpio1.6`，`led-wlan` 改为 `gpio1.13`；`led-wlan` 去掉 `phy0tpt`，改为 `default-on` / `default-state = "on"` 常亮 | 已写入 dev2 源码树（第二轮增量编译中） |
| `target/linux/zte/image/boards/community/zte_g7615v2.mk` | `DEVICE_PACKAGES` 追加 `luci-app-zmesh`，恢复新 zmesh 方案下的 Mesh 入口 | 已写入 dev2 源码树 |
| `.config` | 启用 `CONFIG_PACKAGE_luci-app-prism=y` | 已启用（第二轮增量编译中） |

当前已导出补丁见 [`g7615v2-current-changes.patch`](./g7615v2-current-changes.patch)。

## 进行中的工作

- 首轮全量 `make -j2` 已完成（2026-12-22 11:05），生成 23.1 MB `squashfs-sysupgrade.bin` 和 21.8 MB `initramfs.itb`。
- 第二轮增量重编正在后台 `screen` 会话 `zwrt2` 中运行：已启用 `luci-app-prism`，并已将 `led-wlan` 改为默认常亮。
- 完成后：
  1. 检查最终镜像包含 `luci-app-zmesh`、`luci-app-prism` 与 LED 修改；
  2. 对比官方/社区 G7615V2 manifest，确认关键包未缺；
  3. 刷机验证网线纳管 G1612、无缝漫游和 LED 表现。

## 仓库内容

- [`PROGRESS.md`](./PROGRESS.md)：按日期记录的问题、实验和编译进度
- [`build-dev2.md`](./build-dev2.md)：dev2 构建环境、关键配置和命令
- [`g7615v2-current-changes.patch`](./g7615v2-current-changes.patch)：当前 dev2 源码树的修改补丁
- [`issue-323-g7615v2-field-data.md`](./issue-323-g7615v2-field-data.md)：issue #323 光路/OMCI 实测数据记录
- [`issue-411-5g-160mhz-tx-failure.md`](./issue-411-5g-160mhz-tx-failure.md)：issue #411 160MHz 下行失效记录
- [`ferroos4-ui-migration-notes.md`](./ferroos4-ui-migration-notes.md)：FerroOS 4 页面设计借鉴/移植评估

## 相关 Issue

- #323：G7615V2 PON/FTTR 原厂数据与光纤互联问题
- #359：G7615V2 有线回传纳管 G1612（旧版 `r0-f3f64be` 验证）
- #411：5G 160MHz 下行失效
- #414：本批 G7615V2 电源/无线 LED GPIO 互换

## 注意

- 主猫是家庭生产网络，刷机和重启需提前安排；当前先保留旧固件运行，待新镜像验证后再刷入。
- `EasyTier` 已从本次构建需求中取消，不加入固件。
- 旧固件的 `/etc/init.d/ledswap` 只是临时运行时对调；标准 `sysupgrade` 不会保留它。