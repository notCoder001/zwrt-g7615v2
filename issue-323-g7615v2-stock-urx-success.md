# 回复草稿：#323 G7615V2 + 原厂 G1612 下行光纤已测试成功

## G7615V2 + 原厂 G1612 下行光纤：已定位并验证成功

按照前面 `t3_ranged=0x77` 的思路继续查，问题已经定位并修好了，反馈一下完整过程和结论。

### 环境

- 主光猫：G7615V2（ZX279133），ZWRT 25.12-SNAPSHOT `r0-dcf957a0`（Linux 7.3.10），基线 `dcf957a0`
- 从光猫：原厂 G1612，SN `413031307781B2F8`（MAC `a0:10:77:81:b2:f8`），下行光纤直连，无分光器/衰减器
- 前置条件：已应用 PR #275 的 V2 15 字 SerDes 表（`0x06004c=0x62002200`），并启用 `t3_preranged=0x77`、`t3_ranged=0x77`
- 在这个基线上，G1612 可以正常 `O3 -> O4 -> O5 ONLINE`，但紧接着仍然 `OMCI timeout in phase 1 step 0`，重试后 offline 循环

### O5 稳态现象

O5 稳态下采样发现只有 `0x030283` 计数值在增长（增量约等于 F），其余计数基本不动；拔掉下行光纤后 `0x030283` 完全停涨，`0x030401` 仍自由增长。判断是“有光输入但稳态定界/接收窗口不对”，加长 T3 前导无效。

### 根因：V2 native 分支写的 URX 参数不是原厂值

反译原厂 `xpondrvARM32.bin` 后，G7615V2 的 GPON 路径是 `g_miniolt_pontype == 49` + FPP `Get_Chip_Name() == 2`（日志 `GFGHR`）。原厂通过 FPP 寄存器描述表写 URX，寄存器映射为 `0x030000 + (raw_base - 0xc0000) / 4`。

原厂 pontype49 / FPP 路径的顺序和真值：

1. 读改写 `0x03004a`（xgpon_sel）：`sel |= (1<<11) | (1<<10)`（置 `oversampling_sel`、`gpon_sym_sel`）
2. 写 `0x030224`（wincfg）= `0x3f173019`
3. 写 `0x030290`（opt_rstcfg）= `0x000d0034`
4. 写 `0x030291`（bcdr_hard_rstcfg）= `0x0000142f`
5. 写 `0x030225`（ponrst）= `0x142ca637`（FPP 路径；若是 XPP/chip_name=1 则为 `0x142ca737`）
6. 读改写 `0x030251`（pon_201）：`pon201 |= (1<<18)`（bwmap_gran=2 时置 `urx2urc_sym_mode_sel`）
7. `0x030292` 原厂该路径不写（描述符默认 `0x000012a6`；旧 oversampled 表里的 `0x00001430` 不要写）

而我们原来 `zx201_urx_apply_rate()` 的 native 分支写的是旧值：

- `0x030224 = 0x2f29ffff`
- `0x030225 = 0x90228300`

并且没有设置 `0x03004a[11:10]`、`0x030290`、`0x030291`、`0x030251[18]`。V2 原厂并不使用这组旧值。

### 修改

按上面的原厂顺序和值，在 `zx201_urx_apply_rate()` 的 `!ctx->urx_2x`（native 1.244G）分支里写 URX（核心逻辑）：

```c
sel |= (1U << 11) | (1U << 10);
write(xgpon_sel, sel);
write(wincfg, 0x3f173019);
write(opt_rstcfg, 0x000d0034);
write(bcdr_rstcfg, 0x0000142f);
write(ponrst, 0x142ca637);
pon201 |= (1U << 18);
write(pon_201, pon201);
```

### 验证结果

- 启动日志：`upstream RX 1.244G native (serdes=0x62002200), stock V2 GPON URX`
- O5 后立即 `provisioned over OMCI (uni=2 veip=1 tcont=0x8001)`
- `ubus call zte.fttr status`：`state: OMCI_SYNCED`、`online: true`、`online_count: 1`
- 连续在线约 22 分钟（uptime_s=1301）无 `OMCI timeout`、无 offline/retry 循环
- `0x0302a1=0x21ae`、`0x0302a2=0x1102`，上行分配计数增长正常（alloc≈2×ploam）
- 从猫管理地址 ping 约 0.95ms；FTTR 状态稳定在线

### 备注

- 回读时 `0x030225` 完全等于 `0x142ca637`；`0x030224` 回读为 `0x00173019`（`delwin_sym` 最高字节仍被硬件清零，其余字段生效）；`0x03004a`、`0x030290/291/251` 回读仍为原值/0，可能受该读回路径或硬件门控影响，但不影响 OMCI 正常上线。
- 对比上一版（仅 V2 SerDes + `t3_ranged=0x77`），唯一关键差异就是这组原厂 V2 URX 参数；改完后 OMCI phase 1 不再超时。
- 如果需要，我可以整理一份干净的 patch 发上来或提 PR。