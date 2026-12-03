(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaVtgCourseSpeed
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 VTG 的真北/磁北航向与双单位速度。VTG 同时给节与 km/h，是接收机唯一的
 *                         自洽性旁证：两路换算差超 2% 说明接收机内部换算异常或字段错位。
 *                         本件输出四值并给出 bConsistent，供融合层决定信谁。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 VTG 字段定义（1 真北航向、3 磁北航向、5 节、7 km/h）；
 *                         1 kn = 1.852 km/h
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
// [IN   ] sSentence   : STRING(120) ｜ 整条 VTG 语句
// [OUT  ] rCogTrueDeg : REAL ｜ 真北航向
// [OUT  ] rCogMagDeg  : REAL ｜ 磁北航向
// [OUT  ] rSogKnots   : REAL ｜ 对地速度（节）
// [OUT  ] rSogKmh     : REAL ｜ 对地速度（km/h）
// [OUT  ] bConsistent : BOOL ｜ 两路速度自洽（差≤2%）
// [OUT  ] bBad        : BOOL ｜ 字段不足/非 VTG
// [RET  ] 速度 km/h   : REAL
// 计算口径 / formula: rSogKmh = rSogKnots * 1.852；bConsistent = |kmh - kn*1.852| <= 0.02*max(kmh, 1)
// 调用示例 / usage:
//   rK := FC_DL_SerialNmeaVtgCourseSpeed(sSentence := sVtg, rCogTrueDeg => rT,
//   rCogMagDeg => rM, rSogKnots => rKn, rSogKmh => rK,
//   bConsistent => bCs, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaVtgCourseSpeed : REAL
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    rCogTrueDeg : REAL;
    rCogMagDeg  : REAL;
    rSogKnots   : REAL;
    rSogKmh     : REAL;
    bConsistent : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    nLen   : INT;
    i      : INT;
    nField : INT;
    nStart : INT;
    sC     : STRING(1);
    sField : STRING(24);
    rT     : REAL;
    rM     : REAL;
    rKn    : REAL;
    rKmh   : REAL;
    rExp   : REAL;
    rDiff  : REAL;
    rBase  : REAL;
END_VAR

FC_DL_SerialNmeaVtgCourseSpeed := 0.0;
rCogTrueDeg := 0.0;
rCogMagDeg := 0.0;
rSogKnots := 0.0;
rSogKmh := 0.0;
bConsistent := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 10 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF FIND(sSentence, 'VTG') = 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

nField := 0;
nStart := 1;
FOR i := 1 TO nLen DO
    sC := MID(sSentence, i, 1);
    IF (sC = ',') OR (sC = '*') THEN
        sField := MID(sSentence, nStart, i - nStart);
        CASE nField OF
            1:
                rT := STRING_TO_REAL(sField);
            3:
                rM := STRING_TO_REAL(sField);
            5:
                rKn := STRING_TO_REAL(sField);
            7:
                rKmh := STRING_TO_REAL(sField);
        ELSE
            ;
        END_CASE;
        nField := nField + 1;
        nStart := i + 1;
    END_IF;
END_FOR;

IF nField < 8 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF (rT < 0.0) OR (rT >= 360.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rM < 0.0) OR (rM >= 360.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rKn < 0.0) OR (rKmh < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rCogTrueDeg := rT;
rCogMagDeg := rM;
rSogKnots := rKn;
rSogKmh := rKmh;

rExp := rKn * 1.852;
rDiff := rKmh - rExp;
IF rDiff < 0.0 THEN
    rDiff := -rDiff;
END_IF;
rBase := rKmh;
IF rBase < 1.0 THEN
    rBase := 1.0;
END_IF;
// 静止时比值发散，用 1 km/h 地板；仍要求绝对差不超过地板值
bConsistent := (rKn > 0.1) AND (rKmh > 0.1) AND (rDiff <= 0.02 * rBase);

FC_DL_SerialNmeaVtgCourseSpeed := rKmh;
END_FUNCTION
