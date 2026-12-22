# FerroOS 4 页面设计移植记录（G7615V2 / ZWRT 主线）

日期：2026-12-22

## 结论

**只借鉴 FerroOS 4 的页面设计，底层继续使用我们自己的 ZWRT 主线。**

- 不改内核、驱动、分区和启动链；
- 不引入 FerroOS 的 Rust 后端 `ferro-apid`；
- 不替换现有的 `zmesh` / `zmeshd`、`zte-fttrd`、LuCI 和 `rpcd`/`ubus`；
- 把 FerroOS 的视觉层做成 ZWRT 里的一个可选工作台/页面入口，数据通过适配层接现有接口。

## 参考项目

- 上游仓库：<https://github.com/Heroicus/ZWRT-G100S-17N3>
- 当前版本：FerroOS（铁核）v4.2.1，基于 OpenWrt 25.12.6 / Linux 7.3.10
- 抖音介绍（FerroOS 4.0 发布）：<https://www.iesdouyin.com/share/video/7721411826643461032>

FerroOS 前身为 ZWRT G100 系列，目前官方只发布：

- G100S-17N3 / G100P-17N3（512M）
- G100P-17N3（256M）
- G100P-17N6

G7615V2 虽然同为 ZX279133，但 Wi-Fi 是 MT7916（Wi-Fi 6）、网口/分区/外设与 G100 系列不同，**不能直接刷 FerroOS 固件**。

## FerroOS 前端结构

- 前端包：`package/zte/ferro-web`
- 形态：零依赖 ES2022 静态前端，安装到 `/www/ferro`
- 入口：`http://<管理IP>/` 跳转 `/ferro/`
- 数据接口：前端调用 `/api/...`，原本由 Rust 后端 `ferro-apid` 提供
- 不是 LuCI 主题，不能直接整包拷贝后自动工作

重点参考页面/组件：

- 首页总览：系统状态、流量图表、物理端口面板
- 无线：Wi-Fi 状态、射频设置、FTTR、Mesh 组网
- Mesh 页面：多级 SVG 拓扑、有线/光纤/无线回程分色、节点和终端列表
- 风格：浅色卡片工作台、状态色、图标和紧凑布局

底层数据来源继续使用我们主线已有的：

- `luci.zmesh` / zmesh ubus 接口（Mesh 节点、拓扑、客户端）
- `iwinfo` / hostapd（无线状态）
- `ubus` / `rpcd`（系统、网络接口、客户端）
- `zte.fttr` / `zte-fttrd`（FTTR、光口状态）

## 实施路线

### 阶段一：静态页面原型

先不碰正在编译的固件，用 mock 数据做静态页面：

1. Mesh 拓扑页
   - 多级树状 SVG 画布
   - 有线 / 光纤 / 无线回程用不同颜色连线
   - 节点显示名称、角色、在线状态、回程类型、速率
   - 右侧/下方显示节点挂载终端，支持“拓扑图 / 节点列表”切换
2. 首页总览
   - 设备基础信息
   - 网络接口/端口状态
   - 无线和 Mesh 摘要

### 阶段二：适配现有主线接口

增加轻量适配层（`rpcd`/`ucode` 或本地静态页 + 小型 HTTP 适配），把现有 `ubus`/`luci.zmesh` 数据转成页面需要的数据结构：

- 不修改 `zmeshd` 核心协议逻辑；
- 不要求 FerroOS 的 `/api/wireless/mesh` 原样存在；
- 先把 Mesh 拓扑和总览的数据接通，再扩其他页面。

### 阶段三：实机验证与入口集成

1. 等 dev2 的 G7615V2 定制固件编译完成（已加入 `luci-app-zmesh`，DTS 已交换电源/无线 LED）；
2. 先刷机验证 zmesh 网线回传纳管原厂 G1612；
3. 再把页面作为可选入口挂进固件，例如 `/ferro-ui/` 或单独工作台入口；
4. 根据 G7615V2 实际硬件隐藏/替换不适用项：
   - G100 的 Wi-Fi 7 MLO/MRU 等 Wi-Fi 7 专属项不显示或标注不支持；
   - G7615V2 的 MT7916 Wi-Fi 6、FXS、端口和 FTTR 状态按实际接口显示；
   - 写操作只调用 ZWRT 已有接口，不照搬 FerroOS 的硬件写入逻辑。

## 原则

- 先保证 ZWRT 主线稳定，再做页面；
- 页面只是展示和交互层，失败不影响 LuCI/SSH 管理；
- 不引入 FerroOS 整套固件和 `ferro-apid`；
- 不改内核、驱动、zmesh 协议和 FTTR 底层来迁就页面；
- 所有页面操作必须映射到我们现有、已验证的 ubus/rpcd/UCI 接口。

## 关联记录

- G7615V2 实测与 issue #323：`zte-onu/ZWRT-issue-323-G7615V2实测数据.md`
- 上游 issue #323：<https://github.com/fxfall/ZWRT/issues/323>
- 上游 issue #359（ZTE 有线回传纳管 G1612）：<https://github.com/fxfall/ZWRT/issues/359>
- 160MHz 问题记录：`zte-onu/ZWRT-issue-5G160MHz-下行失效.md`