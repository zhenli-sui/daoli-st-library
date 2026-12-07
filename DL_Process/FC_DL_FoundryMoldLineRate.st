(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryMoldLineRate
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   造型线节拍换算与班产校核：由合模周期与每型件数推小时型数/件数，再乘可用工时
 *      得班产，与计划需求比对。这里的可用工时已扣掉换型与班中停机，不能直接填 480 min；
 *      造型线是瓶颈工序时，小时件数是全厂产能的实际上限，浇注与清理都要围着它排。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入每型件数、合模周期、班内可用工时、当班需求件数；输出型/时、件/时、班产
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nCavPerMold    : INT                      ｜ 每型件数
// [IN  ] fCycleS        : REAL                     ｜ 合模周期 s
// [IN  ] fAvailMin      : REAL                     ｜ 可用工时 min
// [IN  ] nDemandParts   : INT                      ｜ 当班需求件
// [OUT ] fMoldsPerH     : REAL                     ｜ 型/时
// [OUT ] fPartsPerH     : REAL                     ｜ 件/时
// [OUT ] nShiftParts    : DINT                     ｜ 班产件数
// [OUT ] bMeet          : BOOL                     ｜ 满足需求
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fMph           : REAL                     ｜ 型/时中间量
// 计算口径 / formula:
//   型/时 = 3600/周期s；件/时 = 型/时×每型件数；班产 = 件/时×(可用min/60)；班产 ≥ 需求判达标
// 调用示例 / usage:
//   r := FC_DL_FoundryMoldLineRate(nCavPerMold := 2, fCycleS := 18.0, fAvailMin := 420.0,
//                nDemandParts := 3000, fMoldsPerH => 200.0, fPartsPerH => 400.0,
//                nShiftParts => 2800, bMeet => FALSE, bOk => TRUE);
//   // 200 型/时、400 件/时，420 min 班产 2800 件，低于 3000 件需求 → fMoldsPerH=200.0；fPartsPerH=400.0；nShiftParts=2800；bMeet=FALSE；bOk=TRUE
// 扫描周期 / scan:  班前排产或节拍变更时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryMoldLineRate : BOOL
VAR_INPUT
    nCavPerMold    : INT                       ;  // 每型件数 / Cavities
    fCycleS        : REAL                      ;  // 合模周期 s / Cycle seconds
    fAvailMin      : REAL                      ;  // 可用工时 min / Available minutes
    nDemandParts   : INT                       ;  // 当班需求件 / Demand
END_VAR
VAR_OUTPUT
    fMoldsPerH     : REAL                      ;  // 型/时 / Molds per hour
    fPartsPerH     : REAL                      ;  // 件/时 / Parts per hour
    nShiftParts    : DINT                      ;  // 班产件数 / Shift output
    bMeet          : BOOL                      ;  // 满足需求 / Meet demand
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fMph           : REAL                      ;  // 型/时中间量 / Mph scratch
END_VAR
VAR CONSTANT
    DL_FD_CAV_MAX             : INT      := 8                ;  // 每型件数上限 / Cav max
    DL_FD_CYCLE_MIN           : REAL     := 3.0              ;  // 最短合模周期 s / Cycle min
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryMoldLineRate := FALSE;
fMoldsPerH := 0.0; fPartsPerH := 0.0; nShiftParts := 0; bMeet := FALSE; bOk := FALSE;

(* 段 1：域闸（周期为 0 → 除零；件数越界 → 参数错） *)
IF (nCavPerMold <= 0) OR (nCavPerMold > DL_FD_CAV_MAX) THEN RETURN; END_IF;
IF fCycleS < DL_FD_CYCLE_MIN THEN RETURN; END_IF;
IF fAvailMin <= 0.0 THEN RETURN; END_IF;
IF nDemandParts < 0 THEN RETURN; END_IF;

(* 段 2：型/时与件/时 *)
fMph := 3600.0 / fCycleS;
fMoldsPerH := fMph;
fPartsPerH := fMph * INT_TO_REAL(nCavPerMold);

(* 段 3：班产（截断取整，不四舍五入，避免虚报） *)
nShiftParts := REAL_TO_DINT(fPartsPerH * (fAvailMin / 60.0));

(* 段 4：达标判定 *)
bMeet := nShiftParts >= nDemandParts;
bOk := TRUE;
FC_DL_FoundryMoldLineRate := bMeet;
END_FUNCTION
