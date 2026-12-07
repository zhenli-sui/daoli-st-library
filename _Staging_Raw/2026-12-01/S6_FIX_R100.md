# S6 修复 R100

- 修复人：S6 缺陷修复官（道莅工业代码库工厂 v2.0.0 七席之一）
- 批次：R100（R99 断轮抢回），缺陷单来源 = `S4_VERDICT_R100.md` + `S5_REVIEW_R100.md`
- 口径：**只按缺陷单定点最小干预，4 件 FB 函数体 86 处引用（20/21/24/21）一处未动**；未整文件重写
- 声明：**本报告全部结果为 S6 自查，不构成裁决**；是否入库由 S4（`--no-cache` 重跑 L2）+ S5 复裁决定
- 自查命令（工作目录 `C:\Library`，全部用相对路径）：
  - `python _tools/l2_check.py <5 件相对路径> --no-cache --out _Staging_Raw/2026-12-01/_s6_l2_R100.json`（串行 jobs=1）
  - `python _tools/dl_gate.py --file <相对路径>`
  - `python _tools/r19_gate.py <5 件相对路径> --json _Staging_Raw/2026-12-01/_s6_r19_R100.json`

| 文件 | 缺陷 | 改动位置 | 改动摘要 | 自查 l2 | 自查 dl_gate | 自查 r19 |
|---|---|---|---|---|---|---|
| `DL_Process/FB_DL_FgdAbsorberLevelSeq.st` | A（E048 / F_DECL_MISSING） | 声明区 L99；段 9 L257-259 | VAR 新增 `_ePhase : E_DL_FgdLvlPhase := eFgdLvlIdle`（类型+初值照抄），出口 `ePhase` 引脚名与初值保留，段 9 单点映射 `ePhase := _ePhase;`；函数体 20 处引用零改动 | rc=0 PASS | PASS（PASS 1 / MAJOR 0 / BLOCK 0） | PASS |
| 同上 | B（REAL 设定值漏闸） | 段 1 L112-118；新增组态闸 L233-242；迁移闸 L163 | `fLvlFillDoneM`/`fLvlLowM` 并入非有限双判并追加配比 `fLvlLowM < fLvlFillDoneM`；不成立 → `16#0001_04C0` 故障相 + 双出阀出口写 FALSE；空闲相进 Fill 的迁移闸补 `bCfgFin` | rc=0 PASS | PASS | PASS（原 2 条 `R19_NF_UNGUARDED` 已清） |
| 同上 | C（eWait 相无超时出口，R98） | 入参 L83；实例 L104；IN 刷新 L123；Hold 分支 L187-196；段 4/5 注释 L134/L146-147 | 新增 `tHoldTimeout : TIME := T#10M`、`tonHoldTo`；`IN := (相=Hold) AND bEnable AND NOT _bFaultLatch`；超时 → 停泵+关阀+锁 `16#0001_04BF` 进故障相；撤使能/复位同拍撤 IN（相离 Hold 且 `_bFaultLatch` 落 → ET 清零），段 4/段 5 注释按 R20 逐域写明 | rc=0 PASS | PASS | PASS |
| `DL_Process/FB_DL_CokeOvenPushSeq.st` | A | 声明区 L75；新增段 8 L211-213 | 同 A 方案，函数体 21 处引用零改动 | rc=0 PASS | PASS | PASS |
| `DL_Process/FB_DL_OilRefineryBatchSeq.st` | A | 声明区 L85；新增段 8 L246-248 | 同 A 方案，函数体 24 处引用零改动 | rc=0 PASS | PASS | PASS |
| `DL_Device/FB_DL_IceHarvestSeq.st` | A | 声明区 L81；新增段 8 L219-221 | 同 A 方案，函数体 21 处引用零改动 | rc=0 PASS | PASS | PASS |
| `DL_Process/FC_DL_OilFfaNeutralizationCalc.st` | D（头注算例 10×） | 头注 L14 | `= 14.18 kg/h` → `= 141.8 kg/h`（仅注释，代码零改动） | rc=0 PASS | PASS | PASS |

四件 FB 另各有头注同步：错误码表（Fgd 增 04BF/04C0 + R90 反证句）、量纲/双窗配比（Fgd 增 `tHoldTimeout` 与 `fLvlLowM < fLvlFillDoneM`）、红线自检行、修订历史一行。头注改动均为「实现变了头注必须跟着变」，不含语义新增。

## 缺陷 A 方案选择与理由

**方案：保留出口 `ePhase` 引脚名，把 `_ePhase` 作为内部量声明进 `VAR`（类型与初值照抄），CASE 之后单点映射 `ePhase := _ePhase;`。**
（即缺陷单两个选项之外的第三种：既不改 86 处引用，也不动引脚名。）

**理由一行：四件件内已有 `_bDoneI→bDone`、`_uFaultCode→uErrorId` 两条同构两段式映射，相量走同一范式，86 处引用与出口契约两全、对外接口零变更。**

判断依据（按缺陷单要求给出「有无真实相角出口需求」的结论）：**有，且必须保留**——
① 四件头注均把 `ePhase` 写成「当前相（R21 安全侧初值）/ Current phase」，`:= e*Idle` 初值就是 R21 安全侧语义，删掉出口等于砍掉 HMI 唯一的相显示；
② S5 §2.1① 的出口取证表把 `ePhase` 零赋值列为 L4 命中项，修法必须让该出口真正被赋值；
③ 因此不走「纯改名成 `_ePhase`」：出口量以 `_` 开头违反本库出口命名约定，且与 S5 系统 C 建议新增的「出口量标识符不得以 `_` 开头」断言直接冲突；
④ 也不走 S4 建议的反向替换（函数体 86 处 `_ePhase`→`ePhase`）：那会把 `_` 前缀的内部量规范（R21）整体推翻，且 diff 从「1 行声明 + 1 行映射」放大到 86 行，违反最小干预与可逐行审读要求。

## 出口赋值序列复查（R22：后段无条件赋值不得覆盖前段使能/故障门）

逐件逐个 `VAR_OUTPUT` 核过（脚本取证 + 人工读）：

| 件 | 出口 | 赋值点 | 结论 |
|---|---|---|---|
| Fgd | `ePhase` | L259 单点（CASE 之后，每条路径必执行） | ✅ 全路径覆盖 |
| Fgd | `bCmdFeedValve` / `bCmdPump` | 11 / 12 处，CASE 五个相标签各写 + ELSE 写 + 段 7 两个故障块写 | ✅ 每条路径有赋值，故障侧写 FALSE |
| Fgd | `bDone` | L129（`_bDoneI` 两段式映射，段 3 前置） | ✅ 沿用原范式，未被后段覆盖 |
| Fgd | `bError` | L139 复位清 + L178/194/215/229/238/246 各故障分支置 | ✅ 故障码后 3 行内配对（R45） |
| Fgd | `uErrorId` | L222 故障相分支 + L254 段 8 条件回放 | ✅ 双写点互斥（沿用既有 m7 范式，见未处理项） |
| Fgd | `nCycleCnt` | L140 复位清 / L150 撤使能清 / L205 完成增量 | ✅ R20 齐全 |
| Coke | `ePhase` | L213 单点 | ✅；`bCmdPush/bCmdCoal/bCmdLeveller` 各 9 处覆盖全相 + ELSE；`bError` 6 处；`uErrorId` L183/208；`nCycleCnt` L106/115/169 |
| Oil | `ePhase` | L248 单点 | ✅；四指令各 10 处；`bError` 7 处；`uErrorId` L216/243；`nBatchCnt` L118/127/201 |
| Ice | `ePhase` | L221 单点 | ✅；三指令各 9 处；`bError` 6 处；`uErrorId` L191/216；`nCycleCnt` L114/123/177 |

- 后段无条件赋值仅 `ePhase := _ePhase`（段 9）与 `bDone := _bDoneI`（段 3）两处，二者均为状态/脉冲映射，**不触碰任何使能门与故障门**，R22 无覆盖风险。
- 四件 `CASE` 标签均覆盖该件枚举全部成员（含 `*Fault`）且均带 `ELSE`，无「枚举成员落 ELSE 被兜底码覆盖」形态（FB32-5）。
- 结构闭合：4 件 FB + 1 件 FC 的 `FUNCTION_BLOCK/END_FUNCTION_BLOCK`、`VAR/END_VAR`、`CASE/END_CASE`、`IF/END_IF` 全部配平（dl_gate 结构性判据 0 报）；本批无 `METHOD`，不涉 `END_METHOD`。

## 未处理项（明确不做，交 S0/S5 定）

1. **4 件 FB 共 12 个故障码 CLASH**：派单明令「本单不处理，S0 下轮定调」，一字未动（`0301-0304 / 0401-0405 / 0501-0506 / 0601-0605` 原样）。
2. **新增码 04BF / 04C0 属临时派号**：`0001_` 段 03xx 子带实扫 `0300~03FF` **零空槽**；`0305` 被 `DL_MathData/FC_DL_LwordToLrealChk.st` 头注声明「预留禁用（故障级，不得挪用）」、`0306` 被 `DL_Base/FB_DL_FirstOutLatch.st` 占用（源数量越界）。故按实战规则 13「子带耗尽开新子带、禁回填他人预留碎片」占用 `04BF/04C0`，并在头注写明「随本轮 4 件整体码位重排由 S0 收口」。**派号终裁权仍在 S0。**
3. **S5 M1 的「合法域内按 MIN/MAX 钳位」半句未做**：本席改为「配比不成立即进故障相」，不做静默钳位——组态错经钳位后仍按错值运行，且静默钳位会让现场看不到组态错。若 S5 坚持两级回退（R117），请复裁时指明目标常量。
4. **S5 M2 的「液位跌破建液位判据回 Fill」第二出口未加**：本单缺陷 C 只授权加 TON 超时；R98 已由「许可成立 + 许可超时」两条满足。回差回填属新增工艺行为（会产生 Fill/Hold 之间振荡），需 S0 定口径后再加。
5. **S5 m7（`uErrorId` 双写点、进故障相那一拍留 1 拍窗口）未修**：新增 04BF/04C0 分支沿用同一既有范式（内 CASE 分支置码 / 段 7 置码，次拍由故障相回放），窗口未扩大，未新增写点。属 S5 缺陷单条目，请 S0 另行派单。
6. **S5 m9（TIME 配比仅头注、无运行时配比闸）未加**：本单缺陷 C 未授权新增 TIME 组态闸；本次只在头注补齐 `tHoldTimeout` 的配比句（R100 规则 26 的头注要求）。
7. **S5 m4 的第二半句（`FC_DL_OilFfaNeutralizationCalc.st` 头注 L8-9 公式 `FFA%` 二义）未动**：本单缺陷 D 只授权改算例量级，公式行一字未动，建议下轮合并处理。
8. **缺陷单文字与实际数值方向相反（必须复核的一笔）**：缺陷单写「头注写 `141.8`，正确应为 `14.18`」，实测头注 L14 原为 `= 14.18 kg/h`，正确值为 `141.8`（`10000×0.02×(40/282)/0.2 = 141.84`，与实现 L87-88 一致、与 S5 M4 一致）。本席按算术与 S5 M4 结论把 `14.18 → 141.8`，**不是**按缺陷单字面反向改。请 S4/S5 复核该笔方向。

## 本轮修复暴露的写作模式问题（供 S0 写进化账本）

**同一个模板把「出口量」和「相内部量」两套命名写在同一件里（声明按出口规范写 `ePhase`、正文按内部量规范写 `_ePhase`），而 L1 的 F 检只做单向核对「引用必有声明」、`OUT_NO_ASSIGN` 又被「声明带初值」短路，于是同一生成路径批量产出 4 件同构缺陷且双闸同时放行。真正缺的不是"再读一遍"，而是两条机检：① 声明↔引用双向集合核对（声明有引用 / 引用有声明，任一方向落空即 BLOCK）；② 生成期断言「`VAR_OUTPUT` 标识符禁 `_` 前缀」+「带初值的出口仍须在函数体有赋值」。**

## 一句话结论

**5 件缺陷（A×4 同根因、B、C、D）全部定点修完，逐件自查 l2 rc=0 / dl_gate PASS / r19 PASS（Fgd 原 2 条 `R19_NF_UNGUARDED` 已清），86 处函数体引用与 4 件对外引脚名一字未改；不自裁 PASS，请 S4 用 `--no-cache` 串行重跑 4 件 FB + 1 件 FC 复裁，请 S5 复检新增 04BF/04C0 两码的派号口径与上述 8 条未处理项。**
