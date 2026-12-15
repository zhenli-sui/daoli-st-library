独立语义净增 +300（A 开源 0 / B C2ST 0 / C 虚拟场景 210 / D AUTHOR 90 / 存量 0）
T2+ 占比 89.4%（T3 2 / T2 29,387 / T1 1,671 / T0 1,808）
桶增量 B1+264 B2+0 B3+0 B4+7 B5+25 B6+0 B7+0 B8+4
死链 0 ｜ 重复 0（本轮新增 0 重复组；历史重复组 397 / 虚增 624 未变） ｜ 三方对账 OK（registry 32,868 ≡ 可读 32,868）
班次 3 班 ｜ 累计 300 件 ｜ 单班均耗 1.1 min

## 一、分路径报数（3 班合计）
- A 开源收集：0（`_oss_cache` 目录不存在，0 仓 0 源文件，无行业专用仓可 probe，不硬凑）
- B C2ST：0（台账 ready 22 条，无本地可用源文件，候选域均已在库；草稿不计产出）
- C 虚拟场景：**+210**（3 班 × 70，`origin=scenario-synth`，`_r232_pool.json` C 池预筛幸存）
- D AUTHOR 主创：**+90**（3 班 × 30，`origin=original-author`，本轮新建 14 族 × 20 协议语境，见第四节）
- 存量补登：0

## 累计（口径：unit_audit 实测独立语义）
- 独立语义 31,944 → **32,244**（+300）｜ registry 32,568 → **32,868**（+300）｜ 可读 32,868 ｜ 死链 0
- 提示词给的 7,161 / 6,537 / 缺口 3,463 为 R179 旧值，实测落后约 2.6 万条，一律以 unit_audit 为准
- 四路径对账（three_path_stat）：A 2,307 / B 129 / C 23,313→23,523（+210）/ D 6,804→6,894（+90）；合计 32,568→32,868
- 质量分档：T3 2 / T2 29,387 / T1 1,671 / T0 1,808；T2+ 89.4%
- 磁盘 4.06→3.8 GB（>1.2 GB）未节流 ｜ 未遇 429 ｜ 护栏 rc=0 写锁 MIXED ｜ 收尾 --post 删锁
- 终止：① 累计净增 ≥300 达成（3 班后收工，总耗时约 3.4 min < 90 min）

## 二、分班（每班独立过闸、独立记账）
| 班 | 件数 | 净增 | C | D | 编译 | 换序 | 负向 | 双实现 worst rel | aux | 登记 skip | 撞名跳过 | 耗时 |
|---|---:|---:|---:|---:|---|---|---|---|---|---:|---:|---:|
| 班1 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 1.57e-15 | 100 项 0 越界 | 0 | 56 | 67 s |
| 班2 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 5.07e-14 | 100 项 0 越界 | 0 | 71 | 67 s |
| 班3 | 100 | +100 | 70 | 30 | 100/100 | 8/8 | 4/4 | 5.21e-16 | 100 项 0 越界 | 0 | 64 | 67 s |
| **合计** | **300** | **+300** | **210** | **90** | 300/300 | 24/24 | 12/12 | ≤5.07e-14 | 300 项 0 越界 | 0 | 191 | 1.1 min/班 |

## 三、C 虚拟场景（+210）
- 每班从 `_r232_pool.json` C 池按 md5(name+班次) 重排逐条过 `GT.collide` 三层闸（L1 全等 / L2 去前缀 / L2b 子串 / L3 tags 交集≥2），命中跳过
- 每件 = 具体设备+工况 + 可复算工程公式 + 脚本算出的唯一验收向量；同族主值全库互异（`_r237_used.json` 续 R236 去重集）
- 落子库：DL_Machine 69 / DL_Power 44 / DL_Building 36 / DL_Mining 14 / DL_Metall 13 / DL_Water 13 / DL_Semi 11（含 D 件）
- 写盘前目标均为新件，`_Staging_Raw/2026-12-15/_prewrite_backup/` 已建；班间重名 0；登记前二次查重 skip 0

## 四、D AUTHOR 主创（+90，本轮新增产能）
- 新建 `_r237_dcat.py`：14 族 × 20 协议/场景语境（`_r226_catalog.DOMS`）= 280 候选，三层撞名 0 命中全幸存
- 族：DerivFilterOut（不完全微分）/ BumplessIntPreset（无扰切换积分预置）/ WindupBackcalcStep（反算抗饱和）/
  SifPfdAvg（1oo1 PFDavg）/ DiagCoverageRate / MaintMttrHours / MaintBacklogHours / HealthIndexWeighted /
  AlarmRatePer10Min / FrameBudgetMargin（帧预算）/ ProtocolRetryBudget（重发预算）/ RingBufferFillPct（回绕占用率）/
  SchedSlackMs（调度裕度）/ BatchYieldPct（批收率）；子库 DL_Control 18 / DL_Diag 35 / DL_Comm 12 / DL_Base 18 / DL_Batch 7
- 每件协议语境不同（Modbus RTU/TCP、PROFIBUS DP/PA、CANopen、EtherCAT、PROFINET、OPC UA、MQTT、BACnet、DNP3、
  IEC 61850、HART、S7、FINS、MC、EtherNet/IP、CC-Link、串行链路、现场总线），文件头写明工程差异点
- **自纠 2 处**：`SEL(cond, 假值, 真值)` 极性写反（ProtocolRetryBudget / RingBufferFillPct）→ 族自检双实现 rel=1.0 拦下，
  改式后复检 rel=0；写盘前 14 族全部 rel≤1.8e-16、aux 区间 OK

## 五、质量闸（逐件，禁止整批结论）
- `plc --check iec_std_stub.st <绝对路径>`，stdout+stderr 同读剥 ANSI 后按 error 行+┌─ file:line 配对；
  PASS=rc0 且无 error[ 且 >400 B；单进程 jobs=1；三班 300/300 PASS（22 s/班）
- 换序 8 件/班（24/24 一致）；负向 4 件/班（12/12 按预期判错：E048 / E007 / E004 / E006+E007）
- 数值回代 300/300：主/次双实现一致（worst 5.07e-14）、aux 300 项零越界、头注释 0 不符、同族主值重复 0
- 无依赖闭包件（全部仅依赖 IEC 61131-3 标准函数的纯 FC），无需带依赖文件同编

## 六、归桶与卡点
- 桶增量 B1+264 B4+7 B5+25 B8+4；B5 由 D 路 Diag/Maint/Health/Alarm 命名的 25 件补齐，B4 仅 FrameBudgetMargin 7 件
  （`protocol` 不在 unit_audit B4 关键词表 → ProtocolRetryBudget 落 B1，未改名蒙混）；DL_Control/DL_Batch 不在 base map → 默认 B1
- 剩余缺口：B2 -71 / B4 -113 / B5 -172 / B8 -24（B1/B3/B6/B7 已超额）
- 卡点：A 路 `_oss_cache` 0 仓、B 路 C2ST ready 无本地源仍为两路结构性 0；D 新池 280 用 90 余 190 可续（下轮可继续 D 补 B4/B5）；
  C 池余量充足；禁止改名凑数
