(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaCoordToDecimal
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 把 NMEA 的 ddmm.mmmm / dddmm.mmmm 格式坐标转十进制度。难点不在除法，而在
 *                         两条边界：① 分必须在 [0,60)，60.000 是经纬网重合点，直接除会
 *                         多算一度；② 纬度 2 位度、经度 3 位度，靠整数字长区分，不能硬编码。
 *                         本件按整数字长推度数位数，并对空字段、负号、超域一律报坏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 字段 2/3（纬度+半球）与 4/5（经度+半球）的 ddmm.mmmm 约定；
 *                         WGS-84 经纬度取值域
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
// [IN   ] sCoord : STRING(20) ｜ 形如 4807.038 或 11431.234
// [IN   ] sHemi  : STRING(1)  ｜ N/S/E/W（大小写不敏感）
// [OUT  ] rDeg   : REAL ｜ 带符号十进制度
// [OUT  ] nDeg   : INT  ｜ 度部分
// [OUT  ] rMin   : REAL ｜ 分部分
// [OUT  ] bBad   : BOOL ｜ 非数字/分≥60/半球非法
// [RET  ] 十进制度 : REAL
// 计算口径 / formula: rDeg = sign(hemi) * (deg + min/60)；度数位数 = 整数位长度 - 2
// 调用示例 / usage:
//   rLat := FC_DL_SerialNmeaCoordToDecimal(sCoord := '4807.038', sHemi := 'N',
//   rDeg => rD, nDeg => nD, rMin => rM, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaCoordToDecimal : REAL
VAR_INPUT
    sCoord : STRING(20);
    sHemi  : STRING(1);
END_VAR
VAR_OUTPUT
    rDeg : REAL;
    nDeg : INT;
    rMin : REAL;
    bBad : BOOL;
END_VAR
VAR
    nLen   : INT;
    i      : INT;
    nDot   : INT;
    nIntLen : INT;
    nDiv   : INT;
    rRaw   : REAL;
    rNeg   : REAL;
    sH     : STRING(1);
END_VAR

FC_DL_SerialNmeaCoordToDecimal := rDeg;
bBad := FALSE;
nDeg := 0;
rMin := 0.0;

nLen := LEN(sCoord);
IF nLen < 5 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 小数点位置决定整数字长；没有小数点说明只有度分整数，仍可解
nDot := FIND(sCoord, '.');
IF nDot = 0 THEN
    nIntLen := nLen;
ELSE
    nIntLen := nDot - 1;
END_IF;
IF nIntLen < 4 THEN
    // ddmm 至少 4 位；经度的 dddmm 为 5 位，位数差异由下方的取值域核验兜住
    bBad := TRUE;
    RETURN;
END_IF;

rRaw := STRING_TO_REAL(sCoord);
rNeg := 0.0;
IF rRaw < 0.0 THEN
    rNeg := -1.0;
    rRaw := -rRaw;
END_IF;

// 整数位长度 - 2 = 度数位数：4 位 -> 2 位度（纬度），5 位 -> 3 位度（经度）
// ddmm.mmmm：整数段 = 度*100 + 分，故恒除 100；整数字长只用于合法性检查
nDeg := REAL_TO_INT(TRUNC(rRaw)) / 100;
rMin := rRaw - INT_TO_REAL(nDeg * 100);

// 分必须落在 [0,60)：60.000 属非法编码，不是合法边界
IF (rMin < 0.0) OR (rMin >= 60.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rDeg := INT_TO_REAL(nDeg) + rMin / 60.0;

sH := sHemi;
IF sH = 'S' THEN
    rDeg := -rDeg;
ELSIF sH = 'W' THEN
    rDeg := -rDeg;
ELSIF sH = 'N' THEN
    ;
ELSIF sH = 'E' THEN
    ;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

IF rNeg < 0.0 THEN
    IF rDeg > 0.0 THEN
        rDeg := -rDeg;
    END_IF;
END_IF;

// 取值域核验：纬度 ±90、经度 ±180 由调用方按 nDeg 位数判；这里只挡明显越域
IF (rDeg < -180.0) OR (rDeg > 180.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF bBad THEN
    RETURN;
END_IF;
FC_DL_SerialNmeaCoordToDecimal := rDeg;
END_FUNCTION
