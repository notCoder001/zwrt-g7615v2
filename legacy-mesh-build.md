# 旧 zte-meshd 有线纳管版固件记录

## 目的

新 `zmesh` 没有原厂 G1612 的旧式有线纳管入口，只支持 OpenWrt/QWRT 零注入、AiMesh 零注入和被动有线 AP 展示。为恢复「G7615V2 通过网线纳管原厂 G1612、统一 Wi-Fi 与漫游」的能力，额外编译本旧 `meshd` 版本（实际包名 `zte-meshd` / `luci-app-zte-mesh`）。

## 基线

- 上游仓库：`fxfall/ZWRT`
- 分支：`next`
- 基点提交：`dcf957a0c4ac58f89c193d1875f49a79512166b2`（2026-12-22 00:01:30 +0800）
- 旧组网包来源提交：`f3f64be1659b6ea7fbb8771d9f4ba053ed55b116`（2026-12-19，迁移前最后一版，issue #359 已验证该方案有线纳管 G1612）

## 修改内容

1. 从 `f3f64be1659b6ea7fbb8771d9f4ba053ed55b116` 恢复上游在 `f9fbf5f1c5` 迁移时删除的两个包目录：

```sh
git fetch --depth 1 origin f3f64be1659b6ea7fbb8771d9f4ba053ed55b116
git checkout f3f64be1659b6ea7fbb8771d9f4ba053ed55b116 -- package/zte/zte-meshd package/zte/luci-app-zte-mesh
```

恢复后新增：
- `zte-meshd 3.0.0-r18`
- `luci-app-zte-mesh 3.0.0-r11`（LuCI 菜单「Mesh 组网」）

2. 修改 `target/linux/zte/image/boards/community/zte_g7615v2.mk`：

```diff
-	luci-app-zmesh \
-	$(ZTE_WIFI_MESH_PACKAGES)
+	zte-meshd \
+	luci-app-zte-mesh
```

3. `.config` 调整：

- 启用：`CONFIG_PACKAGE_luci-app-prism=y`、`CONFIG_PACKAGE_zte-meshd=y`、`CONFIG_PACKAGE_luci-app-zte-mesh=y`
- 禁用/移除：`luci-app-zmesh`、`zmeshd`、`zmeshd-ir`、`zmesh-ctl`、`luci-i18n-zmesh-*`、`prplmesh`、`prplmesh-helper`、`zmesh-agent`
- 不加入 EasyTier

4. 保留本批 LED 修复：

- `led_power`：`gpio1.13` -> `gpio1.6`
- `led-wlan`：`gpio1.6` -> `gpio1.13`，移除 `phy0tpt`，改为 `default-on` / `default-state = "on"` 常亮

5. 未修改 `package/zte/zte-pon-tools/files/12-zte-pon-mac`；迁移后的脚本在无 `zmesh` 时会回退检查旧 `zte_mesh` 配置，兼容旧包。

## 构建

- 后台会话：`screen -dmS ztelegacy`
- 日志：`/tmp/build_legacy.log`
- 退出码文件：`/tmp/build_legacy.rc`（`0`）
- 完成时间：`2026-12-22 13:19 +0800`
- 构建配置备份：`/root/zwrt-build/config-new-zmesh-dcf957a0.bak`（新 zmesh 版配置）

## 最终产物

dev2 保留目录：`/root/zwrt-build/output-legacy-mesh-dcf957a0/`

| 文件 | 大小（字节） | sha256 |
| --- | ---: | --- |
| `zwrt-zte-zx279133-zte_g7615v2-squashfs-sysupgrade.bin` | 19,794,195 | `45b11c80c5649c76a9ac0582c732f5b7952753fa8bc173e51d08cf1b10120318` |
| `zwrt-zte-zx279133-zte_g7615v2-initramfs.itb` | 18,895,748 | `b34005da76857293bc7905f59aa4e3b4e25b7e3fdd96812cf26c51af6ae558d5` |
| `zwrt-zte-zx279133-zte_g7615v2.manifest` | 8,727 | `6fa84ec6c1267a021bc69aec357c0e40244eee77bcfe1ec24f807806bd5b57fb` |

## 核验结果

- `sha256sum -c sha256sums` 全部 `OK`。
- manifest 共 295 个包，包含：
  - `luci-app-prism 2.0.0-r20`
  - `zte-meshd 3.0.0-r18`
  - `luci-app-zte-mesh 3.0.0-r11`
  - `zte-fttrd 1.0.0-r15`
  - `luci-app-zte-fttr 1.0.0-r6`
- manifest 不包含：`luci-app-zmesh`、`zmeshd`、`zmeshd-ir`、`zmesh-ctl`、`prplmesh`、`prplmesh-helper`、`zmesh-agent`、`easytier`。
- rootfs 中存在 `usr/share/luci/menu.d/luci-app-zte-mesh.json`（标题「Mesh 组网」）和 `etc/init.d/zte-meshd`，不存在 `luci-app-zmesh.json`。
- 编译后 DTB 中 `led-power` 为 `gpios = <0x15 0x06 0x01>`（gpio1.6）、`default-state = "on"`；`led-wlan` 沿用同批 DTS 修改为 gpio1.13 + `default-on`。

## 与「新 zmesh 版」的对比

| 项目 | 新 zmesh 版（11:43） | 旧 meshd 版（13:19，本版） |
| --- | --- | --- |
| Mesh 控制器 | `zmeshd` + `zmeshd-ir` + `luci-app-zmesh` | `zte-meshd` + `luci-app-zte-mesh` |
| 其他组网包 | `prplmesh` + `prplmesh-helper` | 无 |
| Luci 页面 | 「Mesh Network」+「FTTR 全光组网」 | 「Mesh 组网」+「FTTR 全光组网」 |
| 原厂 G1612 有线纳管 | 不支持旧式有线纳管；仅零注入/被动展示 | 支持，恢复旧 `zte-meshd` 行为 |
| 包数量 | 299 | 295 |
| sysupgrade 大小 | 23,204,114 字节 | 19,794,195 字节 |

## WOE off 变体（当前主猫运行）

- 在旧 `zte-meshd` 有线纳管版基础上关闭 WOE（`zte_woe_en=0`），保留 `luci-app-prism`、DTS LED GPIO 修复和无线灯常亮，不加入 EasyTier。
- `zwrt-zte-zx279133-zte_g7615v2-squashfs-sysupgrade.bin`：19,794,195 字节，sha256 `cfc09e4a2008e357bd98e8b8205894097d494f49f3d0963687b22823b94bfd0c`。
- 本机目录：`firmware-builds/legacy-mesh-woeoff-dcf957a0/`；当前主猫运行此包，原厂 G1612 从猫保持 `ch48/160MHz`，手机连接从猫已恢复 WiFi6 HE160 2400Mbps。

## 注意

- 两个版本不要同时安装/启用两套 Mesh 控制器；旧 meshd 版已完全移除新 zmesh/prplmesh，专用于验证网线纳管原厂 G1612。
- 当前 dev2 工作树处于「旧 meshd 版」状态；要回到新 zmesh 版重编，可用 `/root/zwrt-build/config-new-zmesh-dcf957a0.bak` 恢复 `.config`、恢复 `zte_g7615v2.mk` 的 `luci-app-zmesh` + `$(ZTE_WIFI_MESH_PACKAGES)`，并移除恢复的两个旧包目录。
