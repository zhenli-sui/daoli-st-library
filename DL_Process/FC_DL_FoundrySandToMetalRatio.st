(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundrySandToMetalRatio
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   砂铁比（循环砂 t/h ÷ 熔化率 t/h）先反算实际值，再按目标砂铁比推出所需砂处理
 *      能力，与现有能力比对给出缺口。造型线提速或换厚壁件时砂铁比会跳变，砂处理
 *      能力不足的表现是型砂温度升高、水分失控，而不是直接停机，靠这条算式提前暴露。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入循环砂能力、熔化率、目标砂铁比；输出实际砂铁比、所需能力与缺口
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fSandCircTph   : REAL                     ｜ 循环砂能力 t/h
// [IN  ] fMeltTph       : REAL                     ｜ 熔化率 t/h
// [IN  ] fRatioTarget   : REAL                     ｜ 目标砂铁比
// [OUT ] fRatio         : REAL                     ｜ 实际砂铁比
// [OUT ] fNeedTph       : REAL                     ｜ 所需砂处理 t/h
// [OUT ] fGapTph        : REAL                     ｜ 能力缺口 t/h
// [OUT ] bShort         : BOOL                     ｜ 能力不足
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fNeed          : REAL                     ｜ 所需能力中间量
// 计算口径 / formula:
//   实际 = 循环砂 t/h ÷ 熔化率 t/h；所需 = 目标比 × 熔化率；缺口 = 所需 − 现有；缺口 > 0 判不足
// 调用示例 / usage:
//   r := FC_DL_FoundrySandToMetalRatio(fSandCircTph := 60.0, fMeltTph := 8.0, fRatioTarget := 8.0,
//                fRatio => 7.5, fNeedTph => 64.0, fGapTph => 4.0,
//                bShort => TRUE, bOk => TRUE);
//   // 实际 7.5，目标 8.0 需 64 t/h，缺口 4 t/h 判能力不足 → fRatio=7.5；fNeedTph=64.0；fGapTph=4.0；bShort=TRUE；bOk=TRUE
// 扫描周期 / scan:  班前核算或工艺变更时调用，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundrySandToMetalRatio : BOOL
VAR_INPUT
    fSandCircTph   : REAL                      ;  // 循环砂能力 t/h / Sand circulation
    fMeltTph       : REAL                      ;  // 熔化率 t/h / Melt rate
    fRatioTarget   : REAL                      ;  // 目标砂铁比 / Ratio target
END_VAR
VAR_OUTPUT
    fRatio         : REAL                      ;  // 实际砂铁比 / Actual ratio
    fNeedTph       : REAL                      ;  // 所需砂处理 t/h / Required tph
    fGapTph        : REAL                      ;  // 能力缺口 t/h / Capacity gap
    bShort         : BOOL                      ;  // 能力不足 / Short
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fNeed          : REAL                      ;  // 所需能力中间量 / Need scratch
END_VAR
VAR CONSTANT
    DL_FD_RATIO_MAX           : REAL     := 30.0             ;  // 砂铁比上限 / Ratio cap
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundrySandToMetalRatio := FALSE;
fRatio := 0.0; fNeedTph := 0.0; fGapTph := 0.0; bShort := FALSE; bOk := FALSE;

(* 段 1：域闸（熔化率 0 → 除零） *)
IF fMeltTph <= 0.0 THEN RETURN; END_IF;
IF (fRatioTarget <= 0.0) OR (fRatioTarget > DL_FD_RATIO_MAX) THEN RETURN; END_IF;
IF fSandCircTph < 0.0 THEN RETURN; END_IF;

(* 段 2：实际砂铁比 *)
fRatio := fSandCircTph / fMeltTph;

(* 段 3：目标所需能力与缺口 *)
fNeed := fRatioTarget * fMeltTph;
fNeedTph := fNeed;
fGapTph := fNeed - fSandCircTph;

(* 段 4：缺口判据（严格大于 0 才算不足，含 1 % 容差） *)
bShort := fGapTph > (fNeed * 0.01);
bOk := TRUE;
FC_DL_FoundrySandToMetalRatio := bShort;
END_FUNCTION
