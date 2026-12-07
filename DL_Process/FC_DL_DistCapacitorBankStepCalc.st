(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistCapacitorBankStepCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（无功补偿投切）
 * 功能 (Function)       :
 *   并联电容器组「该投几组」的档位计算：由有功/无功与目标功率因数反算所需补偿容量，
 *   按单组容量折算成组数，并给出投切后的到达功率因数与欠/过补提示。
 *   为什么不用 pure「cosφ 到 0.95」口径：投切是分档动作，一定会过冲或欠补；
 *   给出到达值，值班员才知道需不需要再动一组。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 50227 并联电容器装置设计规范
 *                         （分组容量、投切档差、涌流与谐波要求）、IEC 60831-1（自愈式并联
 *                         电容器额定值与过电压）、GB/T 14549 电能质量·公用电网谐波；
 *                         公式按公开定义自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL/INT 运算
 * 接口约定 (Contract)   : 有功/无功取同一时刻的母线量（kW/kvar）；目标功率因数取 0~1；
 *                         无功为负（容性）时按过补处理，组数下限 0；
 *                         只做决策，不含投切延时与循环投切轮换（由 FB 层负责）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   Qneed = P * (tan(acos(pf_now)) - tan(acos(pf_target)))    需要补偿的无功 [kvar]
//   n     = round(Qneed / Qstep)                              组数，向上取半档
//   pf_ach= P / sqrt(P^2 + (Q - n*Qstep)^2)                    投切后到达功率因数
//   判据：Qneed <= 0 → 无需投入（已达标或过补）；n 钳位到 [0, nMax]
// 调用示例 / usage:
//   nStep := FC_DL_DistCapacitorBankStepCalc(rActiveKw := 820.0, rReactiveKvar := 540.0,
//              rPfTarget := 0.95, rStepKvar := 50.0, nMaxStep := 12, nCurrentStep := 3,
//              nSuggestStep => nS, rRequiredKvar => rQ, rAchievedPf => rPf,
//              nAction => nAct, bOverComp => bOv);
// 扫描周期 / 1 s（无功采样与投切决策；实际投切受 30 s 级放电与涌流约束）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistCapacitorBankStepCalc : INT
VAR_INPUT
    rActiveKw     : REAL;  // 母线有功 [kW] / active power
    rReactiveKvar : REAL;  // 母线无功 [kvar]，正=感性 / reactive power
    rPfTarget     : REAL;  // 目标功率因数 0~1 / target power factor
    rStepKvar     : REAL;  // 单组容量 [kvar] / step size
    nMaxStep      : INT;   // 最大组数 / max steps
    nCurrentStep  : INT;   // 当前已投组数 / current steps
END_VAR
VAR_OUTPUT
    nSuggestStep  : INT;   // 建议投入组数
    rRequiredKvar : REAL;  // 所需补偿容量 [kvar]
    rAchievedPf   : REAL;  // 按建议组数投切后的功率因数
    nAction       : INT;   // -1 退组 ｜ 0 不动 ｜ +1 进组（按组差符号）
    bOverComp     : BOOL;  // TRUE = 投切后会过补（容性无功反送）
END_VAR
VAR CONSTANT
    DL_PFMIN : REAL := 0.05;   // 功率因数下限钳位，防 acos 边界
    DL_PFMAX : REAL := 0.999;
    DL_EPS   : REAL := 0.0001;
    DL_HALF  : REAL := 0.5;
END_VAR
VAR
    rP      : REAL;
    rQ      : REAL;
    rPfNow  : REAL;
    rPfTgt  : REAL;
    rQneed  : REAL;
    rN      : REAL;
    nN      : INT;
    rQafter : REAL;
    rSafter : REAL;
END_VAR

// 段 1｜预置
nSuggestStep := nCurrentStep;
rRequiredKvar := 0.0;
rAchievedPf := 0.0;
nAction := 0;
bOverComp := FALSE;

rP := rActiveKw;
rQ := rReactiveKvar;
rPfTgt := LIMIT(DL_PFMIN, rPfTarget, DL_PFMAX);

// 段 2｜无功缺口（有功为 0 时 cosφ 无意义，直接按无功绝对值折算组数）
IF (ABS(rP) > DL_EPS) AND (rStepKvar > DL_EPS) THEN
    rSafter := SQRT(rP * rP + rQ * rQ);
    IF rSafter > DL_EPS THEN
        rPfNow := ABS(rP) / rSafter;
    ELSE
        rPfNow := 1.0;
    END_IF;
    rPfNow := LIMIT(DL_PFMIN, rPfNow, DL_PFMAX);

    rQneed := ABS(rP) * (TAN(ACOS(rPfNow)) - TAN(ACOS(rPfTgt)));
    IF rQ < 0.0 THEN
        rQneed := rQneed + ABS(rQ);   // 已过补时先退还，再加缺口
    END_IF;
    rRequiredKvar := rQneed;

    IF rQneed <= 0.0 THEN
        nN := 0;
    ELSE
        rN := (rQneed + rStepKvar * DL_HALF) / rStepKvar;
        IF rN > INT_TO_REAL(nMaxStep) THEN
            rN := INT_TO_REAL(nMaxStep);
        END_IF;
        nN := REAL_TO_INT(rN);
        IF nN < 0 THEN
            nN := 0;
        END_IF;
    END_IF;

    nSuggestStep := nN;
    nAction := nN - nCurrentStep;

    // 段 3｜到达功率因数与过补判定（投切后无功 = 原无功 - 补偿量）
    rQafter := rQ - INT_TO_REAL(nN) * rStepKvar;
    rSafter := SQRT(rP * rP + rQafter * rQafter);
    IF rSafter > DL_EPS THEN
        rAchievedPf := ABS(rP) / rSafter;
    ELSE
        rAchievedPf := 1.0;
    END_IF;
    bOverComp := rQafter < 0.0;
END_IF;

FC_DL_DistCapacitorBankStepCalc := nSuggestStep;
END_FUNCTION
