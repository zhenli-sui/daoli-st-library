(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistHarmonicResonanceOrderCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（谐波与电容器谐振）
 * 功能 (Function)       :
 *   无功补偿电容器组接入后的谐波并联谐振阶次与放大倍数估算。
 *   这是配电里最典型的一类「补偿越投越坏」：电容器容量与系统短路容量一比，
 *   谐振点常落在 4~5 次之间，正好卡在 5 次谐波上，投一组电容把 5 次放大 3 倍。
 *   本件给出谐振阶次、当前待查次数的放大倍数，以及离谐振点的裕度，供选 7% 电抗率用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 14549 电能质量·公用电网谐波
 *                         （各电压等级 THD 限值）、GB/T 50227 并联电容器装置设计规范
 *                         （串联电抗率 4.5%~6% 与 12%~13% 的适用范围）、
 *                         IEEE 1531 电容器应用导则（谐振阶次 h = sqrt(Sc/Qc)）；公式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 短路容量 MVA、电容器容量 kvar、次数为整数次谐波（3/5/7/11/13）；
 *                         放大倍数按单支路并联谐振近似 k = 1/|1-(h/hr)^2|，不含阻抗频率特性；
 *                         THD 限值由调用方按电压等级给（0.38 kV 取 5、10 kV 取 4）
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   hr = sqrt(Sc / Qc)                       并联谐振阶次（Sc 单位 MVA，Qc 单位 Mvar）
//   k  = 1 / |1 - (h/hr)^2|                  该次谐波电流放大倍数
//   dev= |h - hr| / hr * 100                 离谐振点相对裕度 [%]
//   判据：dev <= 20% → 危险；k >= 3 → 必须改电抗率或改分组
// 调用示例 / usage:
//   rHr := FC_DL_DistHarmonicResonanceOrderCalc(rScMva := 45.0, rQcKvar := 1200.0,
//           nOrderH := 5, rThdMeasPct := 6.8, rThdLimitPct := 5.0,
//           rResOrder => rH, rAmpFactor => rK, rMarginPct => rM,
//           bNearResonance => bNear, bThdOverLimit => bOver);
// 扫描周期 / 10 s（谐波在线监测；电容器组投切后立即重算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；需与谐波实测放大倍数比对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistHarmonicResonanceOrderCalc : REAL
VAR_INPUT
    rScMva        : REAL;  // 母线短路容量 [MVA]
    rQcKvar       : REAL;  // 已投入电容器容量 [kvar]
    nOrderH      : INT;    // 待评估谐波次数（3/5/7/11/13）
    rThdMeasPct   : REAL;  // 实测 THD [%]
    rThdLimitPct  : REAL;  // 按电压等级取的 THD 限值 [%]
END_VAR
VAR_OUTPUT
    rResOrder      : REAL;  // 谐振阶次 hr
    rAmpFactor     : REAL;  // 该次谐波放大倍数 k
    rMarginPct     : REAL;  // 离谐振点的相对裕度 [%]
    bNearResonance : BOOL;  // TRUE = 距谐振点 20% 以内
    bThdOverLimit  : BOOL;  // TRUE = THD 超限
END_VAR
VAR CONSTANT
    DL_100   : REAL := 100.0;
    DL_1000  : REAL := 1000.0;
    DL_NEAR  : REAL := 20.0;     // 危险裕度 [%]
    DL_KMAX  : REAL := 3.0;      // 放大倍数告警线
    DL_EPS   : REAL := 0.0001;
END_VAR
VAR
    rQcMvar : REAL;
    rRatio  : REAL;
    rFactor : REAL;
    rX      : REAL;
END_VAR

// 段 1｜预置
rResOrder := 0.0;
rAmpFactor := 1.0;
rMarginPct := 0.0;
bNearResonance := FALSE;
bThdOverLimit := FALSE;

IF (rScMva > DL_EPS) AND (rQcKvar > DL_EPS) AND (nOrderH > 0) THEN
    // 段 2｜谐振阶次（容量同量纲比，kvar→Mvar 除以 1000）
    rQcMvar := rQcKvar / DL_1000;
    rRatio := rScMva / rQcMvar;
    rResOrder := SQRT(rRatio);

    // 段 3｜放大倍数与裕度
    rX := INT_TO_REAL(nOrderH) / rResOrder;
    rFactor := 1.0 - rX * rX;
    IF ABS(rFactor) < DL_EPS THEN
        rAmpFactor := 999.0;   // 恰好谐振，给可辨识的极大值而非除零
    ELSE
        rAmpFactor := 1.0 / ABS(rFactor);
    END_IF;
    rMarginPct := ABS(INT_TO_REAL(nOrderH) - rResOrder) / rResOrder * DL_100;
    bNearResonance := rMarginPct <= DL_NEAR;
    IF rAmpFactor >= DL_KMAX THEN
        bNearResonance := TRUE;
    END_IF;

    // 段 4｜THD 校核
    bThdOverLimit := rThdMeasPct > rThdLimitPct;
END_IF;

FC_DL_DistHarmonicResonanceOrderCalc := rResOrder;
END_FUNCTION
