# RAW_NOTES_R90 — 开源供料席 采集来源表（2026-11-25）

## 1. 执行的命令与退出码

| # | 命令 | 退出码 | 结果 |
|---|---|---|---|
| 1 | `python C:\Library\_tools\oss_harvest.py --search --max-repos 3 --max-files-per-repo 12` | 0 | 9 查询，`org:PLCnext-Community` 422；3 仓扫描，入队 2（其中 1 条为伪名 `VAR_INPUT`，已标 dropped） |
| 2 | `python ... --repo Wherriea2333/ICS_Water_testbed --max-files 14` | 0 | 14/14 取件，入队 0（文件为纯 I/O 桩） |
| 3 | `_r90_probe.py repo`（11 词逐词仓库检索） | 0 | 见 §2 |
| 4 | `_r90_probe.py code`（阴性对照 8 条，需 PAT） | 0 | 见 §2 |
| 5 | `_r90_probe code2`（域词 × `extension:st/scl`，20 条） | 0 | 见 §3 |

备份：`_Staging_Raw/candidate_queue.jsonl.bak_R90`、`2026-11-25/candidate_queue.jsonl.bak_R90`、`_harvest_manifest.json.bak_R90`（均在采集前生成）。

## 2. 逐词命中（禁用 OR，全部单测）

`search/repositories` total_count：

| 词 | 总数 | 判定 |
|---|---|---|
| permeate | 194 | 全部非 ST（生物学/化学建模） |
| reverse osmosis | 191 | 仿真类，非 IEC |
| headbox | 37 | 无关（前端 UI / 拳击） |
| paper machine | 8870 | 噪声（Paper2Code / ML） |
| float glass | 99 | 噪声（FloatingActionButton 族） |
| tin bath | 9 | 噪声 |
| electrode coating | 16 | 材料科研仿真，非 ST |
| calendering | 5822 | 噪声（日历组件占绝大多数） |
| ultrafiltration | 42 | 设计计算类，非 ST |
| dewatering | 119 | 污泥/超声研究，非 ST |
| TcPOU | 9 | 噪声（TCP outbound 等） |

`search/code` 阴性对照（链路有效性证明，PAT 取自本地 `_tools/.gh_token`，只读）：

| 查询 | total_count | 结论 |
|---|---|---|
| `extension:TcPOU` | 28800 | 链路通 |
| `extension:TcPOU PID` | 946 | 加词收敛正常 |
| `extension:TcPOU permeate` | 0 | 真空 |
| `extension:TcPOU headbox` | 0 | 真空 |
| `extension:TcPOU "float glass"` | 0 | 真空 |
| `extension:TcPOU calendering` | 0 | 真空 |
| `extension:st PID` | 6256 | 链路通 |
| `extension:scl PID` | 158 | 链路通 |

## 3. 域词 × `.st/.scl` 实检（本轮四族判定依据）

| 查询 | 总数 | 真件/噪声 |
|---|---|---|
| `extension:st "reverse osmosis"` | 3 | **真件 2 仓**：`Wherriea2333/ICS_Water_testbed`(MIT)、`dweepvira/water-treatment_simulator_CPS`(无证) |
| `extension:st ultrafiltration` | 2 | 同两仓 |
| `extension:st permeate` | 9 | 同上 + `snackmasta/Building-Automation`(无证) |
| `extension:st dewatering` / `electrode coating` / `calendering` | 0/0/0 | 真空 |
| `extension:scl "reverse osmosis"/ultrafiltration/dewatering/electrode coating/calendering` | 全 0 | 真空 |
| `extension:st "tin bath"` | 94 | **全 Smalltalk**（`.class.st`） |
| `extension:st paper machine` | 199 | **全 Smalltalk** |
| `extension:st "float glass"` | 66 | **全 Smalltalk**（含 EPICS `.st` 序列文件） |
| `extension:st headbox` | 3 | 全 Smalltalk |

**结论：`.st` 后缀被 Smalltalk(Pharo) 严重污染，凡 `extension:st` 命中必须先验文件头是否 `PROGRAM/FUNCTION_BLOCK/VAR`。**

## 4. 本轮判定仓清单

| owner/repo | API license | LICENSE 正文核验 | 判定 | ST 文件 | 入队 | 说明 |
|---|---|---|---|---|---|---|
| RWTH-EBC/AixOCAT | MIT | 历史已核 | green | 12 取件 | 1（`E_SMStatus`） | 复用存量仓，出料 1 条 TYPE 枚举 |
| OttoMeister/Siemens-Tia-Portal-PID-Controller | WTFPL | 历史已核 | yellow | 8 取件 | 1 → **已 dropped** | 伪名 `VAR_INPUT`（SIG 正则误捕，第 4 次） |
| NathanLi/iOSCategoryPropertyDynamicSupport | null | — | unknown | 0 | 0 | 无 ST 文件，拒收 |
| **Wherriea2333/ICS_Water_testbed** | MIT | **正文实测：`MIT License` + `Copyright (c) 2023 ulb-yizhu`** | green | 14 | **0** | **25/28 行纯 I/O 桩（`MV501 := MV501;` 自赋值），零逻辑，仅存位号语义 → 无增量价值不入队** |
| dweepvira/water-treatment_simulator_CPS | null | 全树无 LICENSE | **unknown 拒收** | 1 | 0 | 零代码零下载 |
| snackmasta/Building-Automation | null | 全树无 LICENSE | **unknown 拒收** | 27 | 0 | 零代码零下载 |
| AbuShaqra/TC_PLC_Toolkit 等 copyleft | — | — | red | — | 0 | 本轮未遭遇 copyleft 仓 |

## 5. 合规

- 红区拉取 **0**，红区入队 **0**。
- `unknown` 许可拒收 **2 仓**，零代码入队。
- `code_excerpt` 全 234 行为 `null`（无源码入队）。
- 无 PAT 越权操作：仅用本地已有 token 做只读 code search；未登录、未提交、未 push。

## 6. 遗留工具缺陷（交工具席）

1. `_harvest_manifest.json` 每轮整体覆盖，`--search` 结果被后续 `--repo` 覆盖（第 3 轮同型）。
2. SIG 正则把 `VAR_INPUT` 抽成 POU 名（第 4 次，fp `59f98ec604c49252`）。
3. 指纹去重不拦已 dropped 行 → 重复入队。
4. `org:PLCnext-Community` 查询连续 6 轮 422，建议弃用。
