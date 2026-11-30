# HARVEST_R91 · 开源供料席采集报告

- 轮次：R91（2026-11-25 第 4 轮）
- 执行人：开源资产猎人 / 合规官
- 备份：`2026-11-25/candidate_queue.jsonl.bak_R91`、`2026-11-25/_harvest_manifest.json.bak_R91`、`2026-11-25/_dedup_fingerprints.json`（工具已就地更新，原档由 `.bak_R88` 族保留）
- 工具：`C:\Library\_tools\oss_harvest.py`（EXIT=0）

---

## 1 强制真跑记录（未跳过、未用 WebSearch 替代）

命令：`python C:\Library\_tools\oss_harvest.py --search --max-repos 3 --max-files-per-repo 12`

| 项 | 实测 |
|---|---|
| 检索查询 | 9 条（`org:PLCnext-Community` **HTTP 422 第 7 次**，已确认弃用） |
| 扫描仓 | 3：`OttoMeister/Siemens-Tia-Portal-PID-Controller`(WTFPL/yellow, 8 文件/1 条)、`RWTH-EBC/AixOCAT`(MIT/green, 12 文件/1 条)、`NathanLi/iOSCategoryPropertyDynamicSupport`(无证/0 ST) |
| 工具写入 | 2 行：`VAR_INPUT`（SIG 正则误捕，**第 5 次复现**）、`E_SMStatus`（**与 root 队列已有行重名**） |
| 有效净增（工具口径） | **0**（1 条垃圾名 + 1 条重名） |

> 结论：强制命令本身就产出 0 有效增量，本轮净增全部来自备用通道（codeload 整包直取）。

---

## 2 四族逐词单测（第 10 次实证；零 OR 组合）

方法：`search/repositories` 逐词单测（`<word> in:name,description,readme`），每词独立记录 total_count 与 top 仓。
**说明**：本机 `search/code` 匿名返回 **HTTP 401 `Requires authentication`**，**阴性对照无法用 code search 口径复跑**（见 §6 缺陷 1），故本轮以 repo search + codeload 文件级核验替代，如实记录。

### A 水泥窑篦冷机与预热器
| 词 | total | 代表 top 仓（许可） | 判定 | 入队 |
|---|---|---|---|---|
| grate cooler | 156 | petergpt/3d-prompt-collection(None)、dpapathanasiou/recipes(MIT) | 噪声（提示词/食谱） | 0 |
| clinker cooler | 60 | BuRnEd4AiM/HA-Floorplanner(GPL-3.0)、yuanx749/awesome-bioinformatics(CC-BY-4.0) | 噪声 | 0 |
| preheater | 7422 | matteocrippa/awesome-swift(CC0)、huggingface/peft(Apache-2.0) | 噪声（awesome-list） | 0 |
| rotary kiln | 248 | taishi-i/awesome-ChatGPT-repositories(CC0)、**Saur0o0n/PIDKiln(GPL-2.0)** | 唯一工艺相关件为 **红区 GPL-2.0** | 0（红区零代码） |

### B 制药冻干（真空冷冻干燥）
| 词 | total | 代表 top 仓（许可） | 判定 | 入队 |
|---|---|---|---|---|
| freeze dry | 32725 | garrytan/gstack(MIT)、33-js-concepts(MIT) | 噪声（"dry" 泛词） | 0 |
| lyophiliz | 12 | strubel-beata/AugustaLyophilizerPrimaryDryingTime(None)、kazuo233/LyophilizationCurveViewer(None) | **主题真相关（一次干燥时间/冻干曲线）但两仓全树无 LICENSE → unknown 拒收** | 0 |
| sublimation | 2259 | webtorrent/webtorrent(MIT)、mineflayer(MIT) | 噪声（化学/工程泛词） | 0 |
| vacuum drying | 8094 | awesome-go、awesome-mcp-servers | 噪声 | 0 |

### C 轮胎硫化
| 词 | total | 代表 top 仓（许可） | 判定 | 入队 |
|---|---|---|---|---|
| vulcaniz | 164 | github/vulcanizer(MIT)、vulcanize/vulcanizedb(**AGPL-3.0**) | 全为工具名 "vulcanize"，非硫化工艺；AGPL 仓立即排除 | 0 |
| curing press | 5752 | public-apis(MIT)、WinMemoryCleaner(GPL-3.0) | 噪声 | 0 |
| tyre | 28688 | logo-design-skill、f1-race-replay | 噪声 | 0 |
| tire | 91463 | the-book-of-secret-knowledge、ohmyzsh | 噪声 | 0 |

### D 间歇式溢流染色与丝光整理
| 词 | total | 代表 top 仓（许可） | 判定 | 入队 |
|---|---|---|---|---|
| jigger | 355 | opencog/learn(NOASSERTION)、cocktails(GPL-3.0) | 噪声（"jigger" 量酒器/夹具） | 0 |
| overflow dyeing | 825 | awesome-rust(CC0)、liquidGL(NOASSERTION) | 噪声 | 0 |
| merceriz | **2** | Mercerizado01/Mercerizado01(None)、Sinopticos_mercerizadora(None) | 2 条均无 LICENSE 且非 ST | 0 |
| bleaching | 16005 | awesome-python(NOASSERTION) | 噪声 | 0 |

> **四族判定：A/B/C/D 全部真空（第 10 次实证）。** B 族出现 2 条主题相关件但均无证；A 族唯一工艺件为 GPL 红区。**四族零入队**，不做任何"凑数"。

---

## 3 实际出料通道：codeload 整包直取（6 仓，零 API 配额）

因 `raw.githubusercontent.com` 在本机被阻断、core 配额被强制命令耗尽，改用 `codeload.github.com/<repo>/tar.gz/<sha>` 取包，本地做 **LICENSE 正文分类**（不只看 API SPDX）：

| 仓 | 分支 | LICENSE 正文核验 | tier | ST 文件 | 提取签名 |
|---|---|---|---|---|---|
| simatic-ax/LAxisCtrl | main | **MIT** | green | 57 | 42 |
| pcdshub/lcls-twincat-general | master | **BSD-3-Clause** | green | 69 | 32 |
| ThorstenBrach/SRCI_CLIENT_PLC | main | **MIT** | green | 988 | 985 |
| FREEZONEX/ia2 | main | **Apache-2.0** | green | 63 | 45（**全为误捕垃圾名**） |
| pcdshub/lcls-twincat-vacuum-sim | master | **BSD-3-Clause** | green | 48 | 0（结构体无 SIG 命中） |
| menes97/ayran-mini-fabrika | main | **MIT** | green | 15 | 30（**全为误捕垃圾名**） |

- 签名原始 1134 条 → 黑名单（`VAR_INPUT/VAR_OUTPUT/to/IMPLEMENTS/EXTENDS` 等误捕）→ 1043 → 批内名/fp 去重 → **664 条干净池**。
- **红区 0 仓**（本轮无 copyleft 仓落地）；**无证 0 仓**；所有 tar.gz 与解包目录**已全部删除**（脚本内 `shutil.rmtree`，已核验临时目录不存在）。

### 入队清单（19 条，全绿，`code_excerpt` 全 null）

| # | name | kind | license | 来源仓 / commit | 价值点 |
|---|---|---|---|---|---|
|1|AxisErrorWord|FB|MIT|simatic-ax/LAxisCtrl `8021419e`|PLCopen 轴错误字位域解码|
|2|AxisStatusWord|FB|MIT|同上|轴状态字（211 行）位域语义|
|3|AxisWarningWord|FB|MIT|同上|轴警告字位域|
|4|AxisControlStatus|TYPE|MIT|同上|控制状态位组合域|
|5|HomingMode|TYPE|MIT|同上|回零模式枚举（PLCopen 口径）|
|6|CamInStub|FB|MIT|同上|凸轮啮合桩件接口|
|7|GearInPosStub|FB|MIT|同上|齿轮同步啮合桩件|
|8|SynchronizedMotionSimulationStub|FB|MIT|同上|同步运动仿真桩|
|9|OffsetAbsoluteStub|FB|MIT|同上|绝对偏移桩件|
|10|ST_EcDevice|TYPE|BSD-3-Clause|pcdshub/lcls-twincat-general `07107365`|EtherCAT 从站设备描述结构|
|11|ST_FbDiagnostics|TYPE|BSD-3-Clause|同上|诊断 FB 状态结构|
|12|I_DeviceDiagnostics|INTERFACE|BSD-3-Clause|同上|诊断接口契约|
|13|E_DeviceConnectionStatus|TYPE|BSD-3-Clause|同上|连接状态枚举（位语义）|
|14|E_BridgeLinkStatus|TYPE|BSD-3-Clause|同上|桥接链路状态枚举|
|15|SYSTEM_TIME_TO_RFC3339|FC|BSD-3-Clause|同上|Unix 时间戳→RFC3339 转换|
|16|ArmConfigElbow|TYPE|MIT|ThorstenBrach/SRCI_CLIENT_PLC `906d87a5`|机器人肘关节配置（SRCI 口径）|
|17|RobotLibraryErrorIdEnum|TYPE|MIT|同上|机器人错误码表（1191 行）|
|18|AxisUnit|TYPE|MIT|同上|轴单位枚举|
|19|ErrorReaction|TYPE|MIT|同上|错误反应枚举|

- 全部带 `source_url`（含 commit sha 而非 `HEAD`）/ `commit` / `license`（正文核验）/ `defense_gaps`（≥1 条，文本实证得出）/ `provenance{mode:semantic-only}`。
- 语义邻件拒收：`ST_System`、`E_Subsystem`、`E_DataStatus`、`E_BridgeStatus`、`CamOutStub`、`GearInVelocityStub`、`GearOutStub`、`PhasingAbsoluteStub`、`PhasingRelativeStub`、`OffsetRelativeStub`、`E_LogEventType_WC` 等——与已入队件同族同义或纯位域重复，按"无增量价值"拒收（**未灌水**）。

---

## 4 合规拦截清单

| 类别 | 处置 | 落地物 |
|---|---|---|
| 红区 GPL/AGPL | `Saur0o0n/PIDKiln`(GPL-2.0, rotary kiln)、`vulcanize/vulcanizedb`(AGPL-3.0)、`IgorMundstein/WinMemoryCleaner`(GPL-3.0)、`mikeyhogarth/cocktails`(GPL-3.0)、`BuRnEd4AiM/HA-Floorplanner`(GPL-3.0) | **零代码零下载**（仅检索元数据，未取任何文件） |
| 无证 unknown | `strubel-beata/AugustaLyophilizerPrimaryDryingTime`、`kazuo233/LyophilizationCurveViewer`、`Mercerizado01/Mercerizado01`、`Sinopticos_mercerizadora`、`opencog/learn`(NOASSERTION) | **零代码零下载**，拒收 |
| 黄区 | `OttoMeister/...`(WTFPL) 工具直写 1 条 `VAR_INPUT` 垃圾名 | 标 `dropped`，不删行 |
| `code_excerpt` | 全 251 行 **null** | 零源码入库 |

---

## 5 队列终态

| 指标 | 轮前 | 轮后 |
|---|---|---|
| 总行数 | 232 | **251** |
| 有效条数 | 228 | **247** |
| 绿 / 黄 / 红 | 170 / 62 / 0 | **189 / 62 / 0** |
| 净增 | — | **+19（全绿：MIT 13 / BSD-3-Clause 6）** |
| dropped（未删行） | 4 | 4 |
| 预计支撑 | ≈1.5 天 | **≈1.65 天**（247 ÷ 150） |

> **队列 247 ≥ 200，无红色告警。** 目标 ≥240 有效已达成（+19，超 7 条余量）。

---

## 6 工具缺陷清单（本轮新发现 4 项）

1. **[致命·新] `raw.githubusercontent.com` 在本机不可达**（curl 15s 零字节、HTTP 000）。`fetch_file()` 先试 raw（25s 超时）后才回退 contents API，导致**每文件代价 25s + 1 次 core 配额**；本轮强制命令把 60/60 core 配额耗尽。**修复建议**：先探 `github.com`/`codeload` 可达性，raw 连续失败 2 次即永久跳过并改走 codeload 整包。
2. **[致命·新] `search/code` 匿名不可用（HTTP 401）**，阴性对照（`extension:TcPOU`≈28800、`+PID`≈946）**无法以匿名口径复跑**——历史"阴性对照"结论均依赖 PAT，本轮如实标注为"未复跑"，不得引用为已验证。
3. **[高·第 5 次复现] SIG 正则误捕**：`VAR_INPUT`、`to`、`IMPLEMENTS`、`EXTENDS` 被当成组件名（本轮 `FREEZONEX/ia2` 45 条、`menes97/ayran-mini-fabrika` 30 条**全部**为垃圾名 → 两仓实际出料 0）。
4. **[高·新] 工具写目录与 canonical 队列不一致**：工具写 `_Staging_Raw/<date>/candidate_queue.jsonl`（现 236 行），而 canonical 为 `_Staging_Raw/candidate_queue.jsonl`（251 行），**两份已分叉**，需人工合并或改常量。
5. **[中·复现] 名字去重只比 registry 不比队列** → 本轮工具重新写入已存在的 `E_SMStatus`（重名未拦）。
6. **[中·复现] 许可证只信 API SPDX**，无正文核验（历史 2 次 NOASSERTION 实为 BSD-3、1 次 MIT 实为 AGPL）。
7. **[中·复现] manifest 整体覆盖**无累积（第 4 轮同型），靠 `.bak_R91` 留痕。
8. **[低] `org:PLCnext-Community` 连续 7 轮 422**，建议从默认 `--queries` 删除。

---

## 7 证据文件

`_r91_probe.py` / `_r91_family.json`（四族逐词原始计数）、`_r91_mine.py` / `_r91_mine.json`（6 仓 1134 签名）、`_r91_clean.json`（664 干净池）、`_r91_gaps.py` / `_r91_gaps.json`（673 件 gaps 文本实证）、`_r91_enqueue.py` / `_r91_added.json`（19 条入队明细）。

---

## 8 收尾修正（fp 表 schema 债）

发现 `_dedup_fingerprints.json` 的 canonical 结构为 `{built_at, round, count, schema, components{}, sig_groups{}}`，而 `oss_harvest.py` 的 `load_fingerprints()` 按**扁平 hash→name** 读取 → `h in fp` **永不命中 components**，**指纹去重实际是空操作（缺陷 9，历史多轮重复入队根因之一）**。

本轮处置：备份 `2026-11-25/_dedup_fingerprints.json.bak_R91`；把本轮 19 条从扁平键**改写入 `components`（含 kind/sig/in_n/out_n/lines/file/round/license/repo）**，删除自己写入的 19 个扁平键；`count` 1534→**1549**，`round`→R91。存量 79 个遗留扁平键非本轮生成，未擅自清理（另报）。
