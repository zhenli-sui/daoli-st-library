(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagDgaGasRateTrend
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   DGA 产气速率计算与趋势分级（绝对速率 + 相对速率）。
 *   绝对速率 mL/day = ΔC·V/T；相对速率 %/day = ΔC/C1/T×100。
 *   两者都要看：绝对速率对总烃量敏感，相对速率对低浓度早期故障敏感。
 *   分级：正常 / 注意 / 异常 / 严重，取两者中较高的等级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 7252 产气速率注意值（总烃 12 mL/day、乙炔 0.1 mL/day）与 IEC 60599 相对速率判据
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 浓度 0..100000 μL/L；间隔 0.01..365 天；油量 1..500000 kg
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rConcStart         : REAL   ｜ 上次浓度 μL/L
// [IN  ] rConcNow           : REAL   ｜ 本次浓度 μL/L
// [IN  ] rIntervalDay       : REAL   ｜ 两次取样间隔 天
// [IN  ] rOilWeightKg       : REAL   ｜ 油重 kg
// [OUT ] rAbsRate           : REAL   ｜ 绝对产气速率 mL/day
// [OUT ] rRelRate           : REAL   ｜ 相对产气速率 %/day
// [OUT ] nGradeAbs          : INT    ｜ 绝对速率等级 0..3
// [OUT ] nGradeRel          : INT    ｜ 相对速率等级 0..3
// [OUT ] nGrade             : INT    ｜ 综合等级取高者
// [OUT ] bOk                : BOOL   ｜ 计算完成
// 计算口径 / formula: abs = ΔC*V/T（V 由油重折算）；rel = ΔC/C1/T*100；grade = max(grade_abs, grade_rel)
// 调用示例 / usage:
//   bOk := FC_DL_DiagDgaGasRateTrend(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagDgaGasRateTrend : BOOL
VAR_INPUT
    rConcStart     : REAL   ;  // 上次浓度 μL/L
    rConcNow       : REAL   ;  // 本次浓度 μL/L
    rIntervalDay   : REAL   ;  // 两次取样间隔 天
    rOilWeightKg   : REAL   ;  // 油重 kg

END_VAR
VAR_OUTPUT
    rAbsRate       : REAL   ;  // 绝对产气速率 mL/day
    rRelRate       : REAL   ;  // 相对产气速率 %/day
    nGradeAbs      : INT    ;  // 绝对速率等级 0..3
    nGradeRel      : INT    ;  // 相对速率等级 0..3
    nGrade         : INT    ;  // 综合等级取高者
    bOk            : BOOL   ;  // 计算完成

END_VAR
VAR
    rDelta         : REAL   ;  // 浓度增量
END_VAR
VAR CONSTANT
    DL_ABS_ATT           : REAL   := 12.0       ;  // 总烃绝对速率注意值 mL/day
    DL_ABS_WARN          : REAL   := 24.0       ;  // 异常值
    DL_ABS_SEV           : REAL   := 48.0       ;  // 严重值
    DL_REL_ATT           : REAL   := 10.0       ;  // 相对速率注意值 %/月 折算前
    DL_DAY_PER_MONTH     : REAL   := 30.0       ;  // 每月天数
    DL_RATE_EPS          : REAL   := 0.000001   ;  // 除零保护

END_VAR
    bOk := FALSE;
    rAbsRate := 0.0;
    rRelRate := 0.0;
    nGradeAbs := 0;
    nGradeRel := 0;
    nGrade := 0;

    // 间隔为零或负值会让速率发散，必须先拒绝
    IF rIntervalDay <= 0.0 THEN
        RETURN;
    END_IF;
    IF rOilWeightKg <= 0.0 THEN
        RETURN;
    END_IF;

    rDelta := rConcNow - rConcStart;

    // 绝对速率：油重按 1 kg ≈ 1.1 L 折算后与浓度增量相乘，单位归一到 mL/day
    rAbsRate := (rDelta * rOilWeightKg * 1.1) / (rIntervalDay * 1000.0);

    // 相对速率用起始浓度做基，起始近零时改用极小值防除零
    IF rConcStart < DL_RATE_EPS THEN
        rRelRate := 0.0;
    ELSE
        rRelRate := (rDelta / rConcStart) / rIntervalDay * 100.0;
    END_IF;

    // 绝对速率分级（总烃口径）
    IF rAbsRate >= DL_ABS_SEV THEN
        nGradeAbs := 3;
    ELSIF rAbsRate >= DL_ABS_WARN THEN
        nGradeAbs := 2;
    ELSIF rAbsRate >= DL_ABS_ATT THEN
        nGradeAbs := 1;
    ELSE
        nGradeAbs := 0;
    END_IF;

    // 相对速率分级：月折算 10% 为注意，20% 异常，40% 严重
    IF rRelRate * DL_DAY_PER_MONTH >= DL_REL_ATT * 4.0 THEN
        nGradeRel := 3;
    ELSIF rRelRate * DL_DAY_PER_MONTH >= DL_REL_ATT * 2.0 THEN
        nGradeRel := 2;
    ELSIF rRelRate * DL_DAY_PER_MONTH >= DL_REL_ATT THEN
        nGradeRel := 1;
    ELSE
        nGradeRel := 0;
    END_IF;

    // 综合等级取两者较高：低浓度但相对速率高同样是早期故障信号
    IF nGradeAbs > nGradeRel THEN
        nGrade := nGradeAbs;
    ELSE
        nGrade := nGradeRel;
    END_IF;

    bOk := TRUE;
    FC_DL_DiagDgaGasRateTrend := bOk;
END_FUNCTION
