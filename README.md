# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前包含已发布的 `v1.0`（legacy mesh 固件线）与 `v1.1`（发布标签 `latest`），均使用光纤回传纳管原厂 G1612，并整合面板 LED 修复、Maofan 主题与 OMCI 自动恢复修复。


## 固件包

**`v1.1`**（发布标签 `latest`）

- Release：[`latest`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/latest)

- 固件文件：`zwrt-zte_g7615v2-squashfs-sysupgrade-v1.1.bin`
- 固件大小：20,029,715 字节
- 固件 SHA256：`00ec0e4b3bc615b43b25788b90ee25f20a69a727cedee7e8f203243b02a2fbc7`
- 内存引导文件：`zwrt-zte_g7615v2-initramfs-v1.1.itb`
- 内存引导大小：19,106,300 字节
- 内存引导 SHA256：`5f34977b77b7d81bbdc9ee7331359160c826201e3df443a4439030dae77f781a`
- 校验文件：`sha256sums-v1.1.txt`
- Manifest：`manifest-v1.1.txt`
- 系统版本：`ZWRT 25.12-SNAPSHOT r0-7e6d9f13`

`v1.1` 在 `v1.0` 基础上新增/调整：

- **启用 IPTV 专网**：编译并内置 `luci-app-zte-iptv 2.0.0-r15`、`luci-i18n-zte-iptv-zh-cn`、`zte-iptv-msd 1.0.0-r6`、`zte-iptv-omcproxy 1.0.0-r5`（IPTV 源码沿用基线 `dcf957a0` 原版，未修改代码）
- **首页无线网络频宽显示实际值**：无线卡片继续读取 `iwinfo` 的运行态 `htmode`

**`v1.0`**（旧版 legacy mesh 固件线，已发布）

- Release：[`v1.0.0`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v1.0.0)
- 固件文件：`zwrt-zte_g7615v2-squashfs-sysupgrade-v1.0.bin`
- 固件大小：19,958,035 字节
- 固件 SHA256：`181a06326d4818c9e7c035e0b90633915001fe98e6d2fd4723c009b995830632`
- 内存引导文件：`zwrt-zte_g7615v2-initramfs-v1.0.itb`
- 内存引导大小：19,040,636 字节
- 内存引导 SHA256：`d1ebab94e79cf5a8535c71fded76b96be7cd7565e231e28d94dbf947afe4c9e0`
- 校验文件：`sha256sums-v1.0.txt`
- Manifest：`manifest-v1.0.txt`
- 系统版本：`ZWRT 25.12-SNAPSHOT r0-28d7d168`

> 原厂新机首刷需同时使用 `initramfs.itb`（TFTP 内存启动、验证和备份）与 `squashfs-sysupgrade.bin`（正式写入 mtd6/mtd7）；`initramfs.itb` 不用于日常升级。

包含内容：

- 已验证稳定基线，`zte-fttrd` 使用 `1.0.0-r15`（包含静态 DBA BWmap 恢复与 stock V2 URX）；保留旧 `zte-meshd 3.0.0-r18` + `luci-app-zte-mesh 3.0.0-r11`
- 单从猫 **OMCI 自动 relock** 修复：O5 后 OMCI 连续超时 2 次时触发激光重锁（最多 3 次，带指数退避），无需手动重启 `zte-fttrd` 或给从猫断电（对应上游 PR #564 / 提交 `8eead689`）
- **G7615V2 面板 LED 修复**：电源/无线灯 GPIO 互换修复、`绿色:internet` 宽带灯、`绿色:fttr` 光下联灯（ZX279201 GPIO1，低电平点亮）、ZX279201 MFD GPIO 方向位修复；新增 `zte-pon-led`（光纤接入）、`zte-internet-led`（宽带）、`zte-wlan-led`（无线）运行时服务；WPS 配对灯由 `zte-meshd` 在按键/配对时驱动；复用旧 `green:pon` 配置自动迁移到 `green:internet`
- **Maofan 主题 1.3.3 适配**：PON 状态卡片兼容中兴 `pon` / `pon.1098`；修复 `pon.uc` 数据接口读取与 `snapshot.uc` 从猫客户端识别（通过 `zte.mesh status` 与 `client_alias` 补全频段/信号/备注）；看板连接数卡片改为“实时连接”；登录页壁纸默认“内置纯流体渐变”；移除 Bootstrap、BootstrapDark、BootstrapLight 三套自带主题；固件默认主题设为 Maofan
- `luci-app-prism 2.0.0-r20`
- 旧 Mesh 页面与 FTTR 合并显示修复
- **主题设备显示修复**：
  - 首页在线设备与 Mesh 组网“在线终端”统一使用 `zte.mesh status` 数据源，数量一致；本地无线/邻居表仅补充 IP、名称、频段与信号
  - 设备备注名解析统一：Maofan 设备备注 > Mesh 客户端别名 > Mesh 主机名 > 静态绑定名/租约名 > host hint（去除 `.lan` 后缀）> MAC
  - 修复 Wi-Fi 设备接入方式误显示为“有线”：兼容 MLO 及 2.4G/5G/6G 不同 band 格式，无线客户端正确显示 `Wi-Fi · 频段` / `Wi-Fi · MLO`
  - 实时连接监控“全部终端”只统计局域网客户端，不再把公网/未知远端端点计为设备；设备芯片与连接列表显示备注名
  - 关系图左侧仅显示局域网设备与“路由器自身”，不再出现公网 IP；WAN/PPPoE/接口公网地址流量归入“路由器自身”
  - 默认关闭版本更新提示（`update_check=0`、`update_url=''`，首次启动用 uci-defaults 强制关闭）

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

- `zte-fttrd` 使用 r15 基线，保留 `urx_profile=native`、`dba_mode=static`；ONU 完成 `O3 → O4 → O5 ONLINE` 后由 OMCI 完成 provision（`uni=2 veip=1 tcont=0x8001`），进入 `OMCI_SYNCED`。
- 保留旧 `zte-meshd` + `luci-app-zte-mesh`，将 1905 视图与 FTTR OMCI 视图按 SN/MAC 合并为同一个点；1905 负责 WiFi、信道与漫游同步，`backhaul_mode='wired'` 仅表示允许有线/光纤回程。

## 下行光链路打通（G7615V2 → G1612）

- 在 G7615V2 + 原厂 G1612（纯光纤直连约 9m，无分光器/衰减器）实测：
  - `O3 → O4 → O5 ONLINE`（EqD≈265188 bits）
  - 立即完成 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`
  - `ubus call zte.fttr status`：`OMCI_SYNCED`、`online=true`、`online_count=1`

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `OMCI_SYNCED`、`online=true`、`online_count=1`；单从猫 OMCI 超时自动 relock 已实测恢复 |
| 从猫管理 | 纯光纤经 `fttr0` 可达，主猫 ping 约 1ms |
| 主猫 5G | 5G 160MHz，协商 2400M |
| 从猫 5G | `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1` |
| 面板 LED | 电源、无线、光纤接入、宽带、光下联、WPS 配对逻辑均已按硬件路径验证 |

## 注意

- 主猫是家庭生产网络，刷机前请先备份配置。
