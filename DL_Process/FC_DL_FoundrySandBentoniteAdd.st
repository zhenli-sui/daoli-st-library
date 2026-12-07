(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoundrySandBentoniteAdd
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造（型砂·熔炼·浇注）
 * 功能 (Function)       :
 *   按有效黏土（亚甲基蓝吸附当量）而非总黏土补加膨润土：总黏土里含死黏土，
 *      灼减升高、有效黏土下降时若按总量补，会越补越脆。补加量按有效黏土缺口与
 *      补加效率（受混碾时间、加水顺序影响，实测 0.6~0.95）折成本批砂的实际投料。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 2684（铸造用砂试验方法）、JB/T 9221（铸造用膨润土）、GB/T 5611 铸造术语、ASM Handbook Vol.15 Casting、中频感应炉厂家手册（熔炼电耗）第 3 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 输入有效黏土当前/目标百分数、补加效率、砂量；输出缺口与膨润土投料 kg
 * 轮次 (Round)          : AUTHOR-R150 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fActiveClayPct : REAL                     ｜ 有效黏土 %
// [IN  ] fTargetClayPct : REAL                     ｜ 目标有效黏土 %
// [IN  ] fEffRatio      : REAL                     ｜ 补加效率 0..1
// [IN  ] fSandTons      : REAL                     ｜ 本批砂量 t
// [OUT ] fNeedPct       : REAL                     ｜ 有效黏土缺口 %
// [OUT ] fAddKg         : REAL                     ｜ 膨润土投料 kg
// [OUT ] bNoAction      : BOOL                     ｜ 无需补加
// [OUT ] bOk            : BOOL                     ｜ 输入有效
// [LOC ] fGap           : REAL                     ｜ 缺口中间量
// 计算口径 / formula:
//   缺口 = max(0, 目标 − 当前)；投料 kg = 缺口/100 × 砂量(t) × 1000 / 效率
// 调用示例 / usage:
//   r := FC_DL_FoundrySandBentoniteAdd(fActiveClayPct := 6.5, fTargetClayPct := 8.0, fEffRatio := 0.8,
//                fSandTons := 30.0, fNeedPct => 1.5, fAddKg => 562.5,
//                bNoAction => FALSE, bOk => TRUE);
//   // 缺口 1.5 个百分点，30 t 砂需膨润土 562.5 kg（含 0.8 效率折损） → fNeedPct=1.5；fAddKg=562.5；bNoAction=FALSE；bOk=TRUE
// 扫描周期 / scan:  每批混砂前调用；效率按周标定更新，纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoundrySandBentoniteAdd : BOOL
VAR_INPUT
    fActiveClayPct : REAL                      ;  // 有效黏土 % / Active clay
    fTargetClayPct : REAL                      ;  // 目标有效黏土 % / Target clay
    fEffRatio      : REAL                      ;  // 补加效率 0..1 / Add efficiency
    fSandTons      : REAL                      ;  // 本批砂量 t / Sand tons
END_VAR
VAR_OUTPUT
    fNeedPct       : REAL                      ;  // 有效黏土缺口 % / Clay gap
    fAddKg         : REAL                      ;  // 膨润土投料 kg / Bentonite kg
    bNoAction      : BOOL                      ;  // 无需补加 / No action
    bOk            : BOOL                      ;  // 输入有效 / Valid
END_VAR
VAR
    fGap           : REAL                      ;  // 缺口中间量 / Gap
END_VAR
VAR CONSTANT
    DL_FD_EFF_MIN             : REAL     := 0.30             ;  // 效率下限 / Eff min
    DL_FD_EFF_MAX             : REAL     := 1.00             ;  // 效率上限 / Eff max
END_VAR
(* 段 0：出口预置 *)
FC_DL_FoundrySandBentoniteAdd := FALSE;
fNeedPct := 0.0; fAddKg := 0.0; bNoAction := FALSE; bOk := FALSE;

(* 段 1：域闸（效率 0 → 除零；砂量 0 → 无意义） *)
IF (fEffRatio < DL_FD_EFF_MIN) OR (fEffRatio > DL_FD_EFF_MAX) THEN RETURN; END_IF;
IF fSandTons <= 0.0 THEN RETURN; END_IF;
IF (fActiveClayPct < 0.0) OR (fTargetClayPct <= 0.0) THEN RETURN; END_IF;

(* 段 2：缺口（只补不减） *)
fGap := fTargetClayPct - fActiveClayPct;
IF fGap <= 0.0 THEN
    bNoAction := TRUE;
    bOk := TRUE;
    FC_DL_FoundrySandBentoniteAdd := TRUE;
    RETURN;
END_IF;

(* 段 3：按效率折算投料 *)
fNeedPct := fGap;
fAddKg := fGap / 100.0 * fSandTons * 1000.0 / fEffRatio;
bOk := TRUE;
FC_DL_FoundrySandBentoniteAdd := bOk;
END_FUNCTION
