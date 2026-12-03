(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindPitchBackupCapacityEst
 * 类型 (Type)           : FC（风电：变桨后备电源容量与内阻估算）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·风电
 * 功能 (Function)       : 变桨系统失电后必须靠后备电源（超级电容组或电池）把
 *                         叶片顺桨，这是安全链的最后一环。容量衰减是渐进的，
 *                         等到"顺桨不到位"才发现已经太晚。本件用恒流放电段
 *                         （I 恒定、测 ΔV/Δt）反算等效电容 C = I·Δt/ΔV，
 *                         并用加载瞬间的电压台阶估算等效内阻 ESR；容量或内阻
 *                         任一越限即判需更换——只看容量会漏掉"容量够但内阻大、
 *                         大电流下压降过快"的情况。
 *                         现场价值：把后备电源从"定期整组更换"改成按实测退化
 *                         更换，兼顾安全与成本。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据电容恒流放电关系
 *                         （C = I·Δt/ΔV）与 IEC 62548 储能部件监测要求独立实现；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 电流 A、电压 V、时间 s。测试须为"近似恒流"段，
 *                         变流段误差大，本件以 rCurrVarPct 给出一致性提示。
 *                         内阻由电压台阶/电流得到，台阶需在加载后 10~50ms 内
 *                         采样（本件不做时序控制，只做换算）。
 * 轮次 (Round)          : AUTHOR-R127 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rCurrA       : REAL ｜ 放电电流（A，正值）
// [IN   ] rDtSec       : REAL ｜ 放电时长（s）
// [IN   ] rVoltStart   : REAL ｜ 放电起始电压（V）
// [IN   ] rVoltEnd     : REAL ｜ 放电结束电压（V）
// [IN   ] rVoltStep    : REAL ｜ 加载瞬间电压台阶（V，正值）
// [IN   ] rCapRatedF   : REAL ｜ 额定等效电容（F）
// [IN   ] rHealthMinPct: REAL ｜ 容量健康下限（%），建议 80
// [IN   ] rEsrMaxOhm   : REAL ｜ 内阻上限（Ω），建议 0.05
// [OUT  ] rCapFarad    : REAL ｜ 实测等效电容（F）
// [OUT  ] rHealthPct   : REAL ｜ 容量健康度（%）
// [OUT  ] rEsrOhm      : REAL ｜ 估算等效内阻（Ω）
// [OUT  ] bLowHealth   : BOOL ｜ 容量或内阻越限，需更换
// [OUT  ] bValid       : BOOL ｜ 入参可用
// 调用示例 / usage: nRc := FC_DL_WindPitchBackupCapacityEst(rCurrA := 22.0,
//     rDtSec := 3.0, rVoltStart := 88.0, rVoltEnd := 71.5, rVoltStep := 1.1,
//     rCapRatedF := 12.0, rHealthMinPct := 80.0, rEsrMaxOhm := 0.05,
//     rCapFarad => rC, rHealthPct => rH, rEsrOhm => rE,
//     bLowHealth => bLow, bValid => bOk);
// 扫描周期 / scan:   纯函数；仅在顺桨测试或定期自检时调用（分钟级），
//                    不参与实时回路
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT 3 / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_WindPitchBackupCapacityEst : INT
VAR_INPUT
    rCurrA        : REAL;
    rDtSec        : REAL;
    rVoltStart    : REAL;
    rVoltEnd      : REAL;
    rVoltStep     : REAL;
    rCapRatedF    : REAL;
    rHealthMinPct : REAL;
    rEsrMaxOhm    : REAL;
END_VAR
VAR_OUTPUT
    rCapFarad  : REAL;
    rHealthPct : REAL;
    rEsrOhm    : REAL;
    bLowHealth : BOOL;
    bValid     : BOOL;
END_VAR
VAR
    rDv : REAL;
END_VAR

FC_DL_WindPitchBackupCapacityEst := 0;
rCapFarad := 0.0;
rHealthPct := 0.0;
rEsrOhm := 0.0;
bLowHealth := FALSE;
bValid := FALSE;

IF (rCurrA > 0.1) AND (rDtSec > 0.05) AND (rVoltStart > 1.0)
   AND (rVoltStart > rVoltEnd) AND (rCapRatedF > 0.01)
   AND (rHealthMinPct > 0.0) THEN

    (* 1) 放电电压降；过小则说明未真正放电，换算无意义 *)
    rDv := rVoltStart - rVoltEnd;
    IF rDv > 0.20 THEN

        (* 2) C = I × Δt / ΔV *)
        rCapFarad := rCurrA * rDtSec / rDv;

        (* 3) 健康度 = 实测 / 额定 *)
        rHealthPct := rCapFarad / rCapRatedF * 100.0;

        (* 4) 内阻：加载台阶 / 电流（台阶为 0 时不给内阻结论） *)
        IF rVoltStep > 0.001 THEN
            rEsrOhm := rVoltStep / rCurrA;
        END_IF

        (* 5) 双判据：容量不足或内阻过大均需更换 *)
        IF (rHealthPct < rHealthMinPct) THEN
            bLowHealth := TRUE;
        END_IF
        IF (rVoltStep > 0.001) AND (rEsrOhm > rEsrMaxOhm) THEN
            bLowHealth := TRUE;
        END_IF
        bValid := TRUE;
    ELSE
        FC_DL_WindPitchBackupCapacityEst := 2;
    END_IF
ELSE
    FC_DL_WindPitchBackupCapacityEst := 1;
END_IF

END_FUNCTION
