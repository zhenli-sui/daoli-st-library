(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistPowerFactorPenaltyCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（力率电费）
 * 功能 (Function)       :
 *   按有功/无功电量算功率因数与力率调整电费，回答「补不补电容」的最后一公里：
 *   投一组电容要花钱，但力率罚款也是钱，两边必须摆在一个数上比。
 *   注意本件用的是**分段线性近似**：营业规则里的调整表是阶梯表，不同省的标准值
 *   （0.9 / 0.85）与奖惩档位略有差异，精确核算必须查本省现行附表。
 *   近似只用于「值不值得投」的量级判断，不用于结算对账。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《功率因数调整电费办法》
 *                         （0.9 标准值、奖惩分档与上限）、DL/T 448 电能计量装置技术管理
 *                         规程、GB/T 14549 电能质量；调整表按线性化近似实现并明确标注
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 电量取同一计费周期（月）的有功/无功 kWh/kvarh；
 *                         输出调整比例 rAdjustPct 正=增收（罚）、负=减收（奖）；
 *                         精确结算请以供电公司抄表与现行附表为准，本件不作结算依据
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   pf = Wp / sqrt(Wp^2 + Wq^2)                 周期平均功率因数
//   d  = pf - std                               （std 取 0.90 或 0.85）
//   d >= 0 : adj% = -0.15 × (d×100)  上限 -0.75   每高 0.01 减收 0.15%
//   d <  0 : adj% = +0.50 × (|d|×100) 上限 +50    每低 0.01 增收 0.50%（线性化）
//   adj元 = 电费基数 × adj% / 100
// 调用示例 / usage:
//   rPct := FC_DL_DistPowerFactorPenaltyCalc(rActiveKwh := 128000.0, rReactiveKwh := 62000.0,
//             rStdPf := 0.90, rBaseFeeYuan := 96000.0, rPf => rPf, rAdjustPct => rPct,
//             rAdjustYuan => rY, nGrade => nG, bPenalty => bP);
// 扫描周期 / 1 h（月度结算口径，小时级刷新足够）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DistPowerFactorPenaltyCalc : REAL
VAR_INPUT
    rActiveKwh    : REAL;  // 有功电量 [kWh]
    rReactiveKwh  : REAL;  // 无功电量 [kvarh]
    rStdPf        : REAL;  // 考核标准功率因数（0.90 / 0.85）
    rBaseFeeYuan  : REAL;  // 电费基数 [元]（用于折算调整金额）
END_VAR
VAR_OUTPUT
    rPf          : REAL;  // 周期功率因数
    rAdjustPct   : REAL;  // 调整比例 [%]，正=增收
    rAdjustYuan  : REAL;  // 调整金额 [元]
    nGrade       : INT;   // 1 奖励 ｜ 0 持平 ｜ 2 罚款
    bPenalty     : BOOL;  // TRUE = 需缴力率罚款
END_VAR
VAR CONSTANT
    DL_100   : REAL := 100.0;
    DL_UP    : REAL := 0.15;    // 每 0.01 减收 [%]
    DL_UPMAX : REAL := 0.75;    // 减收上限 [%]
    DL_DN    : REAL := 0.50;    // 每 0.01 增收 [%]（线性化）
    DL_DNMAX : REAL := 50.0;    // 增收上限 [%]
    DL_EPS   : REAL := 0.0001;
END_VAR
VAR
    rS   : REAL;
    rD   : REAL;
    rPct : REAL;
END_VAR

// 段 1｜预置
rPf := 0.0;
rAdjustPct := 0.0;
rAdjustYuan := 0.0;
nGrade := 0;
bPenalty := FALSE;

// 段 2｜功率因数（有功为 0 时无法评价，直接回 0 并标持平）
IF rActiveKwh > DL_EPS THEN
    rS := SQRT(rActiveKwh * rActiveKwh + rReactiveKwh * rReactiveKwh);
    IF rS > DL_EPS THEN
        rPf := rActiveKwh / rS;
    END_IF;
    rPf := LIMIT(0.0, rPf, 1.0);

    // 段 3｜调整比例（分段线性近似）
    rD := rPf - rStdPf;
    IF rD >= 0.0 THEN
        rPct := -DL_UP * (rD * DL_100);
        IF rPct < -DL_UPMAX THEN
            rPct := -DL_UPMAX;
        END_IF;
        nGrade := 1;
    ELSE
        rPct := DL_DN * (ABS(rD) * DL_100);
        IF rPct > DL_DNMAX THEN
            rPct := DL_DNMAX;
        END_IF;
        nGrade := 2;
        bPenalty := TRUE;
    END_IF;

    rAdjustPct := rPct;
    rAdjustYuan := rBaseFeeYuan * rPct / DL_100;
    IF ABS(rPct) < DL_EPS THEN
        nGrade := 0;
        bPenalty := FALSE;
    END_IF;
END_IF;

FC_DL_DistPowerFactorPenaltyCalc := rAdjustPct;
END_FUNCTION
