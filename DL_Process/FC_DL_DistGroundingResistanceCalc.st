(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistGroundingResistanceCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（接地电阻）
 * 功能 (Function)       :
 *   接地装置工频接地电阻估算：单根垂直接地体电阻 → 多根并联（含屏蔽系数）→ 季节系数
 *   → 与限值比对。现场最常犯的错是把「三根并联就是三分之一」当结论，
 *   实际三根间距 5 m 的角钢并联只能降到 45%，因为电流场互相屏蔽。
 *   另一件事是季节：干季土壤电阻率能翻倍，冬天测合格夏天不合格，所以要乘季节系数。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 50065 交流电气装置的接地设计
 *                         规范（垂直接地体公式 R=ρ/(2πL)(ln(4L/d)-1)、屏蔽系数、季节系数）、
 *                         DL/T 621、IEEE Std 80（接地电阻与土壤电阻率）；公式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 LN/四则
 * 接口约定 (Contract)   : 土壤电阻率 Ohm·m、长度与直径 m；根数 1~12；
 *                         屏蔽系数按间距比给（间距/长度 <1 时取 0.55~0.75，>=3 取 0.85）；
 *                         本件只算工频电阻，不含冲击接地阻抗与跨步电压
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   R1 = ρ/(2πL) × (ln(4L/d) - 1)              单根垂直接地体 [Ohm]
//   Rn = R1 × (1 + k_shield×(n-1)) / n          多根并联（k_shield<1 表示屏蔽）
//   R  = Rn × k_season                          季节修正
//   判据：R <= rLimitOhm → 合格（独立防雷 10、共用接地 4、电子设备 1）
// 调用示例 / usage:
//   rR := FC_DL_DistGroundingResistanceCalc(rRhoOhmM := 120.0, rLenM := 2.5,
//           rDiaM := 0.05, nRods := 3, rSpacingRatio := 2.0, rSeasonK := 1.3,
//           rLimitOhm := 4.0, rSingleOhm => rR1, rTotalOhm => rRt,
//           rUtilPct => rU, bOk => bOk);
// 扫描周期 / 按需（设计或验收测量后一次计算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸；须与实测三极法数据比对）
// -----------------------------------------------------------------------------
FUNCTION FC_DL_DistGroundingResistanceCalc : REAL
VAR_INPUT
    rRhoOhmM      : REAL;  // 土壤电阻率 [Ohm·m]
    rLenM         : REAL;  // 单根长度 [m]
    rDiaM         : REAL;  // 等效直径 [m]（角钢取等边宽）
    nRods         : INT;   // 根数 1~12
    rSpacingRatio : REAL;  // 间距/长度比
    rSeasonK      : REAL;  // 季节系数（干季 1.2~1.5）
    rLimitOhm     : REAL;  // 要求值 [Ohm]
END_VAR
VAR_OUTPUT
    rSingleOhm : REAL;  // 单根电阻 [Ohm]
    rTotalOhm  : REAL;  // 修正后总接地电阻 [Ohm]
    rUtilPct   : REAL;  // 相对限值的占用 [%]
    bOk        : BOOL;  // TRUE = 满足要求
END_VAR
VAR CONSTANT
    DL_PI   : REAL := 3.14159265;
    DL_4    : REAL := 4.0;
    DL_100  : REAL := 100.0;
    DL_EPS  : REAL := 0.0001;
    DL_K55  : REAL := 0.55;   // 间距比 <1 的屏蔽系数
    DL_K75  : REAL := 0.75;   // 间距比 1~2
    DL_K85  : REAL := 0.85;   // 间距比 >=3
END_VAR
VAR
    rN  : REAL;
    rK  : REAL;
    rRn : REAL;
END_VAR

// 段 1｜预置
rSingleOhm := 0.0;
rTotalOhm := 0.0;
rUtilPct := 0.0;
bOk := FALSE;

IF (rRhoOhmM > DL_EPS) AND (rLenM > DL_EPS) AND (rDiaM > DL_EPS) AND (nRods >= 1) THEN
    // 段 2｜单根电阻
    rSingleOhm := rRhoOhmM / (2.0 * DL_PI * rLenM) * (LN(DL_4 * rLenM / rDiaM) - 1.0);
    IF rSingleOhm < 0.0 THEN
        rSingleOhm := 0.0;
    END_IF;

    // 段 3｜多根并联的屏蔽系数（按间距比选档）
    IF rSpacingRatio < 1.0 THEN
        rK := DL_K55;
    ELSIF rSpacingRatio < 3.0 THEN
        rK := DL_K75;
    ELSE
        rK := DL_K85;
    END_IF;
    rN := INT_TO_REAL(nRods);
    IF nRods > 12 THEN
        rN := 12.0;
    END_IF;
    IF rN <= 1.0 THEN
        rRn := rSingleOhm;
    ELSE
        rRn := rSingleOhm * (1.0 + rK * (rN - 1.0)) / rN;
    END_IF;

    // 段 4｜季节修正与判定
    rTotalOhm := rRn * rSeasonK;
    IF rLimitOhm > DL_EPS THEN
        rUtilPct := rTotalOhm / rLimitOhm * DL_100;
        bOk := rTotalOhm <= rLimitOhm;
    END_IF;
END_IF;

FC_DL_DistGroundingResistanceCalc := rTotalOhm;
END_FUNCTION
