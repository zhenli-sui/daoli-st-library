# RAW_NOTES_R93 — 开源供料轮 R93（2026-11-25）

## 0. 一句话结论

本轮唯一有效产地是 **TwinCAT 库生态**：`fisothemes/FisoThemes-*` 四库（**238 个 ST 族源文件，全部 MIT 正文实测**）出料 **30 条**。PLCnext 生态本轮 **0 出料**（2 仓下载，0 个 ST）。任务书点名的两个仓 **均为 404 不存在**。

## 1. 通道实测（不假设，逐条 curl）

| 通道 | 结果 | 结论 |
|---|---|---|
| `raw.githubusercontent.com` | **http=000, 0 字节** | **不可达，第 3 轮复现瘫痪** |
| `api.github.com/repos/...` | http=200 | 可用，但吃 core 配额（60/h） |
| `api.github.com/search/code` | **http=401** | **匿名不可用，需 PAT**。遵守规则未使用任何 token |
| `api.github.com/search/repositories` | http=200 | 可用，10 次/分，**且免费返回 license.spdx_id** |
| `codeload.github.com/.../tar.gz/HEAD` | http=200 | **唯一零配额取件通道** |

→ 因 `search/code` 401，本轮按任务书授权改为 **`--repo` 定向 + codeload 整包**，并在报告注明「search/code 401，改定向」。

## 2. 任务书点名仓的存在性核验

| 仓 | 结果 |
|---|---|
| `Beckhoff/TC3-Library` | **http=404，不存在** |
| `Beckhoff/TC3-Lib` | **http=404，不存在** |
| `PHOENIXCONTACT/plcnext-community` | **http=404，不存在** |

→ 任务书给的示例仓名 **3 个全是虚构/已改名**。真 TwinCAT 库产地需经 `search/repositories` 检索发现（见 §3）。

## 3. 来源表

### 3.1 入队来源（全绿，4 仓）

| 仓 | spdx(API) | LICENSE 正文实测 | commit sha | ST 族文件 | 取件 | 出料 |
|---|---|---|---|---|---|---|
| `fisothemes/FisoThemes-Common-Library-for-TwinCAT` | MIT | **MIT** / Copyright (c) 2024 Goodwill Mzumala | `e90d62de245d5223f89e0beaac9ff6569c2231b8` | 150（119 TcPOU+28 TcDUT+3 GVL） | codeload 整包 2.1MB | **17** |
| `fisothemes/FisoThemes-Error-Library-for-TwinCAT` | MIT | **MIT** / Copyright (c) 2024 Goodwill Mzumala | `be4e5311d7aa7ab37133c80e4964e8f2d324bcb1` | 22（16 TcPOU+3 TcDUT+3 GVL） | codeload 整包 2.0MB | **6** |
| `fisothemes/FisoThemes-Standard-Library-for-TwinCAT` | MIT | **MIT** / Copyright (c) 2023 Goodwill Mzumala | `052423217e2522c0eedbfc929f926d0683152b5a` | 47（24 TcPOU+17 TcDUT+6 GVL） | codeload 整包 208KB | **1** |
| `fisothemes/FisoThemes-Time-Library-for-TwinCAT` | MIT | **MIT** / Copyright (c) 2024 Goodwill Mzumala | `a50a9fab9181796dd1012815f9fd6f33d59aabe1` | 19（9 TcPOU+9 TcDUT） | codeload 整包 862KB | **4+2** |

合计 **238 个 ST 族源文件**，抽取签名 202 个（去重前），入队 **30** 条。

### 3.2 下载但 0 出料

| 仓 | 许可证 | ST 数 | 结论 |
|---|---|---|---|
| `PLCnext/vscode-plcnext-example` | API=**NOASSERTION** → 正文实测 **MIT**（Copyright (c) 2019 Phoenix Contact GmbH & Co KG） | **0** | 无 ST，0 出料。**NOASSERTION 误判第 3 次复现**（绿→非绿方向） |
| `PLCnext/IOconf_Examples` | MIT | **0** | 无 ST，0 出料 |

### 3.3 拒收（零代码零下载）

| 仓 | spdx | 拒因 |
|---|---|---|
| `theshamot/Higher-Level-TwinCAT-3-Library` | None | **unknown 许可，拒收**（28 stars，TwinCAT 高级库，可惜） |
| `HA-Freak/TwinCAT-3-Library-Versions` | None | unknown 许可，拒收 |
| `ManishaGamit/twincat3-cx2100-display-library` | None | unknown 许可，拒收（且 0 ST） |
| `chris-k84/LabView_TwinCAT_Library` | None | unknown + LabVIEW 非 ST，拒收 |
| `sagatowski/TwinCAT-LibraryCategories` | MIT | 仅分类数据库，无 ST 内容 |
| `RedRockControls/tcl_TwinCAT_UnitTestLibrary` | MIT | C# 实现，非 ST |

### 3.4 红区拦截（2 仓，零代码零下载）

| 仓 | 许可 | 实际内容 | 处置 |
|---|---|---|---|
| `jeb2239/tcpoudp` | **GPL-3.0** | Shell，TCP/UDP 工具，**0 个 ST** | 红区零接触；无 PLC 代码可泄漏 |
| `csersoft/tcpoudp` | **GPL-3.0** | Shell，TCP/UDP 工具，**0 个 ST** | 同上 |

→ 记忆点：`TcPOU` 检索的第 3、4 名命中是 **`TCPoUDP`（TCP/UDP）拼写撞词**，与 TwinCAT TcPOU 文件无关，且两者均为 GPL-3.0。**`TcPOU` 检索式本身有撞词污染**。

## 4. 合规核验

- **红区泄漏 0 行**：全队列 289 行 `license` 无一条含 GPL/AGPL/LGPL。
- **`code_excerpt` 全 289 行 = null**：本轮 30 条只写「签名 + 抽取点 + 防御缺口 + provenance」，未落任何实现字符。
- **license 可判定率 100%**（本轮入队 30/30）。
- **API 误判 1 例已纠正**：`PLCnext/vscode-plcnext-example` API=NOASSERTION，正文实为 MIT（第 3 次同型）。
- 30 条均带 `provenance{source_url, commit_sha, license, extraction_point, mode=rewrite}`，全部标注 `mode=rewrite` + MIT 署名 `Goodwill Mzumala`，须进 `NOTICE`。

## 5. 可生产性证据（本轮最硬的料）

### 5.1 ★ `F_RoundToDecimalPlaces` 上下界写反（真实缺陷，有兄弟函数交叉证明）

```pascal
// F_RoundToDecimalPlaces（错）
F_RoundToDecimalPlaces := LIMIT(GVL_TypeValueLimits.LREAL_MIN,
                                fValue * fMultiplier,
                                GVL_TypeValueLimits.LREAL_MIN);   // ← 上界应为 LREAL_MAX

// F_SetDecimalPlaces（同库，对）
F_SetDecimalPlaces := LIMIT(GVL_TypeValueLimits.LREAL_MIN,
                            F_TruncateNumber(fValue * F_SetDecimalPlaces) / F_SetDecimalPlaces,
                            GVL_TypeValueLimits.LREAL_MAX);       // ← 正确
```

同库同族函数一个写对、一个写反 → **不是设计意图，是复制粘贴错误**。后果：`LIMIT` 把任何输入夹到下限，函数返回值恒为 `LREAL_MIN` 附近。
→ 直接作本库「夹紧上下界写错」的**测试向量**，是本轮最高增量值。

### 5.2 `FB_Stopwatch` 链式双赋值

```pascal
THIS^._tElapsedTime := THIS^._tElapsedTime := LTIME() - THIS^._tStartTime;
```
`Stop()` 与 `ElapsedTime` getter 均出现 `:= :=`。**getter 内写成员 = 读操作有副作用、非幂等**。

### 5.3 `FB_TimeSpan.Second` 字面量类型不一致

```pascal
Second := TO_UINT((TO_ULINT(THIS^._tTick) MOD TO_ULINT(TIME#1M)) / TO_ULINT(LTIME#1S));
```
该属性独用 **32 位 `TIME#1M`**，其余属性全用 64 位 `LTIME#1M` → 32 位截断风险，是 type-mismatch 的经典样本。

### 5.4 裸 `RETURN` 依赖返回值默认初始化

`F_AllAreTrue` / `F_AllAreFalse` / `F_SearchMemory` 等 5 个函数用 `IF ... THEN RETURN; END_IF` 早退而不显式赋值返回值，依赖「函数返回值默认 FALSE/0」。**IEC 61131-3 未强制此初始化**，跨厂商有风险。
另有边界语义：`F_AllAreTrue` 对**空数组返回 TRUE**（vacuous truth），调用侧极易误判。

### 5.5 负终值 FOR

`F_SwapMemory`：`End := TO_LINT(Size / SIZEOF(__XWORD)) - 1`，当 `Size < sizeof(XWORD)` 时 `End = -1`；`F_SearchMemory`：`iEnd := Size - ValueSize` 可为负。**负终值的 `FOR` 行为厂商相关**。

## 6. 工具缺陷（复现计数）

| 缺陷 | 轮次状态 |
|---|---|
| `SIG` 正则把 `VAR_INPUT` 当块名 | **第 7 次复现**（本轮强制命令又写入 1 行，已标 dropped） |
| 名字去重只比 registry 不比队列 | 第 3 次（`E_SMStatus` 与存量 2 行重名仍入队，已标 dropped） |
| manifest 整体覆盖无累积 | 第 4 次 |
| `org:PLCnext-Community` 422 | **第 9 次**（R92 已查明该 org 名根本不存在，真名 `PLCnext`；工具内查询式至今未改） |

## 7. 备份与留痕

```
2026-11-25/queue_backup_R93.jsonl              257 行（本轮唯一基线）
2026-11-25/queue_backup_R93_rootcopy.jsonl     257 行（与上者 md5 相同）
2026-11-25/_dedup_fingerprints.json.bak_R93    91 指纹
2026-11-25/_r93_pool.json                      202 条抽取池
2026-11-25/_r93_rejected.json                  27 条去重拒收
2026-11-25/_r93_added.json                     入队 30 条
```
指纹库 91 → **121**（+30）。
