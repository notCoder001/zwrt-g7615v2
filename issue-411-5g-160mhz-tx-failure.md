# [Bug][G7615V2][next 15f21c4] 5G 160MHz 下行失效：特定手机（SKY-AL00）关联/上行正常，但 AP→手机方向全部失败

已提交：https://github.com/fxfall/ZWRT/issues/411 （2026-12-21，账号 notCoder001）

## 环境

- 设备：ZXHN G7615V2（`zte,g7615v2`，ZX279133 + MT7916 2x2），由原厂固件刷入 ZWRT
- 固件：ZWRT 25.12-SNAPSHOT `r0-15f21c4`（Nattsu39/ZWRT-builder `all-20261216-0421-15f21c4`），kernel 7.3.9，hostapd v2.12-devel
  - 升级到 `r0-c0cdf5d`（ZWRT-builder `all-20261220-1826-c0cdf5d6`，upstream `c0cdf5d6`，kernel build 2026-12-20 16:36）后同样复现：HE160 下 ping 0/8 丢包，tx failed 25 且增长，tx bitrate 仍停在 `216.1 MBit/s 160MHz HE-MCS 0 HE-NSS 3`（rx 1361 Mbps 160MHz 正常）；HE80 正常
  - 注：截至发帖，`next` 最新为 `53628340`（含 `44bd6145`、`b9a5e72c` 等），该版本尚未复测
- Wi-Fi 驱动：mt7915e / mt76（`WM Firmware Version Build Time: 20240823172741`），eeprom 从 mtd3 caldata 提取（`/tmp/zte-wlan/mt7916_eeprom.bin`）
- 模块参数：`zte_woe_en=Y`、`npu wifi_d15_en=Y`、`npu wifi_wmm_qos=Y`、`npu woe_tx_desc_mode=1`
  - dmesg：`mt7915e 0001:01:00.0: mt7915e ZTE WOE 0-CPU offload armed (bar0=..., band0=1[1024..3071], band1=1[4096..8191], reorder=1)`
- 5G 配置：`channel=36`、`country=CN`、`htmode=HE160`（center1 5250）、`encryption=psk2`；`zte_mesh.global`：`mlo_enable=1`、`woe_offload=1`、`band_steer=0`、`smart_connect=0`、`ieee80211r/k/v=1`、`wifi5_compat=0`
- 复现终端：SKY-AL00（Android，MAC `b2:7d:b8:54:a8:e4`，信号 -53 ~ -62 dBm）
- 同射频对照终端：iPhone（随机 MAC 160MHz，正常）、XiaoAi 音箱（80MHz，正常）、BBK-S7（80MHz，正常）

## 现象

160MHz 下，这台手机能正常完成认证/关联/WPA 四次握手，DHCP 拿到地址，AP 侧邻居表显示 REACHABLE，但 **AP→手机 下行完全不通**：

- 主猫 `ping -c 10 192.168.1.217`：0 收包，100% 丢包（连测多轮 0/8、0/12）
- `iw dev phy1-ap0 station get b2:7d:b8:54:a8:e4`：
  - `tx failed` / `tx retries` 持续飙升（约 12 分钟涨到 99771 / 99732）
  - `tx bitrate: 216.1 MBit/s 160MHz HE-MCS 0 HE-NSS 3 HE-GI 0 HE-DCM 0`（长期卡 MCS0；其中 `HE-NSS 3` 也高于 MT7916 的 2x2，疑似速率上报异常）
  - `rx bitrate: 1729.6 MBit/s 160MHz HE-MCS 8 HE-NSS 2`（手机→AP 方向 160MHz 速率正常）
  - `rx packets` 极少（千级），`tx packets` 巨大（百万级）
- 手机侧表现：显示已连接 Wi-Fi，但无网络、无法上网

同一时刻同射频其它终端正常（iPhone 在 160MHz 下 tx 2161.3 MBit/s HE-MCS 10 HE-NSS 2、tx failed 仅 23）；2.4G 正常。

补充：刷机前原厂固件在 160MHz 下该手机一直正常（用户反馈，无原厂侧抓包数据）。

## 对照实验（每项均 `uci commit wireless` + `/sbin/wifi reload`，等手机重连后观测）

| # | 5G 配置 | 手机结果 |
|---|---------|----------|
| 1 | `HE160` 默认 | 失败：ping 0/10 全丢；tx failed 99771/99732；tx 216.1 HE-MCS 0 HE-NSS 3 |
| 2 | `HE160` + `wireless.radio1.he_mu_beamformer='0'` | 失败：ping 0/12；tx failed 62→64；tx 216.1 HE-MCS 0 HE-NSS 3 |
| 3 | `VHT160`（11ac 160MHz，删除 `he_mu_beamformer`） | 失败：ping 0/12；tx failed 6→20；tx 掉到 `117.0 MBit/s VHT-MCS 0 160MHz VHT-NSS 2`；rx 仍 1733.3 VHT-MCS 9 160MHz |
| 4 | `HE80` | 正常：ping 4/4、10/10 通；tx 1200.9 MBit/s HE-MCS 11 HE-NSS 2；tx failed 6 |

要点：**只要 AP 工作在 160MHz，无论 HE160 还是 VHT160，该手机收不到任何来自 AP 的下行包；而它上传（手机→AP）在 160MHz 下速率正常。** 80MHz 下一切正常。当前已回落到 HE80 使用。

## 复现步骤

1. `uci set wireless.radio1.htmode='HE160'; uci commit wireless; /sbin/wifi reload`
2. 让 SKY-AL00 连上 `xiaodu-5G`（`iw dev phy1-ap0 info` 确认 width 160MHz）
3. 主猫 `ping <手机IP>` → 100% 丢包；`iw dev phy1-ap0 station dump` 看该 STA 的 `tx failed` 持续增长、`tx bitrate` 停在 `216.1 MBit/s 160MHz HE-MCS 0 HE-NSS 3`

## 猜测/排查线索

- 只影响 160MHz，且只在 AP→STA 方向；与 `he_mu_beamformer` 无关；HE 和 VHT 都复现，像是 160MHz 下 TX 发送路径参数问题（MT7915e WOE/硬件卸载对 160MHz 的 TX 描述符或速率处理，或 mt76 在 160MHz 下给该 STA 选的 rate 异常，`HE-NSS 3` 看起来不对劲）
- 同设备 issue #190 讨论过 MT7916 WOE 卸载（上下行同时工作）；本机当前 `zte_woe_en=Y`，但没在运行时关 WOE 做对照（不确定该模块参数是否支持热切）
- 想要：160MHz 下该手机下行可用；或确认是否存在可关闭 WOE / 限制 160MHz NSS 的临时 workaround