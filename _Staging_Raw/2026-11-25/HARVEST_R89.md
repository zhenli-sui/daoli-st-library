# HARVEST_R89 — 2026-11-25（第 2 轮 · 开源供料席）

## 1. 执行命令（原文，均真实执行）

```
cd /c/Library && python _tools/oss_harvest.py --search --max-repos 3 --max-files-per-repo 12
  -> EXIT=0；9 查询；org:PLCnext-Community 返 HTTP 422（R84/R86/R87/R88 同坑，复现第 5 次）
  -> 3 仓 = OttoMeister/Siemens-Tia-Portal-PID-Controller(WTFPL) / RWTH-EBC/AixOCAT(MIT) / NathanLi(无证 0 ST)
  -> 直写 2 行，均为「与 R88 已 dropped 行 fp 完全相同」的重复垃圾件 → 已标 dropped，未删行

curl -s -H "Authorization: Bearer <_tools/.gh_token>" "https://api.github.com/rate_limit"   # core 5000/5000, code_search 10/min
curl -s ".../search/code?q=extension:TcPOU+<族式>"          # 四族 OR 式 4 次（全部 total=0，见 §4 语法陷阱）
curl -s ".../search/code?q=extension:TcPOU+<单词>"          # 阴性对照 4 次 + 逐词 12 次 + OR 对照 3 次
curl -s ".../repos/<repo>/contents/?ref=<branch>"           # LICENSE 正文核验 3 仓（零 codeload 整包）
curl -s ".../repos/PTW-TUDa/.../contents/<path>"            # 12 件 TcPOU 落地 + 签名抽取
```

**未使用 codeload 整包**：本轮三个候选仓中 `shysee/JSZW1000` 体积 280 MB 且无证、`danielfhnw/Spreizanlage_IKT` 无证，整包下载无合规收益；仅 `PTW-TUDa`（13.5 MB 中 183 ST 件）按文件级 contents API 取 12 件，核配额远低于整包。

## 2. 采集仓清单 · 逐仓许可判定（API 值 vs 正文实测）

| 仓 | API spdx | LICENSE 正文实测 | 判定 | ST 件数 | 入队 |
|---|---|---|---|---|---|
| ★**PTW-TUDa/eta-factory-building-automation** | BSD-2-Clause | **BSD 2-Clause License**，首行 + `Copyright (c) 2025, Technical University of Darmstadt, Institute for Production Management, Technology and Machine Tools (PTW)`，两条款完整 | **绿** | 183 | **7** |
| shysee/JSZW1000 | `None`（无声明） | 根目录无 LICENSE/COPYING/NOTICE/README；全树 1442 件中仅 6 个 `TrialLicense.tclrs`（TwinCAT **运行时试用授权**，非 OSS 许可） | **无证 → 拒收** | 614 | 0 |
| danielfhnw/Spreizanlage_IKT | `None`（无声明） | 根目录无任何许可文件；README.md 全篇为安装说明，无许可段落；全树 44 件零 license 路径 | **无证 → 拒收** | 10 | 0 |
| OttoMeister/Siemens-Tia-Portal-PID-Controller | WTFPL | 未拉取（黄区只借语义，本轮直写件为垃圾名） | 黄 | 8 | 0 |
| RWTH-EBC/AixOCAT | MIT | 未拉取（绿区，但本轮直写件为空 DUT） | 绿 | 12 | 0 |
| NathanLi/iOSCategoryPropertyDynamicSupport | `None` | 未拉取（0 个 ST 件） | 无证 | 0 | 0 |

**许可证实测口径**：`PTW-TUDa` 是本轮唯一出料仓，API 值与正文**一致**（BSD-2），未出现 R86/R87/R88 那种 API 误判；但两个 `None` 仓全部逐层实查（根目录 + 全树递归树筛 license 路径），**均确认为真无证**，而非 API 漏报 —— 这正是 R86「AGPL 判绿」事故的反向验证：`None` 既可能是漏报（要读正文救回），也可能是真空（要拒收），必须两者都做。

## 3. 队列变动

- 备份（写入前完成）：`2026-11-25/candidate_queue.jsonl.bak_R89`（223 行原样）｜`_dedup_fingerprints.json.bak_R89`｜`_harvest_manifest.json.bak_R89`
- 新增 **7** 条（全绿 BSD-2-Clause）｜标 dropped **2** 条（未删行，第 209/210 号 R88 残留同 fp 复采）
- **终态 232 行 / 有效 228 条：绿 168 / 黄 60 / 红 0**（本轮前 223 / 有效 221 / 绿 161 / 黄 60 / 红 0）
- 净增 **+7**（绿 +7 / 黄 0 / 红 0），dropped 累计 4 条
- `code_excerpt` 全 232 行 null；红区泄漏 0 行

**schema 债回填**：存量 181 行缺 `license_class`、159 行缺 `code_excerpt`（R88 及更早由旧版工具写入）。本轮按「纯增量、不删行、不改其它字段」原则回填 `license_class = tier`、`code_excerpt = null`，回填后全 232 行必填字段缺失 **0**。

## 4. 四族命中（诚实计数）

| 族 | 逐词检索式（`extension:TcPOU` + 单词） | total_count | top 结果是否真件 | 入队 |
|---|---|---|---|---|
| **A 矿山破碎筛分** | `crusher` | **0** | — | 0 |
| | `thickener` | **0** | — | 0 |
| | `screen` | 173 | **否**（top 为 `AixOCAT/TELNET_PRINT.TcPOU`、`TN_SC_BOX.TcPOU` —— "screen" 指显示屏/HMI 屏，非振动筛） | 0 |
| **B 板带剪切分条卷取** | `slitter` | **72** | **是**（top `shysee/JSZW1000/fb_Slitter.TcPOU`，真分条机 FB） | 0（无证） |
| | `winder` | **2** | **是**（top `danielfhnw/Spreizanlage_IKT/FB_Winder.TcPOU`，真卷取 FB） | 0（无证） |
| | `"tension control"` | **0** | — | 0 |
| **C 锻造加热退火** | `annealing` | **6** | **是**（top `PTW-TUDa/FB_AnnealingOven.TcPOU` + `FB_AnnealingOvenSealingSystem`） | **7**（同仓全量出料） |
| | `forge` | 106 | **否**（top 为 `TcForge`=TCP/IP 框架、"Forge"作产品名；`F_Clone_Generic` 为集合库） | 0 |
| | `"furnace zone"` | **0** | — | 0 |
| **D 涂装喷涂线** | `paint` | 16 | **否**（top `OOP-IEC61131-3--Curso-Youtube/FB_Red.TcPOU`、`FB_Black.TcPOU` —— 教学用颜色类，非油漆） | 0 |
| | `spray` | 8 | **否**（top `Pim-dijk/TwinCAT3HMI/FB_InMoldDrying`、`FB_ProductForming` —— 模压成型，非喷涂） | 0 |
| | `"paint booth"` | **0** | — | 0 |

**结论（第 8 次实证，与前 7 次不同）**：垂直工艺域**不是真空**，但**是许可荒漠**。
- 族 A **真真空**（`crusher`/`thickener` 均 total_count=0，逐词分测确认）
- 族 B、C **有真件**（slitter 72 / winder 2 / annealing 6 均指向真实工艺 FB），B 的两仓**全无证**，C 的仓**BSD-2 绿**并出料 7 条
- 族 D **仍真空**（paint/spray 命中全为同形噪声，`paint booth`=0）

**方法论修正（重要，抵前 7 轮结论）**：任务给定的 OR 式 `extension:TcPOU crusher OR screen OR thickener` 四族**全部返回 total_count=0**，但逐词分测中 `spray`=8、`paint`=16、`slitter`=72、`annealing`=6。追加对照：`extension:TcPOU PID OR pump`=45、`spray OR paint`=0、`spray OR paint booth`=0 —— **GitHub code search 的 OR 与 `extension:` 限定符组合不可靠，会静默吞掉结果返回 0**。前 7 轮「垂直族 0 命中」的结论中，凡用 OR 式的都可能被此陷阱污染，**后续必须逐词单测，禁止 OR 式判定真空**。

**阴性对照（证明检索链路本身有效，0 是真空而非工具坏）**：`extension:TcPOU`=28,800｜`extension:TcPOU PID`=946｜`extension:TcPOU crusher`=0。

## 5. 合规拦截清单

| # | 对象 | 拦截类型 | 处置 |
|---|---|---|---|
| 1 | `shysee/JSZW1000`（614 ST 件，含真 `fb_Slitter`） | **无证仓**（仅 TrialLicense.tclrs） | **零代码入队**，零文件下载。记入「高价值待授权线索」 |
| 2 | `danielfhnw/Spreizanlage_IKT`（10 ST 件，含真 `FB_Winder`） | **无证仓** | **零代码入队**，零文件下载 |
| 3 | `OttoMeister/...PID-Controller` | 黄区 WTFPL + 垃圾名 | 直写件标 dropped（op-name `VAR_INPUT`，SIG 正则误捕） |
| 4 | `RWTH-EBC/AixOCAT` | 绿区但空壳 DUT | 直写件 `E_SMStatus`（15 行空 VAR）标 dropped |
| 5 | 红区 GPL/AGPL/LGPL | — | **本轮 0 个**（未遭遇任何 copyleft 仓，无 tar.gz 需删除） |

**红区泄漏 0 行**：232 行 `code_excerpt` 全为 null。

## 6. 工具缺陷（建议修，本轮以人工补足绕过）

1. **`_harvest_manifest.json` 每次运行整体覆盖，无累积**：本轮 3 仓记录已覆盖 R88 的 6 仓历史（靠 `.bak_R89` 才留得住）。R88 的 6 仓判定在 manifest 中已不可查。
2. **SIG 正则仍会误捕 `VAR_INPUT`**：`FUNCTION_BLOCK` 后 4000 字符窗口内含 `VAR_INPUT` 时，`(FUNCTION_BLOCK|FUNCTION|INTERFACE|TYPE)` 会匹配到声明体内部 —— R84 已知缺陷，本轮**第 3 次复现**（同一文件、同一 fp `59f98ec604c49252`）。
3. **指纹去重未拦截已 dropped 行**：`fp[h]` 写入后，若该行随后被标 dropped 而 `fp` 未回滚，下一轮同文件会被「再次入队」（本轮 2 行即此因）。
4. **`org:PLCnext-Community` 连续 5 轮 422**，建议弃用 org 限定符。

## 7. 本轮可借码条目（供主控写溯源占比）

**7 条全部可借，溯源占比 7/7 = 100%**（均带 `source_url` + commit sha `3b729434` + `license=BSD-2-Clause` + `defense_gaps`，`code_excerpt=null`）：

| name | license | 一句话可借鉴点 |
|---|---|---|
| `FB_AnnealingOven` | BSD-2-Clause | 退火炉设备复合体：Modbus 61×WORD 寄存器块映射为排风/密封双状态输出，**族 C 唯一真接件** |
| `FB_CHP` | BSD-2-Clause | 热电联产双控制模式枚举（定功率/供温）＋ `EXTENDS FB_ActuatorContinous` 执行器基类范式 |
| `FB_CHPSystem` | BSD-2-Clause | 机组级编排：热表/电/气三路 Modbus 报文数组入参 → 单启停反馈出口的多表聚合骨架 |
| `FB_CondensingBoiler` | BSD-2-Clause | 冷凝锅炉执行器：默认参数结构体 + 模拟量 0-100 换算 + 单 `bError` 出口的最小设备范式 |
| `FB_AnnealingOvenSealingSystem` | BSD-2-Clause | 退火炉密封系统：泵(PU261)+混合阀(RV261)+热量表(WMZ261) 三件套默认参数与启动使能链 |
| `FB_AnnealingOvenExhaustGasSystem` | BSD-2-Clause | 退火炉排风系统：排风机与风阀联动默认参数、使能链（族 C） |
| `FB_StaticHeatingSystem` | BSD-2-Clause | 以 `ST_AmbientState` 环境状态为唯一入参的区域供热编排壳，结构体入参范式 |

**拒收 5 件（同仓，入 12 件筛掉 5）**：`FB_HeatPump`（结构指纹 `e3abe3213b5d` 与 `FB_CondensingBoiler` **完全相同**，仅设备型号不同 → 同质拒收）｜`FB_HNHT_CentralMachineHeating`、`FB_CondensingBoilerSystem`、`FB_HeatExchanger1System`、`FB_HeatPumpSystem_CN`（均为 `EXTENDS FB_SystemContinous` 纯装配壳、零输入零输出、无控制逻辑，且属楼宇 HVAC 而非四族，增量 0）。

## 8. 队列深度与产能

- 有效 228 条，**≥ 200，无红警**（临界，下轮若净增 ≤0 将触线）
- 按 300 件/日 × 50% 语料占比 ≈ **1.5 天**用量
- 绿 168 条中可直接改写占比：本轮 7 条均为「模式/参数结构」级借骨，无公式级资产
