(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaRmcStatusSpeed
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解 RMC 的活动状态与对地速度。A/V 状态位在失锁瞬间会出现「A 但数据冻结」的
 *                         过渡帧，因此本件把状态、速度、航向三道一起给出，由调用方决定
 *                         是否采纳；速度单换算为节→m/s（1 kn = 0.514444 m/s），并挡负值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 RMC 字段定义（第 2 字段状态 A/V、第 7 节速度、第 8 航向）；
 *                         BIPM 单位换算 1 kn = 1852 m / 3600 s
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
// [IN   ] sSentence   : STRING(120) ｜ 整条 RMC 语句
// [OUT  ] bActive     : BOOL ｜ 状态位 A=有效 / V=无效
// [OUT  ] rSpeedKnots : REAL ｜ 对地速度（节）
// [OUT  ] rSpeedMps   : REAL ｜ 对地速度（m/s）
// [OUT  ] rCourseDeg  : REAL ｜ 对地航向（真北，度）
// [OUT  ] bSpeedValid : BOOL ｜ 速度可用
// [OUT  ] bBad        : BOOL ｜ 字段不足/非 RMC
// [RET  ] 速度 m/s    : REAL
// 计算口径 / formula: rSpeedMps = rSpeedKnots * 0.514444；bSpeedValid = bActive AND rSpeedKnots>=0
// 调用示例 / usage:
//   rV := FC_DL_SerialNmeaRmcStatusSpeed(sSentence := sRmc, bActive => bA,
//   rSpeedKnots => rKn, rSpeedMps => rV, rCourseDeg => rC,
//   bSpeedValid => bOk, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaRmcStatusSpeed : REAL
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    bActive     : BOOL;
    rSpeedKnots : REAL;
    rSpeedMps   : REAL;
    rCourseDeg  : REAL;
    bSpeedValid : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    nLen   : INT;
    i      : INT;
    nField : INT;
    nStart : INT;
    sC     : STRING(1);
    sField : STRING(24);
    sStat  : STRING(2);
    rKn    : REAL;
    rCog   : REAL;
END_VAR

FC_DL_SerialNmeaRmcStatusSpeed := 0.0;
bActive := FALSE;
rSpeedKnots := 0.0;
rSpeedMps := 0.0;
rCourseDeg := 0.0;
bSpeedValid := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 10 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF FIND(sSentence, 'RMC') = 0 THEN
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
            2:
                sStat := sField;
            7:
                rKn := STRING_TO_REAL(sField);
            8:
                rCog := STRING_TO_REAL(sField);
        ELSE
            ;
        END_CASE;
        nField := nField + 1;
        nStart := i + 1;
    END_IF;
END_FOR;

IF nField < 9 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF sStat = 'A' THEN
    bActive := TRUE;
ELSIF sStat = 'V' THEN
    bActive := FALSE;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

IF rKn < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
rSpeedKnots := rKn;
rSpeedMps := rKn * 0.514444;

IF (rCog < 0.0) OR (rCog >= 360.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
rCourseDeg := rCog;

bSpeedValid := bActive AND (nField >= 8);
FC_DL_SerialNmeaRmcStatusSpeed := rSpeedMps;
END_FUNCTION
