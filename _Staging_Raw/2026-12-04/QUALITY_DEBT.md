# 质量欠账 / QUALITY_DEBT · 2026-12-03（R121 MAINTAIN 立账）

口径：标准 v2 第三节。T0 不计入 10,000 目标，本清单是「已计入规模但质量不达标」的欠账，
30 天内补到 T2；逾期未补者从对外口径中剔除。

## 一、T0 缺溯源 1,134 件（本轮最大欠账）
- 现状：参数说明已由 R121 批量补齐（1,111 件），T0 的剩余原因**全部集中在「无法说明来源」**。
- 为什么不能靠脚本补：溯源是事实陈述，写「道莅自研」而无依据即伪造；写「开源导入」而无仓库/许可证即违规（铁律 7）。
- 补法（30 天内）：按 `category` + 名称前缀（Osc/Axc/APLC/Trs/Fsc…）回溯上游仓库 → 核许可证 → 写入 `origin.mode` / 上游 POU / 许可证 → 重跑 catalog_gen。
- 明细：`_docs/UNIT_AUDIT.json` 中 `_tier == "T0"` 的条目。

## 二、编译缺陷 40 件
- 清单与根因：`DIAG_DEFECTS_R121.md` 第一节。其中 12 件（E004）为闸门口径问题，改 `gate_mode` 即消账，不需改代码。
- 22 件（E034）需去 `CONSTANT` 修饰 + 头注声明；6 件（rc101）需改写 `STRING(STRING_LENGTH+1)`。

## 三、示例缺陷 16 件（抽检样本 30 中）
- 根因是 `catalog_gen` 两个工具缺陷（调用名取文件名、返回类型硬编码 BOOL），修工具后重抽即可，不必逐件改用例。

## 四、未清的旧债（跨轮，需点名）
- `st_repo_queue --max-kb` / 小仓优先：第 8 轮未修，导入线实质停摆。
- `st_harvest_repo` 落盘不分流（FAIL 件直接落到类别目录）：散件池 1,015 件的来源，第 4 轮未修。
- POU 名与文件名政策（2,194 件）：本轮首次量化，未处置。

## 五、R126 AUTHOR 班新增（2026-12-03 20:xx）
- **存量示例缺陷 4 件**（随机回归 40 件中 14 失败，其中 4 件为独立根因；其余 10 件同属 POU 名≠文件名）：
  1. `FC_DL_ChecksumSum64`：形参为 `ARRAY[*] OF LWORD`（可变数组），catalog_gen 生成 DINT 实参 → E037。生成器需支持 ANY/可变数组，或该件改用定长数组签名。
  2. `FB_DL_WaferCoolChuck`：依赖 `I_DL_VacuumGenerator` 接口未并入编译单元 → E052。需 bundle 声明。
  3. `FB_DL_ElMutingGantry`：依赖 `FB_DL_SignalDebounce` 未并入编译单元 → E052。需 bundle 声明。
  4. `FB_DL_PhaseNeutralImbalance`：**真实代码缺陷**，`bImbalPct` 未声明 → E048。交 S6 定点修。
- 本轮新件无欠账：30/30 为 T2（溯源 + 参数说明 + 示例 + 扫描周期 + 环境）；测试状态一律「待执行」。
- 散件池 971 件未登记（磁盘 5,177 − 登记 4,206），待 tidy 分批（单轮删除闸 ≤45）。


## 六、R128 AUTHOR 班（2026-12-03 22:xx）
- **本班新件无质量欠账**：30/30 为 T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境兼容），
  测试状态一律「待执行」，未把计划写成通过。
- **存量示例缺陷（随机 20 抽检 DL_MathData，16 PASS / 4 失败，均非本班新件）**：
  1. `FC_DL_ArrayFindNearest` / `FC_DL_ArrayFindAll`：`catalog_gen` 只给 3 个实参，POU 需要 10/9 个 → E032（工具类，建议按真实形参名逐参数生成，不做位置传参）。
  2. `FC_DL_ComplexConj`：4 个实参 vs 2 个形参 → E032（同上，属生成器具名实参未覆盖的复合类型形参）。
  3. `FC_DL_Crc16Generic`：`ARRAY[0..DL_CRC_BUF_MAX] OF BYTE` 赋值给同型数组 → E037（同长度可变边界数组赋值限制，需改用逐元素 COPY 或改定长签名）。
- 子库抽检另一侧：`DL_Process` 20/20 PASS，说明生成器对"定长数组 + 标量形参"已稳定。

---

# R130（2026-12-04 AUTHOR 班）追加

## 一、本班新增欠账：0
- 31 件全部 T2 起（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境），无一进入 T1/T0。
- 无导入件（三仓探针 0 候选 / 1 仓下载失败），故无「导入批 T1 记债」。

## 二、存量欠账状态（未动，转 MAINTAIN 班）
- T0 1,142 件（占 registry 26.4%）：原因仍是「无法说明来源」，不能靠脚本补，需回溯上游仓库核许可证。
- T1 1,326 件：参数说明齐、缺示例/环境，catalog_gen 可批量升档。
- 缺口：T0+T1 = 2,468 件，是 10,000 目标最大的质量风险面，已连续 9 轮未动。

## 三、存量示例抽检债（R126~R129 已记，本班未复抽）
- 已知根因：可变数组形参 ARRAY[*]、具名实参不符（E032）、数组整体赋值（E037）、真实未定义符号各若干件。
- 本班新件示例 31/31 联合编译通过，不新增该类债。

## 四、导入线（结构性）
- `repo_queue.jsonl` 余 145 条全部为 docs/awesome-list/dotfiles 类仓，实测 3 仓 0 件；
  `--grow` 已连续多轮 added=0。**供应池实质枯竭**，导入线无法再作为独立产能来源。
- 处置建议：把 IMPORT 班时段整体并入 AUTHOR/MAINTAIN，或换供料源（GitHub 定向搜索 ST 关键词）。

## R131 新增欠账（导入线）

| 件名 | 目录 | 档 | 问题 | 处置 |
|---|---|---|---|---|
| FC_DL_RTMFGetCompany | DL_Base | T0 | 纯 getter（取公司名），无参数说明与示例；且为 F_GETCOMPANY 族第 13 个副本 | 已登记 origin.variant_of=FC_DL_FscFGetCompany，不计净增；不补 T2（纯 getter 无工程语义） |
| FC_DL_RTMFGetTitle | DL_Base | T0 | 同上（F_GETTITLE 族第 13 个副本） | variant_of=FC_DL_FscFGetTitle |
| FB_DL_RTMFBTimer | DL_Base | T1 | 薄封装定时器，与 FB_TIMER 族 2 件同源 | variant_of=FC_DL_RtnFBTimer；30 天内补参数说明或直接并档 |

## R132 新增欠账

本班新增 0 条。30 件新件均自带溯源、参数说明、调用示例、扫描周期与环境兼容说明，全部达 T2。
存量欠账不变（T0 1,146 件待 MAINTAIN 班补溯源；散件 ≈981 待 tidy）。

## 结构性债（导入线）

R132 开局三仓探针（AixOCAT / nautilus / SRCI_CLIENT_PLC）主语言均为非 ST（VB.NET / Go / Smalltalk），
导入线已连续 3 班净增 0。建议：后续 IMPORT 判定改为「先按 norm_key 预筛上游 POU 名，再决定是否下载」，
否则队列计数会持续误触发 IMPORT 班、每班浪费 20~30 分钟探仓。

## 第七节｜AUTHOR-R133（2026-12-04 03:00）
- 本班新增欠账 **0**：30 件全部达 T2（溯源+参数说明+调用示例+扫描周期+环境兼容），无 T1 件入库。
- 示例由 catalog_gen 生成并联合编译 30/30 PASS；测试状态一律「待执行」，未出现「计划当通过」。
- 结构性债（不变，非本班产生）：① 导入线连续 4 班净增 0（供应池已枯竭，均为非 ST 主语言仓库）；
  ② T0 1,146 件待 MAINTAIN 补溯源；③ 盘上 968 件未登记散件待 tidy（单轮删除闸 ≤45）；
  ④ 第四方 _CATALOG 按文件建条目，与独立语义口径偏差挂账（R121 起）。

## R134（2026-12-04 04:0x，AUTHOR 班）
- 本班新增欠账 **0**：30 件全部为 T2（溯源+参数说明+示例+扫描周期+环境兼容齐备）。
- 测试状态一律「待执行」，未把测试计划写成通过。
- 结构性继承债（非本班产生）：T0 存量 1,146 件待 MAINTAIN 补溯源；导入线连续 6 班枯竭，B1/B2/B3/B6 收口无外部来源。

## 第八节 · AUTHOR-R136（2026-12-04 06:00）

- **本班新增欠账 0**：30 件全部 T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 运行环境五要素齐备），
  无 T1 件、无导入件，故不产生新的补档任务。
- 存量欠账不变：T1 1,327 件、T0 1,146 件（多为早期批次），仍按 30 天窗口分批补溯源与参数说明。

## 第七节 · AUTHOR-R137（2026-12-04 07:0x）
- 本班新增 30 件全部 ≥T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境说明），新增欠账 0。
- 已知薄弱项（非欠账，登记备查）：CANopen SYNC 周期用 INT 毫秒，周期 >32,767 ms 会溢出，
  本班已在头注声明周期上限，后续若做长周期场景需改 DINT。

## 第八节 · AUTHOR-R138（2026-12-04 08:2x）
- 本班新增 30 件全部 >=T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境说明），**新增欠账 0**。
- 已知薄弱项（登记备查，非欠账）：
  - FC_DL_J1939SpnExtract 位长上限 31（DINT 无法无损承载 32 位无符号），超长字段需分段取。
  - FB_DL_J1939TpDtReassemble 窗口 56 字节（8 包），更长报文需上层分段续收。
  - FB_DL_MstpTokenStateMachine 的 T_no_token 只置标志，发 PFM 由 FB_DL_MstpPollForMasterSeq 承担。
- 存量抽检欠账：catalog_gen --gate 20 对本班所在子库抽检 DL_MathData 11/20、DL_Device 7/20，
  失败件均为存量，需 MAINTAIN 班登记缺陷交 S6 定点修。

## 第九节 · AUTHOR-R139（2026-12-04 09:2x）
- 本班新增 30 件全部 ≥T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境说明），**新增欠账 0**。
- 已知边界（登记备查，非欠账）：
  - `FC_DL_Iec61850MmsReadRequestBuild` / `MmsWriteRequestBuild` 的域/项名各限 56 字节（内容长度须留单字节短式），
    更长名称需改用长式长度扩展版；超出时返回 nErr=5 而非静默截断。
  - `FC_DL_Iec61850UtcTimeEncode` 秒字段以 DINT 承载，上限 2038-01-19；之后需换 UDINT 版本。
  - `FC_DL_Iec61850GooseHeaderBuild` 的 32 位序号以 DINT 正区间表示，超过 2147483647 需上层分段。
  - `FC_DL_CastingSandMetalRatioCalc` 已撤（与既有 SandToMetalRatio 同义），勿再以别的名字重写。
- 存量抽检：catalog_gen --gate 20 抽检 DL_MathData 16/20、DL_Process 18/20，失败件均非本班新增
  （本班 30 件联合编译 30/30 全过），计入存量缺陷待 MAINTAIN 班定点修。

## 第十节 · AUTHOR-R140（2026-12-04）

- 本班新增 30 件**欠账 0**：全部 ≥T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 运行环境逐件齐备），
  无 T1 导入件，无需 30 天补档。
- 测试状态统一「待执行（仅过静态编译闸）」，本班未做运行期核对，不虚报通过。
- 已知边界（已在件内声明，非缺陷）：
  - `FC_DL_PkgThetaJcCalc` 为一维串联**上界**估算，扩散角效应使实际 Rθjc 低 20~40%，不得替代 datasheet。
  - `FC_DL_PkgWarpageCalc` 为等厚双金属自由条近似，多层封装实测通常低 2~4 倍，验收以 JESD22-B112 实测为准。
  - `FC_DL_ModbusTcpStreamReassembler` 单次调用只产出一帧，调用方须循环至 bFrameReady=FALSE。
  - `FC_DL_PkgMsFloorLifeCalc` 的 MSL1 以 1.0E6 h 代表「不受限」，非真实时限。

## 十一、AUTHOR-R141（2026-12-04 11:05~12:50）
本班新增 30 件全部达 T2（溯源 + 参数说明 + 调用示例 + 扫描周期 + 环境说明），**欠账 0 件**。
已完成的自审修正（5 处，均在入库前改完）：
1. `FC_DL_PharmaAsepticVisibleParticleRate`：`bBiasWarn` 恒 TRUE 改为可计算的 `bSampleWarn`（<1000 瓶）。
2. `FB_DL_SimCycloneSeparator`：指数 2/3 分档事实写入头注（原写 1..5 连续）。
3. `FB_DL_SimCycloneSeparator`：删除无工程依据的 `rEffTotal`。
4. `FB_DL_SimTankBreathing`：累计量改内部累加器，不依赖 VAR_OUTPUT 保持语义。
5. `FB_DL_SimCrystallizer`：不饱和段成核/生长强制归零，避免负速率发散。
共同待办（非本班欠账）：30 件测试状态均为「待执行」，若升 T3 需补边界用例的实测记录。

## 十二、AUTHOR-R142（2026-12-04 12:00~12:2x）

**本班新增质量欠账：0 件。** 30 件全部 T2（溯源 + 参数说明 + 调用示例 + 环境说明 + 扫描周期）。

写盘前自审改正 6 处（均已落地，非欠账）：
1. `FC_DL_EnipCipAttrReplyLengthCheck`：服务数据 `1+4=5` 字节补成 6 属合规，原逻辑把补位当违规判失败 → 改为「逻辑长 + 至多 1 字节补位」上限（bOdd 降为提示位）。
2. `FC_DL_SimRangeBandJudge`：带外滞留区方向标错（5.98 判成 bUnderLo）→ 按 rHi−死区 / rLo+死区 切分方向。
3. `FB_DL_PharmaBioChromPoolCriteria`：起收门限用本循环峰值会自证（UV 上升时当前值恒等峰值 → 立即起收）→ 改上一循环学习峰值 + bNeedTeach。
4. `FB_DL_SimTestStepRunner`：停留时间按"每周期加常量"累计会系统性偏短 → 改时标差 + 余量结转 + 一次调用多步。
5. `FC_DL_PharmaBioKlaEstimate`：示例值未回算（197 → 实算 586 1/h）→ 已改正。
6. `FC_DL_PharmaBioAgitPowerCalc`：120 rpm 例子写了 240 rpm 的叶尖速度 → 改为 0.94 m/s。

结构性债（非本班产生）：导入线连续 11 班净增 0（89 仓均为 docs/非 ST 主语言/整库副本），
建议 IMPORT 配额降为每日 1 班探针；T0 1,146 件（28.2%）连续 7 班未降，需主动排 MAINTAIN。
未登记散件 998 件仍待 tidy（≤45/轮）。以上 30 件测试状态均为「待执行」，升 T3 需补实测记录。
