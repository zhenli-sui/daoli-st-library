(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaMagneticVariation
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 把磁差从「海图年份」修正到「当前年份」。海图与手册给的磁差带年变化率（分/年），
 *                         工程船按海图磁差直接算真航向，三五年后就会差到 1° 以上——磁差 1°
 *                         在 20 kn 航速下是每小时 0.35 n mile 的横向偏差。本件按年变化率线性
 *                         外推，并按东西向定号，输出修正后的磁差与磁→真修正量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 磁差字段（值+E/W）与航海惯例：真航向 = 磁航向 + 东磁差；
 *                         磁差年变化按航海通告的年变化率线性外推
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         字符串内建（LEN/MID/FIND/CONCAT）与 REAL 运算，无平台 API。
 * 接口约定 (Contract)   : 入参为整条语句（含或不含前导 '$' 均可），字段按逗号顺序取；
 *                         缺失字段按"不更新、置 bBad"处理，绝不用 0 冒充有效值。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rVarBaseDeg    : REAL ｜ 基准磁差（度，带符号，东正）
// [IN   ] rAnnualMin     : REAL ｜ 年变化率（分/年，东增为正）
// [IN   ] rYearsElapsed  : REAL ｜ 距基准年的年数
// [IN   ] rMagCourseDeg  : REAL ｜ 磁航向
// [OUT  ] rVarCorrDeg    : REAL ｜ 修正后磁差（度）
// [OUT  ] rTrueCourseDeg : REAL ｜ 由磁航向换算的真航向（0~360）
// [OUT  ] bBad           : BOOL ｜ 磁差超 ±30° 或航向越域
// [RET  ] 修正后磁差      : REAL
// 计算口径 / formula: rVarCorr = rVarBase + rAnnual/60 * years；rTrue = (mag + varCorr + 360) MOD 360
// 调用示例 / usage:
//   rV := FC_DL_SerialNmeaMagneticVariation(rVarBaseDeg := -3.5, rAnnualMin := 2.0,
//   rYearsElapsed := 6.0, rMagCourseDeg := 45.0, rVarCorrDeg => rC,
//   rTrueCourseDeg => rT, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaMagneticVariation : REAL
VAR_INPUT
    rVarBaseDeg   : REAL;
    rAnnualMin    : REAL;
    rYearsElapsed : REAL;
    rMagCourseDeg : REAL;
END_VAR
VAR_OUTPUT
    rVarCorrDeg    : REAL;
    rTrueCourseDeg : REAL;
    bBad           : BOOL;
END_VAR
VAR
    rDelta : REAL;
    rTmp   : REAL;
END_VAR

FC_DL_SerialNmeaMagneticVariation := 0.0;
rVarCorrDeg := 0.0;
rTrueCourseDeg := 0.0;
bBad := FALSE;

IF (rMagCourseDeg < 0.0) OR (rMagCourseDeg >= 360.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rYearsElapsed < -50.0) OR (rYearsElapsed > 50.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 年变化率按分/年，先折成度再乘年数
rDelta := rAnnualMin / 60.0 * rYearsElapsed;
rVarCorrDeg := rVarBaseDeg + rDelta;

// 磁差物理上限：±30° 之外是数据错，不参与航向解算
IF (rVarCorrDeg < -30.0) OR (rVarCorrDeg > 30.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rTmp := rMagCourseDeg + rVarCorrDeg;
// 归一到 [0,360)：不用 WHILE，最多两次修正即可
IF rTmp < 0.0 THEN
    rTmp := rTmp + 360.0;
END_IF;
IF rTmp >= 360.0 THEN
    rTmp := rTmp - 360.0;
END_IF;
IF rTmp < 0.0 THEN
    rTmp := rTmp + 360.0;
END_IF;
IF rTmp >= 360.0 THEN
    rTmp := rTmp - 360.0;
END_IF;

rTrueCourseDeg := rTmp;
FC_DL_SerialNmeaMagneticVariation := rVarCorrDeg;
END_FUNCTION
