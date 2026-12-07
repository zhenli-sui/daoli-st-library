(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundryPorosityRisk
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   气孔风险指数（道莅工程指数，非物理量）：金属含气程度 × 凝固时间开方，除以
 *      型砂透气性与排气面积比。三个因子的方向都能用手册解释——含气多、凝固慢（气体
 *      有更长时间聚集）、透气差或排气不足，气孔率上升；取开方是为了压住凝固时间的
 *      量级优势，让排气面积这种"便宜但有效"的改善能被指数看见。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入含气指数、凝固时间、型砂透气性、排气面积比；输出风险指数与 0..3 分级
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fGasIndex      : REAL                     ｜ 含气指数 0..1
// [IN  ] fSolidTimeS    : REAL                     ｜ 凝固时间 s
// [IN  ] fPermeability  : REAL                     ｜ 型砂透气性
// [IN  ] fVentRatio     : REAL                     ｜ 排气面积比
// [OUT ] fRisk          : REAL                     ｜ 风险指数 0..1
// [OUT ] nClass         : INT                      ｜ 风险分级 0..3
// [OUT ] bHigh          : BOOL                     ｜ 高风险
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fRaw           : REAL                     ｜ 未钳位指数
// 计算口径 / formula:
//   R = 含气 × √(凝固时间/60) ÷ (透气性/100 × 排气比)，钳到 1.0；<0.35 低 / <0.6 中 / <0.85 偏高 / ≥0.85 高
// 调用示例 / usage:
//   r := FC_DL_FoundryPorosityRisk(fGasIndex := 0.6, fSolidTimeS := 180.0, fPermeability := 120.0,
//                fVentRatio := 1.0, fRisk => 0.866, nClass => 3,
//                bHigh => TRUE, bOk => TRUE);
//   // 指数 0.866、分级 3 判高风险（凝固 180 s，透气 120，排气比 1.0） → fRisk=0.866；nClass=3；bHigh=TRUE；bOk=TRUE
// 扫描周期 / scan:  每件工艺卡核定或批次质量异常回溯时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundryPorosityRisk : BOOL
VAR_INPUT
    fGasIndex      : REAL                      ;  // 含气指数 0..1 / Gas index
    fSolidTimeS    : REAL                      ;  // 凝固时间 s / Solidification s
    fPermeability  : REAL                      ;  // 型砂透气性 / Permeability
    fVentRatio     : REAL                      ;  // 排气面积比 / Vent ratio
END_VAR
VAR_OUTPUT
    fRisk          : REAL                      ;  // 风险指数 0..1 / Risk
    nClass         : INT                       ;  // 风险分级 0..3 / Class
    bHigh          : BOOL                      ;  // 高风险 / High
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fRaw           : REAL                      ;  // 未钳位指数 / Raw risk
END_VAR
VAR CONSTANT
    DL_FD_PERM_MIN            : REAL     := 10.0             ;  // 透气性下限 / Perm min
    DL_FD_SOLID_MAX           : REAL     := 7200.0           ;  // 凝固时间上限 s / Solid cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundryPorosityRisk := FALSE;
fRisk := 0.0; nClass := 0; bHigh := FALSE; bOk := FALSE;

(* 段 1：域闸（透气性/排气比为 0 → 除零） *)
IF (fGasIndex < 0.0) OR (fGasIndex > 1.0) THEN RETURN; END_IF;
IF fSolidTimeS <= 0.0 THEN RETURN; END_IF;
IF fSolidTimeS > DL_FD_SOLID_MAX THEN RETURN; END_IF;
IF fPermeability < DL_FD_PERM_MIN THEN RETURN; END_IF;
IF fVentRatio <= 0.0 THEN RETURN; END_IF;

(* 段 2：指数（开方压量级） *)
fRaw := (fGasIndex * SQRT(fSolidTimeS / 60.0)) / ((fPermeability / 100.0) * fVentRatio);

(* 段 3：钳位与分级 *)
IF fRaw > 1.0 THEN
    fRisk := 1.0;
ELSIF fRaw < 0.0 THEN
    fRisk := 0.0;
ELSE
    fRisk := fRaw;
END_IF;

IF fRisk >= 0.85 THEN
    nClass := 3;
ELSIF fRisk >= 0.60 THEN
    nClass := 2;
ELSIF fRisk >= 0.35 THEN
    nClass := 1;
ELSE
    nClass := 0;
END_IF;

bHigh := nClass >= 3;
bOk := TRUE;
FC_DL_FoundryPorosityRisk := bHigh;
END_FUNCTION
