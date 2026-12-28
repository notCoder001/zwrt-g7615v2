# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`c5764c3e` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前开发与构建的是 `maofan-ledfix-20261228`：使用光纤回传纳管原厂 G1612，整合面板 LED 修复、Maofan 主题，并切换到上游 `zmesh` 组网栈。

## 当前固件构建（20261228）

- 构建配置：`configs/g7615v2-maofan-ledfix-20261228.config`
- 构建元数据：`configs/g7615v2-maofan-ledfix-20261228.buildinfo`
- 上游基线：`c5764c3e848919c5e3c1ffaf8b5f1630f5f5dc76`
- 构建源码：`d011a108`；固件内版本戳：`ZWRT 25.12-SNAPSHOT r0-2fa50ea1`
- 固件文件：`zwrt-zte-zx279133-zte_g7615v2-squashfs-sysupgrade.bin`
  - 大小：18,903,315 字节
  - SHA256：`e8330194bd429ef556fb4d4aa8e5968954aa35451674dbc2445d6871885f23f6`
- 内存引导文件：`zwrt-zte-zx279133-zte_g7615v2-initramfs.itb`
  - 大小：18,032,384 字节
  - SHA256：`30f5c96ee7cb2bd4aeca622d3d77e343f1d8d6c343deca99414d4310d8466497`
- Manifest：`zwrt-zte-zx279133-zte_g7615v2.manifest`

> 原厂新机首刷需同时使用 `initramfs.itb`（TFTP 内存启动、验证和备份）与 `squashfs-sysupgrade.bin`（正式写入 mtd6/mtd7）；`initramfs.itb` 不用于日常升级。
> 当前 20261228 构建尚未创建 GitHub Release；已有 Release 为上一版 `v2026.12.25-g7615v2-maofan-ledfix`（见“历史版本”）。

包含内容：

- **上游基线更新**：`zte-fttrd 1.0.0-r35`（静态 DBA BWmap 恢复、单从猫 OMCI 连续超时自动激光重锁等已随上游基线合入）、`luci-app-zte-fttr 1.0.0-r13`
- **G7615V2 面板 LED**：
  - 电源/无线灯按本机 BOM 互换映射：`power=gpio1.6`、`wlan=gpio1.13`
  - WPS 灯本地修复：`wps=gpio0.6`（上游参考值为 `gpio0.5`）
  - `zte-wlan-led` 服务：`green:wlan` 随无线开关/状态/流量亮灭闪；`green:wps` 在 `zmesh` 配对窗口开启期间快闪（按钮或网页开启均生效）；`98-zte-status-led` 负责启用
  - PON/LOS/宽带灯由上游 `zte-pon-tools` 驱动（`green:pon` / `red:los` / `green:net`），光下联灯 `green:fttr` 由 `zte-fttrd` 驱动（ZX279201 GPIO1，低电平点亮），PWM 灯 `led-pon` 由 `kmod-leds-pwm` 支持
- **Mesh 栈切换到上游 zmesh**：`zmeshd 1.1.0-r30`、`zmesh-ctl`、`zmeshd-ir`、`luci-app-zmesh 1.1.0-r25`、`luci-i18n-zmesh-zh-cn`；启用 `CONFIG_ZMESH_BUILD_FULL`、`CONFIG_ZMESH_ENABLE_DLOPEN`、`CONFIG_ZMESH_ZTE_ROOMPON`。旧 `zte-meshd` / `luci-app-zte-mesh` 不再安装（源码仍留在树中，未删除）
- **Maofan 主题/应用 1.3.3**：`luci-theme-maofan`、`luci-app-maofan`、`maofan-data`、`maofan-stun 1.3.1`；默认主题为 Maofan（`99-zx279133-theme` 完成旧 Design/Bootstrap 迁移），固件不再包含 Bootstrap/Design 主题；`snapshot.uc` 客户端信息同步兼容 `zmesh`（读取 `luci.zmesh get_dashboard` 拓扑与 `zmesh.client` 备注）
- **Prism**：`luci-app-prism 2.0.0-r26`，编译包仅保留上游默认模板，不包含个人订阅配置；不再内置 `mihomo-zte` 内核（配置中已关闭，Prism 首次使用需从 GitHub 下载内核）
- **WOE/补丁**：`kmod-leds-pwm` 启用；mt76 `201-zte-mt7915-woe-rx-ba-cap.patch`、hostapd `931-zwrt-mask-he-twt-fullbw-ul-mu-test.patch`；`files/etc/modules.d/mt7915e` 已纳入 Git 跟踪，设置 `mt7915e zte_woe_en=1 zte_woe_rx_ba128=0`（WOE on + RX BA 256）
- **包裁剪**：移除 `tcpdump` / `libpcap` / `libstdcpp` / `openssl-util` / `luci-theme-design` / `mihomo-zte` / `luci-app-zte-oc` / `luci-app-zte-ops` / `luci-app-zte-ip6-mtu` / `zte-loopd` / `zte-iptv-epg-shanghai` 等未使用项

已知差异/注意：

- 电源/无线互换映射对所有 `g7615v2` 生效，仅对应本机 BOM；其他未互换批次会相反
- 旧 `package/zte/zte-meshd` 与 `package/zte/luci-app-zte-mesh` 源码仍保留在树中供参考，但未被固件构建选中
- `package/fxfall/mihomo-zte` 包定义仍保留在树中，当前构建配置未启用

## 历史版本（20261225 / 备份分支）

上一份固件源码保存在分支 `backup/pre-baseline-20261228`（远端 `origin` 同名分支）：

- `03317793`：上游 `dcf957a0` 基线快照
- `d1816d7c`：叠加本地 `maofan-ledfix-20261225` 修复（旧版 LED 服务、`zte-meshd` + `luci-app-zte-mesh`、Maofan 主题、20261225 配置）
- `dc9a7010`：额外的 `mihomo-zte` 内核打包提交（发布后追加；精确对应已发布 20261225 固件的源码为 `d1816d7c`）

已发布版本：

- Release：[`v2026.12.25-g7615v2-maofan-ledfix`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.25-g7615v2-maofan-ledfix)
- 固件：`zwrt-g7615v2-legacy-mesh-woeon-t3r77-v2serdes-maofan-ledfix-20261225-squashfs-sysupgrade.bin`，19,958,035 字节，SHA256 `a538577e9149ff021c0d547976a513706a627dfc1d357165fb0bec21599570c3`
- 内存引导：`zwrt-zte-zx279133-zte_g7615v2-initramfs.itb`，19,039,880 字节，SHA256 `5731dec46b234916b00f1236206958348690d2ba3f130bcdce2c6c22fba2b15a`
- 配置/元数据：`configs/g7615v2-maofan-ledfix-20261225.config`、`configs/g7615v2-maofan-ledfix-20261225.buildinfo`
- 系统版本：`ZWRT 25.12-SNAPSHOT r0-dcf957a0`

## 上游提交与参考

| 项目 | 链接 / 提交 | 说明 |
| --- | --- | --- |
| 上游基线 | [`fxfall/ZWRT@c5764c3e`](https://github.com/fxfall/ZWRT/commit/c5764c3e) | 当前 20261228 固件基础版本 |
| 上一版基线 | [`fxfall/ZWRT@dcf957a0`](https://github.com/fxfall/ZWRT/commit/dcf957a0) | 20261225 固件基础版本（backup 分支） |
| Issue #414 | [`fxfall/ZWRT#414`](https://github.com/fxfall/ZWRT/issues/414) | G7615V2 DTS 灯位与 PCB 不符：电源/无线互换、WPS 双批次引脚、光接入/光下联缺失 |
| PR #583 | [`fxfall/ZWRT#583`](https://github.com/fxfall/ZWRT/pull/583) | 面板 LED 修复提交；PR 已关闭，上游 cherry-pick `a42384d7a5` 的 ZX279201 MFD GPIO 方向位修复与 DTS `led-fttr`；本地保留 power/wlan 互换、WPS GPIO0.6 修复与 `zte-wlan-led` 服务 |
| PR #535 | [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)，提交 `5b22dc72` | `zte-fttrd` 静态 DBA BWmap 恢复；当前 `zte-fttrd 1.0.0-r35` 已包含 |
| PR #564 | [`fxfall/ZWRT#564`](https://github.com/fxfall/ZWRT/pull/564)，提交 `8eead689` | `zte-fttrd` 单从猫 OMCI 连续超时自动激光重锁；当前 `zte-fttrd 1.0.0-r35` 已包含 |
| PR #558 | [`fxfall/ZWRT#558`](https://github.com/fxfall/ZWRT/pull/558)，提交 `5260e917` | `zte-fttrd` MIB sync 为 0 时避免重复 provision 的参考修复 |
| PR #496 | [`fxfall/ZWRT#496`](https://github.com/fxfall/ZWRT/pull/496)，提交 `d93574128d`、`48f5016fee` | G7615V2 下行 mini-OLT 1.244G FTTR receiver 打通 |
| Issue #323 | [`fxfall/ZWRT#323`](https://github.com/fxfall/ZWRT/issues/323) | G7615V2 下行 mini-OLT / FTTR / OMCI 问题与验证记录 |
| 主题来源 | [`huladabang/luci-theme-maofan`](https://github.com/huladabang/luci-theme-maofan) | Maofan 主题 1.3.3；本固件对其做了中兴 PON 与 G7615V2 页面适配 |

## 开发仓库与分支

`notCoder001/zwrt-g7615v2` 是完整开发仓库，跟踪完整源码、`README.md`、配置、`files/etc/modules.d/mt7915e` 与发布工作流；构建产物、`.config`、签名私钥等本地生成内容不进入 Git：

- 远端 `origin`：`notCoder001/zwrt-g7615v2`；`upstream`：`fxfall/ZWRT`
- `main`：当前 20261228 开发线（基线 `c5764c3e`）
- `backup/pre-baseline-20261228`：上一版 20261225 固件源码（基线 `dcf957a0`）
- 当前构建配置/元数据：`configs/g7615v2-maofan-ledfix-20261228.config` / `configs/g7615v2-maofan-ledfix-20261228.buildinfo`
- `.config` 与 20261228 构建配置一致；构建产物 SHA256 已与 buildinfo 核对一致
- `.github/workflows/release.yml` 已更新为 20261228 的 tag、资产名与发布说明

日常开发直接同步本仓库 `main`；`notCoder001/ZWRT` fork 只在向 `fxfall/ZWRT` 提交 PR 时创建临时分支使用。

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
- `zte-fttrd 1.0.0-r35` 使用 `urx_profile=native`、`dba_mode=static`；ONU 完成 `O3 → O4 → O5 ONLINE` 后由 OMCI 完成 provision（`uni=2 veip=1 tcont=0x8001`），进入 `OMCI_SYNCED`；
- Mesh/纳管栈使用上游 `zmesh`（`zmeshd` + `luci-app-zmesh`，启用 `ZMESH_ZTE_ROOMPON`），旧 `zte-meshd` + `luci-app-zte-mesh` 已停用并从镜像移除。

## 下行光链路打通（G7615V2 → G1612）

- 在 G7615V2 + 原厂 G1612（纯光纤直连约 9m，无分光器/衰减器）实测：
  - `O3 → O4 → O5 ONLINE`（EqD≈265188 bits）
  - 立即完成 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`
  - `ubus call zte.fttr status`：`OMCI_SYNCED`、`online=true`、`online_count=1`
- 实测数据提交在上游 issue #323（评论 `7977204957`）；上游 PR #496 采用这组 1.244G receiver 参数；PR #535（静态 DBA BWmap 恢复）和 PR #564（单从猫 OMCI 超时自动激光重锁）已随上游基线进入当前 `zte-fttrd 1.0.0-r35`。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `OMCI_SYNCED`、`online=true`、`online_count=1`；单从猫 OMCI 超时自动 relock 已实测恢复 |
| 从猫管理 | 纯光纤经 `fttr0` 可达，主猫 ping 约 1ms |
| 主猫 5G | 5G 160MHz，协商 2400M |
| 从猫 5G | `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1` |
| 面板 LED | 电源、无线、PON/LOS、宽带、光下联按当前 DTS/服务映射；WPS 灯在 zmesh 配对期间快闪 |

## 仓库说明

- 仓库仅通过 GitHub Release 提供二进制资产，不提交固件二进制到 Git；仓库跟踪完整源码、`README.md`、`configs/` 与发布工作流；`PROGRESS.md`、`RELEASE_NOTES.md`、构建与排查记录等仅本地保留。
- `files/etc/modules.d/mt7915e` 通过 `.gitignore` 例外规则纳入版本控制，克隆仓库即可复现 WOE 运行参数。
- 设备密码、私钥、个人配置不进入仓库与固件镜像。

## 注意

- 主猫是家庭生产网络，刷机前请先备份配置。
