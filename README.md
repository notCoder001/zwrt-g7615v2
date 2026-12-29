# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前唯一发布并运行的是下面这个固件包：使用光纤回传纳管原厂 G1612，并整合面板 LED 修复、Maofan 主题与 OMCI 自动恢复修复。

其中 G7615V2 下行光链路（ZX279201 mini-OLT → 原厂 G1612）的打通数据由本项目实测并提交到上游：我们从原厂 V2 驱动反推出 1.244G receiver / stock V2 URX 寄存器真值，在 G7615V2 + 原厂 G1612 上完成 OMCI 上线验证，参数已被上游 PR #496 采用并注明来源 `@notCoder001`。

## 最终固件包

**`v1.0`**（旧版 legacy mesh 固件线；历史发布标识为 `maofan-ledfix-20261225`）

- Release：[`v2026.12.25-g7615v2-maofan-ledfix`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.25-g7615v2-maofan-ledfix)
- 固件文件：`zwrt-zte_g7615v2-squashfs-sysupgrade-v1.0.bin`（历史已发布资产名为 `zwrt-g7615v2-legacy-mesh-woeon-t3r77-v2serdes-maofan-ledfix-20261225-squashfs-sysupgrade.bin`）
- 固件大小：19,958,035 字节
- 固件 SHA256：`a538577e9149ff021c0d547976a513706a627dfc1d357165fb0bec21599570c3`
- 内存引导文件：`zwrt-zte_g7615v2-initramfs-v1.0.itb`（历史已发布资产名为 `zwrt-zte-zx279133-zte_g7615v2-initramfs.itb`）
- 内存引导大小：19,039,880 字节
- 内存引导 SHA256：`5731dec46b234916b00f1236206958348690d2ba3f130bcdce2c6c22fba2b15a`
- 校验文件：`sha256sums-v1.0.txt`
- Manifest：`manifest-v1.0.txt`
- 系统版本：`ZWRT 25.12-SNAPSHOT r0-dcf957a0`

> 原厂新机首刷需同时使用 `initramfs.itb`（TFTP 内存启动、验证和备份）与 `squashfs-sysupgrade.bin`（正式写入 mtd6/mtd7）；`initramfs.itb` 不用于日常升级。

包含内容：

- 已验证稳定基线，`zte-fttrd` 使用 `1.0.0-r15`（包含静态 DBA BWmap 恢复与 stock V2 URX）；保留旧 `zte-meshd 3.0.0-r18` + `luci-app-zte-mesh 3.0.0-r11`
- 单从猫 **OMCI 自动 relock** 修复：O5 后 OMCI 连续超时 2 次时触发激光重锁（最多 3 次，带指数退避），无需手动重启 `zte-fttrd` 或给从猫断电（对应上游 PR #564 / 提交 `8eead689`）
- **G7615V2 面板 LED 修复**：电源/无线灯 GPIO 互换修复、`绿色:internet` 宽带灯、`绿色:fttr` 光下联灯（ZX279201 GPIO1，低电平点亮）、ZX279201 MFD GPIO 方向位修复；新增 `zte-pon-led`（光纤接入）、`zte-internet-led`（宽带）、`zte-wlan-led`（无线）运行时服务；WPS 配对灯由 `zte-meshd` 在按键/配对时驱动；复用旧 `green:pon` 配置自动迁移到 `green:internet`
- **Maofan 主题 1.3.3 适配**：PON 状态卡片兼容中兴 `pon` / `pon.1098`；修复 `pon.uc` 数据接口读取与 `snapshot.uc` 从猫客户端识别（通过 `zte.mesh status` 与 `client_alias` 补全频段/信号/备注）；看板连接数卡片改为“实时连接”，去掉 `/ 81,920` 与进度条；登录页壁纸默认“内置纯流体渐变”；移除 Bootstrap、BootstrapDark、BootstrapLight 三套自带主题；固件默认主题设为 Maofan；升级后自动刷新 LuCI 静态资源版本，避免浏览器缓存旧脚本
- `luci-app-prism 2.0.0-r20`（编译包仅保留上游默认模板，不包含个人订阅配置）
- `zte_woe_en=1`（WOE on + RX BA 256，上游默认能力）
- 旧 Mesh 页面与 FTTR 合并显示修复（`g7615v2-mesh-ui-fix.patch`）

## 上游提交与参考

| 项目 | 链接 / 提交 | 说明 |
| --- | --- | --- |
| 上游基线 | [`fxfall/ZWRT@dcf957a0`](https://github.com/fxfall/ZWRT/commit/dcf957a0) | 本固件基础版本 |
| Issue #414 | [`fxfall/ZWRT#414`](https://github.com/fxfall/ZWRT/issues/414) | G7615V2 DTS 灯位与 PCB 不符：电源/无线互换、WPS 双批次引脚、光接入/光下联缺失 |
| PR #583 | [`fxfall/ZWRT#583`](https://github.com/fxfall/ZWRT/pull/583) | 面板 LED 修复提交（`g7615v2: fix panel LED mapping and add runtime status LED services`）；PR 已关闭，上游仅 cherry-pick [`a42384d7a5`](https://github.com/fxfall/ZWRT/commit/a42384d7a5) 的 ZX279201 MFD GPIO 方向位修复与 DTS `led-fttr`，完整 LED 映射和运行时 LED 服务保留在本地源码分支 |
| PR #535 | [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)，提交 [`5b22dc72`](https://github.com/fxfall/ZWRT/commit/5b22dc72) | `zte-fttrd` 静态 DBA BWmap 卡死恢复；本固件 r15 基线已包含 |
| PR #564 | [`fxfall/ZWRT#564`](https://github.com/fxfall/ZWRT/pull/564)，提交 [`8eead689`](https://github.com/fxfall/ZWRT/commit/8eead689) | `zte-fttrd` 单从猫 OMCI 连续超时自动激光重锁；已移植到本固件 r15 |
| PR #558 | [`fxfall/ZWRT#558`](https://github.com/fxfall/ZWRT/pull/558)，提交 [`5260e917`](https://github.com/fxfall/ZWRT/commit/5260e917) | `zte-fttrd` MIB sync 为 0 时避免重复 provision 的参考修复 |
| PR #496 | [`fxfall/ZWRT#496`](https://github.com/fxfall/ZWRT/pull/496)，提交 [`d93574128d`](https://github.com/fxfall/ZWRT/commit/d93574128d)、[`48f5016fee`](https://github.com/fxfall/ZWRT/commit/48f5016fee) | G7615V2 下行 mini-OLT 1.244G FTTR receiver 打通；采用从原厂 V2 驱动提取并实测的接收端寄存器值|
| Issue #323 | [`fxfall/ZWRT#323`](https://github.com/fxfall/ZWRT/issues/323) | G7615V2 下行 mini-OLT / FTTR / OMCI 问题与验证记录；我 |
| 主题来源 | [`huladabang/luci-theme-maofan`](https://github.com/huladabang/luci-theme-maofan) | Maofan 主题 1.3.3；本固件对其做了中兴 PON 与 G7615V2 页面适配 |

## 开发仓库与 dev2 同步

`notCoder001/zwrt-g7615v2` 是完整开发仓库，老固件线使用 `v1.0` 分支（`v2.0` 为 zmesh 主线），Git 跟踪的文件和目录与 dev2 的 `/root/zwrt-build/ZWRT` 保持一致：

- 完整源码基于上游 `dcf957a0`，并包含本项目的全部本地定制改动
- 构建配置：`configs/g7615v2-maofan-ledfix-v1.0.config`
- 构建元数据：`configs/g7615v2-maofan-ledfix-v1.0.buildinfo`
- 已核对：dev2 构建产物与 Release 中的 sysupgrade 和 initramfs SHA256 完全一致
- 构建产物、`.config`、签名私钥等本地生成内容不进入 Git

日常开发直接同步到本仓库 `v1.0` 分支；`notCoder001/ZWRT` fork 只在向 `fxfall/ZWRT` 提交 PR 时创建临时分支使用。

## FTTR 组网实现

```text
上行宽带
   │
   ▼
ZTE G7615V2（主猫 / 下行 mini-OLT）
   ├── LAN / WiFi：192.168.1.1/24
   │
   └── 下行光纤（GPON，直连约 9.4m）
          │
          ▼
      原厂 ZTE G1612（ONU / 从猫，纯光纤回传）
          ├── 管理地址：由主猫链路/DHCP 分配
          ├── 5G：ch48 / 160MHz（HE160 / 11ax）
```

- 主猫只走下行光纤纳管 G1612，主猫与从猫之间通过 `fttr0` 桥接；
- `zte-fttrd` 使用 r15 基线，保留 `urx_profile=native`、`dba_mode=static`；ONU 完成 `O3 → O4 → O5 ONLINE` 后由 OMCI 完成 provision（`uni=2 veip=1 tcont=0x8001`），进入 `OMCI_SYNCED`。
- 保留旧 `zte-meshd` + `luci-app-zte-mesh`，将 1905 视图与 FTTR OMCI 视图按 SN/MAC 合并为同一个 G1612 节点；1905 负责 WiFi、信道与漫游同步，`backhaul_mode='wired'` 仅表示允许有线/光纤回程。

## 下行光链路打通（G7615V2 → G1612）

- 在 G7615V2 + 原厂 G1612（纯光纤直连约 9m，无分光器/衰减器）实测：
  - `O3 → O4 → O5 ONLINE`（EqD≈265188 bits）
  - 立即完成 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`
  - `ubus call zte.fttr status`：`OMCI_SYNCED`、`online=true`、`online_count=1`
- 实测数据提交在上游 issue #323（评论 `7977204957`）；上游 PR #496（vhu231）采用这组 1.244G receiver 参数，PR 描述注明 “receiver values come from @notCoder001”。后续 PR #535（静态 DBA BWmap 恢复）和 PR #564（单从猫 OMCI 超时自动激光重锁）继续解决长时间运行和重启后的链路恢复；当前固件 r15 基线保留这些结果并移植了 #564。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `OMCI_SYNCED`、`online=true`、`online_count=1`；单从猫 OMCI 超时自动 relock 已实测恢复 |
| 从猫管理 | 纯光纤经 `fttr0` 可达，主猫 ping 约 1ms |
| 主猫 5G | 5G 160MHz，协商 2400M |
| 从猫 5G | `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1` |
| 面板 LED | 电源、无线、光纤接入、宽带、光下联、WPS 配对逻辑均已按硬件路径验证 |

## 仓库说明

- 仓库只保留一个发布固件包（含内存引导文件、正式固件与对应校验文件），二进制仅通过 GitHub Release 提供，不提交到 Git。
- 构建完成后执行 `scripts/rename-firmware.sh v1.0`，会输出 `zwrt-zte_g7615v2-squashfs-sysupgrade-v1.0.bin` 与 `zwrt-zte_g7615v2-initramfs-v1.0.itb`，并在 `release-assets/` 生成发布用资产。
- 仓库是完整开发仓库，跟踪完整源码、`README.md` 与发布工作流；`PROGRESS.md`、`RELEASE_NOTES.md`、构建与排查记录等其他 Markdown 文件仅在本地保留与更新，不推送仓库。
- 设备密码、私钥、个人配置不进入仓库与固件镜像。

## 注意

- 主猫是家庭生产网络，刷机前请先备份配置。
