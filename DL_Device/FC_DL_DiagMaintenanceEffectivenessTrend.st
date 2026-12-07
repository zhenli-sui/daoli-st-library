(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagMaintenanceEffectivenessTrend
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（预防性维护有效性）
 * 功能 (Function)       :
 *   同一类设备的「维修后 N 天内复发率」时间趋势：把最近 6 个月度复发率做线性回归，
 *   斜率显著为正就说明这类维护不但没起作用，而且越做越差——通常是维护方法本身错了
 *   （比如只换轴承不查对中，换三次坏三次），不是频次不够。
 *   这个判据能防止一种最贵的浪费：把无效的 PM 频次加倍。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60300-3-3 寿命周期费用分析、
 *                         ISO 14224 第 9 章维修有效性指标、EN 13306 维修术语
 *                         （重复维修 repeat repair 的定义）；最小二乘斜率与判据自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : aRate[0..5] 为连续 6 个月的复发率（%），按时间从旧到新；
 *                         -1 表示该月无样本，对应点不参与回归；
 *                         斜率单位为「%/月」，>= 1.5 %/月判显著恶化
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（最小二乘，x = 0..5 的月份序号）:
//   slope = Σ(x-x̄)(y-ȳ) / Σ(x-x̄)²
//   intercept = ȳ - slope·x̄
//   判据：slope >= 1.5 → 3 恶化 ｜ slope >= 0.5 → 2 变差 ｜ |slope| < 0.5 → 1 稳定 ｜ <= -0.5 → 0 改善
// 调用示例 / usage:
//   nLv := FC_DL_DiagMaintenanceEffectivenessTrend(aRate := aRepairRate,
//           rSlope => rS, rIntercept => rIc, rMeanPct => rM, nTrend => nLv,
//           bIneffective => bBad);
// 扫描周期 / 1 h（月度统计派生，小时级刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DiagMaintenanceEffectivenessTrend : INT
VAR_INPUT
    aRate : ARRAY[0..5] OF REAL;  // 连续 6 个月复发率 [%]，旧→新；空月填 -1
END_VAR
VAR_OUTPUT
    rSlope     : REAL;  // 斜率 [%/月]
    rIntercept : REAL;  // 截距 [%]
    rMeanPct   : REAL;  // 6 个月均值 [%]
    nTrend     : INT;   // 0 改善 ｜ 1 稳定 ｜ 2 变差 ｜ 3 恶化
    bIneffective : BOOL; // TRUE = 维护方向可能错了
END_VAR
VAR CONSTANT
    DL_EPS   : REAL := 0.0001;
    DL_S3    : REAL := 1.5;
    DL_S2    : REAL := 0.5;
END_VAR
VAR
    i     : INT;
    nN    : INT;
    rSx   : REAL;
    rSy   : REAL;
    rSxx  : REAL;
    rSxy  : REAL;
    rX    : REAL;
    rY    : REAL;
    rXm   : REAL;
    rYm   : REAL;
    rNum  : REAL;
    rDen  : REAL;
END_VAR

// 段 1｜预置
rSlope := 0.0;
rIntercept := 0.0;
rMeanPct := 0.0;
nTrend := 1;
bIneffective := FALSE;
nN := 0;
rSx := 0.0;
rSy := 0.0;
rSxx := 0.0;
rSxy := 0.0;

// 段 2｜累加（-1 视为空月跳过）
FOR i := 0 TO 5 DO
    IF aRate[i] >= 0.0 THEN
        rX := INT_TO_REAL(i);
        rY := aRate[i];
        nN := nN + 1;
        rSx := rSx + rX;
        rSy := rSy + rY;
        rSxx := rSxx + rX * rX;
        rSxy := rSxy + rX * rY;
    END_IF;
END_FOR;

// 段 3｜回归（至少 3 个有效月才做趋势判断，否则只是噪声）
IF nN >= 3 THEN
    rXm := rSx / INT_TO_REAL(nN);
    rYm := rSy / INT_TO_REAL(nN);
    rMeanPct := rYm;
    rNum := rSxy - INT_TO_REAL(nN) * rXm * rYm;
    rDen := rSxx - INT_TO_REAL(nN) * rXm * rXm;
    IF ABS(rDen) > DL_EPS THEN
        rSlope := rNum / rDen;
        rIntercept := rYm - rSlope * rXm;
    END_IF;

    // 段 4｜趋势分级
    IF rSlope >= DL_S3 THEN
        nTrend := 3;
        bIneffective := TRUE;
    ELSIF rSlope >= DL_S2 THEN
        nTrend := 2;
    ELSIF rSlope <= -DL_S2 THEN
        nTrend := 0;
    ELSE
        nTrend := 1;
    END_IF;
ELSIF nN > 0 THEN
    rMeanPct := rSy / INT_TO_REAL(nN);
    nTrend := 1;
END_IF;

FC_DL_DiagMaintenanceEffectivenessTrend := nTrend;
END_FUNCTION
