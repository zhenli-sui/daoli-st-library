# RAW_NOTES_R92 — 开源供料席 / OSS Hunter（R92 第 2 阶段）

日期：2026-11-25 · 队列权威文件：`C:\Library\_Staging_Raw\candidate_queue.jsonl`
备份：`candidate_queue.jsonl.bak_R92`（251 行快照）、`2026-11-25\candidate_queue.jsonl.bak_R92`（236 行旧副本）、`_dedup_fingerprints.json.bak_R92`、`_harvest_manifest.json.bak_R92`

## 1. 通道实测（不假设，先测）

| 通道 | 结果 | 证据 |
|---|---|---|
| `raw.githubusercontent.com` | **不可达** `http=000 / 0 bytes / 0.267s` | 与 R91 同型，第 2 轮复现；工具靠 contents API 兜底（耗 core 配额） |
| `search/code`（匿名） | **401 Requires authentication** | 与 R91 同型，匿名不可用，8 词无法做 code 级命中 |
| `search/repositories`（匿名） | 可用 `http=200` | 唯一可用检索通道；限额 10 次/分钟 |
| `codeload.github.com` | **可用**（0 配额） | 本轮唯一有效取件通道 |
| `orgs/PLCnext-Community/repos` | **404** | 见 §4 重大发现 |

## 2. 强制命令实跑（原样）

```
python C:\Library\_tools\oss_harvest.py --search --max-repos 3 --max-files-per-repo 12
```
EXIT=0，9 查询（`org:PLCnext-Community` **422 第 8 次**），3 仓：

| 仓 | spdx | tier | 命中文件 | 出料 |
|---|---|---|---|---|
| OttoMeister/Siemens-Tia-Portal-PID-Controller | WTFPL | yellow | 8/8 取件 | 1（`VAR_INPUT`，SIG 正则误捕第 6 次） |
| RWTH-EBC/AixOCAT | MIT | green | 12/12 取件 | 1（`E_SMStatus`，与根队列存量重名） |
| NathanLi/iOSCategoryPropertySupport | 无证 | yellow | 0 ST | 0（零代码） |

→ **工具有效净增 0**；2 行已按「标 dropped 不删行」处理（`drop_reason` 见队列）。

## 3. 八词逐词单测（`search/repositories` 通道，严禁 OR）

`code 检索不可用（匿名 401），改用仓库检索`；`extension:` 无法用于 repo 检索，故命中数为**仓库名/描述/README 级**。

| 关键词 | 仓库命中 | 是否 ST/IEC 61131-3 相关 | 备注 |
|---|---|---|---|
| mecanum | 2576 | 0 | top 全 ROS/Python/C++（linorobot 1118★ 等） |
| odometry | 6441 | 0 | top 全 SLAM/点云（Open3D 14250★） |
| pursuit | 9750 | 0 | top 全路径规划/威胁建模（ThreatPursuit-VM） |
| potline | **7** | 0 | 3 仓实查：`sucknet/potline`(前端)、`Pizzylee001/potline`(Solidity)、`ISHAN29082000/potlinecokemapping`(Python)，**全无证非铝电解** |
| bushing | 1161 | 0 | 全为 3D/游戏植被、NFL 名单等噪声 |
| fiberglass | 183 | 0 | `mathcamp/fiberglass`(教学库)、Eurorack 面板等 |
| brewery | 12052 | 0 | 全为 App Brewery 教程/Spring 示例 |
| fermentation | 1840 | 0 | iSpindel(886★,C)、BioSTEAM(Python)、Pioreactor |

AND 组合补测（非 OR，用于证伪"ST 生态存在"）：`mecanum codesys`=0、`mecanum twincat`=0、`mecanum plc`=0、`AGV kinematics plc`=0、`differential drive plc`=2（均 Python 无证）、`mobile robot codesys`=0、`odometry twincat`=0、`pure pursuit plc`=0、`aluminium smelter plc`=0、`electrolysis plc`=0、`potline plc`=0、`glass fiber plc`=1（无关无证）、`filament winding plc`=0、`brewery twincat`=0、`brewing codesys`=0、`mash tun plc`=0、`fermentation tank plc`=0、`CIP cleaning plc`=2、`CIP plc`=59（**全为 EtherNet/IP 缩写撞词**：pylogix/pycomm3）。

## 4. 重大发现：PLCnext 真 org 名是 `PLCnext`

`orgs/PLCnext-Community/repos` **404**，`search/users?q=PLCnext` 显示组织登录名为 **`PLCnext`**（另有 `plcnextusa`）。
→ **R84–R91 连续 8 轮 `org:PLCnext-Community` 422 的根因是 org 名写错**，不是 API 限制。
`orgs/PLCnext/repos`：**46 仓，MIT 36 / Apache-2.0 5 / EPL-2.0 1 / Unlicense 1 / 无证 2 / NOASSERTION 1**。

codeload 取 8 仓（LICENSE 正文全部核为 MIT）：

| 仓 | LICENSE 正文 | ST 载体 | 结果 |
|---|---|---|---|
| PLCnext/CoffeeMachineDemo | MIT © 2021 PLCnext Technology | `.pcweax` → `PROJECT/Logical Elements/PG_LevelControl.pou/*.st` | **2 文件真 ST，出料 2 条** ★ |
| PLCnext/PLCnext_DDS_App | MIT © 2018 Phoenix Contact | `.pcwex` → `Main.pou/Code.st`（AXCF2152/AXCF3152 两份） | **出料 2 条** ★ |
| PLCnext/PLCnextAppExamples | MIT © 2018 Phoenix Contact | 2×`test.pou/Code.st` | 全文为 Counter1+1 自增桩，**0 出料** |
| PLCnext/IOconf_Examples | MIT © 2018 Phoenix Contact | 无（C#/dll/fdcml） | 0 |
| PLCnext/EdgeDevices | MIT © 2018 Phoenix Contact | 0 | 0 |
| PLCnext/OpcUaMethods | MIT © 2018 Phoenix Contact | 0（仅图/README） | 0 |
| PLCnext/IlluminatedGingerbreadHouse | MIT © 2021 PLCnext Technology | 0 | 0 |
| PLCnext/Template_Library_Documentation | MIT © 2024 CKownatzki | 0 | 0 |

## 5. 入队 4 条（全绿 MIT，均可改写）

| 队列条目 | 来源文件 | loc | 核心语义 | 差异化价值 |
|---|---|---|---|---|
| `FB_DL_CoffeeBeanDosing` | CoffeeMachineDemo `PG_LevelControl/CoffeeBeans.st` | 19 | 投料计量（杯型因子×强度）+ 料仓余量扣减 + 低料位报错 | ④啤酒酿造族**语义参照件**（投料/料仓余量），非糖化发酵 CIP 本体 |
| `FB_DL_MachineStatusFSM` | 同 `StatusInfo.st` | 41 | 设备状态机（Error 优先短路 + Ready/Grinding/Filling/Stopped） | 通用状态机骨架，可补 ELSE 兜底与迁移白名单 |
| `FB_DL_CycleTimeJitterStats` | DDS_App `Main.pou/Code.st` | 33 | microtick 周期抖动 min/max + UDINT 回绕补正 | 与存量 `FC_DL_DoubleCycleTimeEstimate`（估算）**不同义**（实测统计） |
| `FB_DL_ByteRingBatchFill` | 同上 | 14 | 环形字节缓冲 2044 填充 + 双回绕 | 数据搬运骨架 |

## 6. 拒收与合规

- **红区拦截 1（仅元数据，零下载零代码）**：`Doubleu89/PLCduino` **GPL-3.0**（HERMS 啤酒酿造 Arduino 控制面板，`brewery` 类唯一沾边件）→ 只记思想：Herms 糖化三段温控+HMI 面板结构，不入队。
- **无证拒收（零代码零下载）3**：
  - `yagmur-kaya/CIP-Industrial-Cleaning-System-PLC` —— **7 个真 ST**（`FB_HeaterControl.st`/`FB_Motor_V2.st`/`FB_ValveWithAlarm.st`/`Enum_CIP.st`），全树 **0 个 LICENSE/COPYING** → unknown，拒收。**这是④啤酒 CIP 族"真件存在但无证"的首个实证**（此前 10 轮判真空）。
  - `NishaliniBA/PLC-integration-with-AMR`（3 entries / 0 ST）、`EricRan616/multi_agent_amr_system`（23 entries / 0 ST）、`tinic/NitrogenGenerator`（NOASSERTION，C）
- **API 误判复查**：本轮 0 例绿→GPL 反转（R86/R88 同型未复现）；`Doubleu89/PLCduino` 为 API 直报 GPL-3.0，非误判。
- `code_excerpt` 全 257 行 **null**；红区源码 0 字符入队；tar.gz 已删（保留 2 个小型 ST 证据 JSON）。

## 7. 队列前后

| 项 | 前（R91 终态） | 后（R92） |
|---|---|---|
| 总行数 | 251 | **257** |
| 有效（status≠dropped） | 251 | **251**（+4 绿 −0；2 dropped 为工具垃圾行留证） |
| 严格存活（排除 rejected） | 243 | 243 |
| 绿 / 黄 / 红 | 189 / 62 / 0 | **191 / 60 / 0**（有效口径）；严格口径 183/60/0 |

## 8. 溯源映射（队列条目 → 建议映射族）

- `FB_DL_CoffeeBeanDosing` → **④啤酒酿造**（投料计量/料仓余量子项；**非**糖化/发酵/CIP 本体）
- `FB_DL_MachineStatusFSM` → 通用（可服务 ④ CIP 步骤机、① AMR 状态机）
- `FB_DL_CycleTimeJitterStats` → 通用支撑（②③工艺周期监控可用）
- `FB_DL_ByteRingBatchFill` → 通用支撑（数据采集缓冲）
- **①②③ 三族本体 ST 实件 = 0，全 clean-room 自研**（①运动学 ②铝电解槽 ③玻纤拉丝，本轮 18 次检索式全部 0 有效命中）
