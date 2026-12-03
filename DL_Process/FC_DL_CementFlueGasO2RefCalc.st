(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementFlueGasO2RefCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水泥（烟气折算）
 * 功能 (Function)       : 烟气组分折算到基准含氧量。所有排放指标（NOx/SO2/CO/粉尘）
 *                         必须折算到同一基准氧含量才可比：窑尾漏风越多，实测浓度被
 *                         稀释得越低，原始数据越好看，但绝对排放量没变。折算系数
 *                         k=(21−O2基准)/(21−O2实测) 正好把这个稀释还原：实测氧高于基准时
 *                         k>1（还原抬高），低于基准时 k<1（还原为稀释），方向由两侧氧差
 *                         决定，不可一律乘大于 1 的系数。
 *                         实测氧含量接近 21% 时系数发散（分母趋零），必须拦断而不是
 *                         输出一个巨大数字——那会被报表当成真实超标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 4915 水泥工业大气污染物排放
 *                         标准基准氧含量折算式（基准 10%）与 HJ 75 固定污染源监测规范；
 *                         发散拦截与系数分级为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 浓度 %（或 ppm，本件只做比例换算，单位无关），氧含量 %。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rMeasPct   : REAL ｜ 实测组分浓度（% 或 ppm，与输出同单位）
// [IN   ] rO2MeasPct: REAL ｜ 实测氧含量 %
// [IN   ] rO2RefPct  : REAL ｜ 基准氧含量 %（水泥窑 10.0）
// [OUT  ] rRefPct    : REAL ｜ 折算后浓度（同输入单位）
// [OUT  ] rFactor    : REAL ｜ 折算系数（>0）
// [OUT  ] nLevel     : INT  ｜ 0 正常 1 系数偏大（漏风可疑） 2 无法折算
// [OUT  ] bBad       : BOOL ｜ 入参非法
// [RET  ] 折算浓度   : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula: k=(21−O2基准)/(21−O2实测)；折算浓度=实测×k
// 调用示例 / usage:
//   rC := FC_DL_CementFlueGasO2RefCalc(rMeasPct := 320.0, rO2MeasPct := 12.0,
//           rO2RefPct := 10.0, rRefPct => rRf, rFactor => rK,
//           nLevel => nLv, bBad => bB);   // k=11/9=1.222
// 扫描周期 / 慢周期（5~10 s，与在线分析仪刷新同步）
// 运行环境 / env:   IEC 61131-3 标准 ST；干基口径，湿基测量须先除水再折算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CementFlueGasO2RefCalc : REAL
VAR_INPUT
    rMeasPct    : REAL;   // 实测浓度 [-] / Measured value [-]
    rO2MeasPct  : REAL;   // 实测氧 [%] / Measured O2 [%]
    rO2RefPct   : REAL;   // 基准氧 [%] / Reference O2 [%]
END_VAR
VAR_OUTPUT
    rRefPct : REAL;   // 折算浓度 [-] / Reference value [-]
    rFactor : REAL;   // 折算系数 [-] / Correction factor [-]
    nLevel  : INT;    // 等级 / Level
    bBad    : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rNum : REAL;   // 分子 [%] / Numerator [%]
    rDen : REAL;   // 分母 [%] / Denominator [%]
END_VAR
VAR CONSTANT
    DL_BIG    : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_O2_AIR : REAL := 21.0;     // 空气氧含量 [%] / Oxygen in air [%]
    DL_DEN_MIN: REAL := 1.0;      // 分母下限 [%] / Minimum denominator [%]
    DL_K_WARN : REAL := 1.60;     // 系数关注 [-] / Factor watch
END_VAR

// 段 1｜预置
FC_DL_CementFlueGasO2RefCalc := -1.0;
rRefPct := 0.0;
rFactor := 0.0;
nLevel := 0;
bBad := FALSE;
rNum := 0.0;
rDen := 0.0;

// 段 2｜非有限拦截
IF NOT (rMeasPct > -DL_BIG AND rMeasPct < DL_BIG)
   OR NOT (rO2MeasPct > -DL_BIG AND rO2MeasPct < DL_BIG)
   OR NOT (rO2RefPct > -DL_BIG AND rO2RefPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：基准氧须落在 [0,21)；实测氧须 (0,21)，等于 21 时分母为 0
IF (rO2RefPct < 0.0) OR (rO2RefPct >= DL_O2_AIR) THEN
    bBad := TRUE;   // 基准氧 21% 相当于纯空气，无折算意义
    RETURN;
END_IF;
IF (rO2MeasPct <= 0.0) OR (rO2MeasPct >= DL_O2_AIR) THEN
    bBad := TRUE;   // 实测 21% 即全空气，系数发散
    RETURN;
END_IF;
IF rMeasPct < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜折算：分母再设绝对下限，防极端工况把系数放大到无意义
rNum := DL_O2_AIR - rO2RefPct;
rDen := DL_O2_AIR - rO2MeasPct;
IF rDen < DL_DEN_MIN THEN
    rDen := DL_DEN_MIN;   // 20% 以上氧含量已属设备故障，钳制后由等级提示
    nLevel := 2;
END_IF;
rFactor := rNum / rDen;
rRefPct := rMeasPct * rFactor;

// 段 5｜分级：系数明显大于 1 说明实测氧高于基准，通常为窑尾漏风或取点靠后
IF nLevel < 2 THEN
    IF rFactor > DL_K_WARN THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF;
END_IF;

FC_DL_CementFlueGasO2RefCalc := rRefPct;
END_FUNCTION
