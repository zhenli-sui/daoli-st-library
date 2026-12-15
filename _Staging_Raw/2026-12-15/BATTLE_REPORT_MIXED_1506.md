独立语义净增 +300（A 开源 0 / B C2ST 0 / C 虚拟场景 210 / D AUTHOR 90 / 存量 0）
T2+ 占比 89.5%（T3 2 / T2 29,687 / T1 1,671 / T0 1,808）
桶增量 B1+251 B2+0 B3+0 B4+9 B5+37 B6+0 B7+0 B8+3
死链 0 ｜ 重复 0（本轮新增 0 重复组；历史重复组 397 / 虚增 624 未变） ｜ 三方对账 OK（registry 33,168 ≡ 可读 33,168）
班次 3 班 ｜ 累计 300 件 ｜ 单班均耗 1.3 min

## 一、分路径报数（3 班合计）
- A 开源收集：**0**（`C:\Library\_oss_cache` 目录不存在，0 仓 0 源文件，无行业专用仓可 probe，不硬凑）
- B C2ST：**0**（台账 ready 22 条无本地源文件；4 个本地仓的 8 份 DRAFT 主题 Mdh6/SCurve7/MotionProfile/Rot3 经查 9/9 已在库，0 命中域=0，草稿不计产出）
- C 虚拟场景：**+210**（3 班 × 70，`origin=scenario-synth`，`_r232_pool.json` C 池预筛幸存）
- D AUTHOR 主创：**+90**（3 班 × 30，`origin=original-author`，沿用 R237 的 14 族 × 20 协议语境池）
- 存量补登：0

## 累计（口径：unit_audit 实测独立语义）
- 独立语义 32,244 → **32,544**（+300）｜ registry 32,868 → **33,168**（+300）｜ 可读 33,168 ｜ 死链 0
- 提示词给的 7,161 / 6,537 / 缺口 3,463 为 R179 旧值，实测落后约 2.5 万条，一律以 unit_audit 为准
- 四路径对账（three_path_stat）：A 2,307 / B 129 不变；C 23,523→23,733（+210）；D 6,894→6,984（+90）；合计 32,868→33,168
- 质量分档：T3 2 / T2 29,687 / T1 1,671 / T0 1,808；T2+ 89.5%（以 registry 为分母，与历轮同径）
- 磁盘 3.96→3.7 GB（可用 3.7 GB，>1.2 GB）未节流 ｜ 未遇 429 ｜ 护栏 rc=0 写锁 MIXED（pid 6672）｜ 收尾 --post 删锁
- 终止：① 累计净增 ≥300 达成（3 班后收工，总耗时约 3.8 min < 90 min）

## 二、分班（每班独立过闸、独立记账）
| 班 | 件数 | 净增 | C | D | 编译 | 换序 | 负向 | 双实现 worst rel | aux | 登记 skip | 撞名跳过 | 耗时 |
|---|---:|---:|---:|---:|---|---|---|---|---|---:|---:|---:|
| 班1 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 5.40e-15 | 100 项 0 越界 | 0 | 238 | 77.5 s |
| 班2 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 2.98e-15 | 100 项 0 越界 | 0 | 266 | 72.8 s |
| 班3 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 1.26e-14 | 100 项 0 越界 | 0 | 253 | 73.8 s |
| **合计** | **300** | **+300** | **210** | **90** | 300/300 | 24/24 | 12/12 | ≤1.26e-14 | 300 项 0 越界 | 0 | 757 | 1.3 min/班 |

## 三、C 虚拟场景（+210）
- 每班从 `_r232_pool.json` C 池按 md5(name+班次) 重排逐条过 `GT.collide` 三层闸（L1 key 全等 / L2 去前缀同名 / L2b 子串 / L3 tags 交集≥2），命中跳过（三班共跳 573）
- 每件 = 具体设备+工况 + 可复算工程公式 + 脚本算出的唯一验收向量；同族主值全库互异（`_r238_used.json` 续 R237 去重集）
- 落子库：DL_Machine 64 / DL_Power 33 / DL_Building 30 / DL_Water 24 / DL_Semi 22 / DL_Metall 16 / DL_Mining 14 / DL_Chem 7（含 D 件）
- 写盘前目标路径已有文件先 `cp` 到 `_Staging_Raw/2026-12-15/_prewrite_backup/`；班间重名 0；登记前二次查重 skip 0

## 四、D AUTHOR 主创（+90）
- 沿用 `_r237_dcat.py`：14 族 × 20 协议/场景语境（`_r226_catalog.DOMS`）= 280 候选，本班取 90（每班 30），累计 180/280，余 100 可续
- 族：DerivFilterOut / BumplessIntPreset / WindupBackcalcStep / SifPfdAvg / DiagCoverageRate / MaintMttrHours /
  MaintBacklogHours / HealthIndexWeighted / AlarmRatePer10Min / FrameBudgetMargin / ProtocolRetryBudget /
  RingBufferFillPct / SchedSlackMs / BatchYieldPct；子库 DL_Diag 38 / DL_Control 20 / DL_Comm 14 / DL_Base 10 / DL_Batch 8
- 每件协议语境不同（Modbus RTU/TCP、PROFIBUS DP/PA、CANopen、EtherCAT、PROFINET、OPC UA、MQTT、BACnet、DNP3、
  IEC 61850、HART、S7、FINS、MC、EtherNet/IP、CC-Link、串行链路、现场总线），文件头写明工程差异点

## 五、质量闸（逐件，禁止整批结论）
- `plc --check iec_std_stub.st <绝对路径>`，stdout+stderr 同读剥 ANSI 后按 error 行+┌─ file:line 配对；
  PASS=rc0 且无 error[ 且 >400 B；编译单进程 jobs=1；三班 300/300 PASS（24 s/班）
- 换序复测每班抽 8 件换参数顺序重编（三班 24/24 一致，无整批作废）；负向对照每班 4 件（12/12 按预期判错：E048 / E007 / E004 / E006+E007）
- 数值回代 300/300：主/次双实现一致（worst 1.26e-14）、aux 300 项（rAuxV 量纲区间）零越界、头注释 0 不符、同族主值重复 0
- 无依赖闭包件（全部仅依赖 IEC 61131-3 标准函数的纯 FC），无需带依赖文件同编

## 六、归桶与卡点
- 桶增量 B1+251 B4+9 B5+37 B8+3；B5 来自 D 路 Diag/Maint/Health/Alarm 命名件 37；B4 由 D 路通信命名件 9；
  DL_Control/DL_Batch/DL_Semi 等不在 base map → 默认 B1（未改名蒙混）
- 剩余缺口：B2 -71 / B4 -113 / B5 -172 / B8 -24（B1/B3/B6/B7 已超额）
- 卡点：A 路 `_oss_cache` 0 仓、B 路 C2ST ready 无本地源且 8 份 DRAFT 主题全在库 → 两路结构性 0；
  C 池余 11,148 可续；D 池余 100（约 3 班）可续；禁止改名凑数
