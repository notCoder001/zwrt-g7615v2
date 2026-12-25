# ZWRT G7615V2 定制固件

本仓库记录基于 [`fxfall/ZWRT`](https://github.com/fxfall/ZWRT) `next`（`dcf957a0` 基线）的 **ZTE G7615V2（ZX279133）** 定制固件成果。当前唯一发布并运行的是下面这个固件包：使用光纤回传纳管原厂 G1612，并整合面板 LED 修复、Maofan 主题与 OMCI 自动恢复修复。

## 最终固件包

**`maofan-ledfix-20261225`**

- Release：[`v2026.12.25-g7615v2-maofan-ledfix`](https://github.com/notCoder001/zwrt-g7615v2/releases/tag/v2026.12.25-g7615v2-maofan-ledfix)
- 固件文件：`zwrt-g7615v2-legacy-mesh-woeon-t3r77-v2serdes-maofan-ledfix-20261225-squashfs-sysupgrade.bin`
- 大小：19,958,035 字节
- SHA256：`a538577e9149ff021c0d547976a513706a627dfc1d357165fb0bec21599570c3`
- 校验文件：`sha256sums-maofan-ledfix-20261225.txt`
- Manifest：`manifest-maofan-ledfix-20261225.txt`
- 系统版本：`ZWRT 25.12-SNAPSHOT r0-dcf957a0`

包含内容：

- 基于回退后的已验证稳定基线，`zte-fttrd` 使用 `1.0.0-r15`（包含静态 DBA BWmap 恢复与 stock V2 URX），避免上游 FTTR 更新后从猫链路不稳定的问题；保留旧 `zte-meshd 3.0.0-r18` + `luci-app-zte-mesh 3.0.0-r11`（从 `f3f64be` 恢复）
- 移植单从猫 **OMCI 自动 relock** 修复：O5 后 OMCI 连续超时 2 次时触发激光重锁（最多 3 次，带指数退避），无需手动重启 `zte-fttrd` 或给从猫断电（对应上游 PR #564 / 提交 `8eead689`）
- **G7615V2 面板 LED 修复**：电源/无线灯 GPIO 互换修复、`绿色:internet` 宽带灯、`绿色:fttr` 光下联灯（ZX279201 GPIO1，低电平点亮）、ZX279201 MFD GPIO 方向位修复；新增 `zte-pon-led`（光纤接入）、`zte-internet-led`（宽带）、`zte-wlan-led`（无线）运行时服务；WPS 配对灯由 `zte-meshd` 在按键/配对时驱动；复用旧 `green:pon` 配置自动迁移到 `green:internet`
- **Maofan 主题 1.3.3 适配**：PON 状态卡片兼容中兴 `pon` / `pon.1098`；修复 `pon.uc` 数据接口读取与 `snapshot.uc` 从猫客户端识别（通过 `zte.mesh status` 与 `client_alias` 补全频段/信号/备注）；看板连接数卡片改为“实时连接”，去掉 `/ 81,920` 与进度条；删除页脚主题版本与设置卡片左侧 GitHub/版本/检查更新/赞赏入口，设置卡片只保留“取消/保存并应用”；登录页壁纸默认“内置纯流体渐变”；移除 Bootstrap、BootstrapDark、BootstrapLight 三套自带主题；固件默认主题设为 Maofan；升级后自动刷新 LuCI 静态资源版本，避免浏览器缓存旧脚本
- `luci-app-prism 2.0.0-r20`（编译包仅保留上游默认模板，不包含个人订阅配置）
- `zte_woe_en=1`、`zte_woe_rx_ba128=0`（WOE on + RX BA 256）
- 旧 Mesh 页面与 FTTR 合并显示修复（`g7615v2-mesh-ui-fix.patch`）
- 不包含 EasyTier

## 上游提交与参考

| 项目 | 链接 / 提交 | 说明 |
| --- | --- | --- |
| 上游基线 | [`fxfall/ZWRT@dcf957a0`](https://github.com/fxfall/ZWRT/commit/dcf957a0) | 本固件基础版本 |
| Issue #414 | [`fxfall/ZWRT#414`](https://github.com/fxfall/ZWRT/issues/414) | G7615V2 DTS 灯位与 PCB 不符：电源/无线互换、WPS 双批次引脚、光接入/光下联缺失 |
| PR #583 | [`fxfall/ZWRT#583`](https://github.com/fxfall/ZWRT/pull/583)，提交 [`8738e6e7`](https://github.com/fxfall/ZWRT/pull/583/commits/8738e6e7) | 我们的面板 LED 修复提交（`g7615v2: fix panel LED mapping and add runtime status LED services`） |
| PR #535 | [`fxfall/ZWRT#535`](https://github.com/fxfall/ZWRT/pull/535)，提交 [`5b22dc72`](https://github.com/fxfall/ZWRT/commit/5b22dc72) | `zte-fttrd` 静态 DBA BWmap 卡死恢复；本固件 r15 基线已包含 |
| PR #564 | [`fxfall/ZWRT#564`](https://github.com/fxfall/ZWRT/pull/564)，提交 [`8eead689`](https://github.com/fxfall/ZWRT/commit/8eead689) | `zte-fttrd` 单从猫 OMCI 连续超时自动激光重锁；已移植到本固件 r15 |
| PR #558 | [`fxfall/ZWRT#558`](https://github.com/fxfall/ZWRT/pull/558)，提交 [`5260e917`](https://github.com/fxfall/ZWRT/commit/5260e917) | `zte-fttrd` MIB sync 为 0 时避免重复 provision 的参考修复 |
| Issue #323 | [`fxfall/ZWRT#323`](https://github.com/fxfall/ZWRT/issues/323) | G7615V2 下行 mini-OLT / FTTR / OMCI 问题与验证记录 |
| 主题来源 | [`huladabang/luci-theme-maofan`](https://github.com/huladabang/luci-theme-maofan) | Maofan 主题 1.3.3；本固件对其做了中兴 PON 与 G7615V2 页面适配 |

## FTTR 组网实现

```text
上行宽带
   │
   ▼
ZTE G7615V2（主猫 / 下行 mini-OLT）
   ├── LAN / WiFi：192.168.1.1/24
   │      SSID：xiaodu / xiaodu-5G
   │
   └── 下行光纤（GPON，直连约 9.4m）
          │
          ▼
      原厂 ZTE G1612（ONU / 从猫，纯光纤回传）
          ├── 管理地址：由主猫链路/DHCP 分配
          ├── 5G：ch48 / 160MHz（HE160 / 11ax）
          └── SSID：xiaodu / xiaodu-5G
```

- 主猫只走下行光纤纳管 G1612，主猫与从猫之间通过 `fttr0` 桥接；从猫只保留光纤，不插 LAN 网线。
- `zte-fttrd` 使用 r15 基线，保留 `urx_profile=native`、`dba_mode=static`；ONU 完成 `O3 → O4 → O5 ONLINE` 后由 OMCI 完成 provision（`uni=2 veip=1 tcont=0x8001`），进入 `OMCI_SYNCED`。
- 保留旧 `zte-meshd` + `luci-app-zte-mesh`，将 1905 视图与 FTTR OMCI 视图按 SN/MAC 合并为同一个 G1612 节点；1905 负责 WiFi、信道与漫游同步，`backhaul_mode='wired'` 仅表示允许有线/光纤回程。

## 运行效果

| 项目 | 验证结果 |
| --- | --- |
| FTTR 状态 | `OMCI_SYNCED`、`online=true`、`online_count=1`；单从猫 OMCI 超时自动 relock 已实测恢复 |
| 从猫管理 | 纯光纤经 `fttr0` 可达，主猫 ping 约 1ms |
| 主猫 5G | 5G 160MHz，协商 2400M |
| 从猫 5G | `BandWidth=160MHz`、`Channel=48`、`Standard=ax`、`11axMode=1` |
| 无线速率 | WOE on + RX BA 256 实测约 1200M（接近宽带极限）；WOE off 约 500M |
| 面板 LED | 电源、无线、光纤接入、宽带、光下联、WPS 配对逻辑均已按硬件路径验证 |

## 仓库说明

- 仓库只保留一个发布固件及对应校验文件，二进制仅通过 GitHub Release 提供，不提交到 Git。
- 仓库只跟踪 `README.md`、发布工作流与补丁文件；`PROGRESS.md`、`RELEASE_NOTES.md`、构建与排查记录等其他 Markdown 文件仅在 dev2（192.168.1.18）本地保留与更新，不推送仓库。
- 设备密码、私钥、个人配置不进入仓库与固件镜像。

## 注意

- 主猫是家庭生产网络，刷机前请先备份配置。
- 从猫同时接光纤和 LAN 网线会产生环路；纯光纤组网时请拔掉从猫网线。
- 从猫管理地址以主猫实际 DHCP/链路分配为准，不要写死旧地址。
- WPS 存在 `gpio0.5` / `gpio0.6` 两批硬件差异，具体引脚以对应批次硬件为准。