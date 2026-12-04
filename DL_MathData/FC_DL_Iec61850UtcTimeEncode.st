(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec61850UtcTimeEncode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 61850 时标
 * 功能 (Function)       :
 *   把“UTC 秒 + 毫秒 + 时钟品质”编成 61850 的 8 字节 UtcTime：
 *   4 字节秒（自 1970-01-01，大端）+ 3 字节秒内分数（1/2^24 秒）+ 1 字节品质。
 *   ① 分数不是毫秒，是 2^-24 秒的分辨率；直接用毫秒填进去会差约 41 倍；
 *   ② REAL 的 24 位尾数恰好能精确表示 2^24 以内的整数，故 ms/1000×2^24 不丢精度，
 *      这是可以用 REAL 而不用 LREAL 的唯一理由，换成别的比例就不成立；
 *   ③ 品质字节里时钟未同步位必须如实置位，否则对端拿去打 SOE 时标会静默错位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61850-7-2:2010 第 6.1.11 节
 *                         （TimeStamp 与 UtcTime 表示）、第 6.1.12 节（TimeQuality）；
 *                         IEC 61850-8-1:2011 附录 A（UtcTime 的 BER 编码为 8 字节定长）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754 单精度
 * 接口约定 (Contract)   : 闰秒未实现，bLeapKnown 由上层校时源给出，本件不猜
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nEpochSec  : 自 1970-01-01T00:00:00Z 的秒数，0..2147483647（到 2038 年）
//   nMilli     : 秒内毫秒 0..999
//   bLeapKnown : 闰秒信息是否已知
//   bClkFail   : 时钟故障
//   bClkUnsync : 时钟未同步（未锁 GPS/PTP 时必须置位）
//   nAccuracy  : 时钟精度档 0..31（0=未指定，越大越差，编码进品质字节高 5 位）
// 计算口径 / formula:
//   frac24 = TRUNC(nMilli / 1000.0 × 16777216.0)，钳位到 16777215
//   字节 1..4 = 秒（大端）；5..7 = frac24（大端）；8 = 品质字节
//   品质字节 = bLeapKnown×1 + bClkFail×2 + bClkUnsync×4 + nAccuracy×8
// 调用示例 / usage:
//   bOk := FC_DL_Iec61850UtcTimeEncode(nEpochSec := nSec, nMilli := 250,
//            bLeapKnown := TRUE, bClkFail := FALSE, bClkUnsync := FALSE,
//            nAccuracy := 3, aB := aOut, nErr => nE);
// 扫描周期 / 每个需带时标的事件/采样调用一次；时标源须与采样中断同源
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 已知边界 / limit: nEpochSec 超过 2147483647（2038-01-19）须改用 UDINT 版本
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec61850UtcTimeEncode : BOOL
VAR_INPUT
    nEpochSec  : DINT;
    nMilli     : INT;
    bLeapKnown : BOOL;
    bClkFail   : BOOL;
    bClkUnsync : BOOL;
    nAccuracy  : INT;
END_VAR
VAR_OUTPUT
    aB   : ARRAY[1..8] OF INT;
    nErr : INT;   // 0 正常 / 1 秒越界 / 2 毫秒越界 / 3 精度档越界
END_VAR
VAR
    i     : INT;
    rFrac : REAL;
    nFrac : DINT;
    nQ    : INT;
END_VAR

// 段 1｜预置
nErr := 0;
FOR i := 1 TO 8 DO
    aB[i] := 0;
END_FOR;
nFrac := 0;
nQ := 0;

// 段 2｜入参守卫
IF (nEpochSec < 0) OR (nEpochSec > 2147483647) THEN
    nErr := 1;
    FC_DL_Iec61850UtcTimeEncode := FALSE;
    RETURN;
END_IF;
IF (nMilli < 0) OR (nMilli > 999) THEN
    nErr := 2;
    FC_DL_Iec61850UtcTimeEncode := FALSE;
    RETURN;
END_IF;
IF (nAccuracy < 0) OR (nAccuracy > 31) THEN
    nErr := 3;
    FC_DL_Iec61850UtcTimeEncode := FALSE;
    RETURN;
END_IF;

// 段 3｜秒内分数（2^-24 s 分辨率）
rFrac := nMilli;
rFrac := rFrac / 1000.0;
rFrac := rFrac * 16777216.0;
nFrac := TRUNC(rFrac);
IF nFrac > 16777215 THEN
    nFrac := 16777215;     // 999.999… ms 的向上取整保护，绝不溢出 3 字节
END_IF;
IF nFrac < 0 THEN
    nFrac := 0;
END_IF;

// 段 4｜秒（大端 4 字节）
aB[1] := (nEpochSec / 16777216) MOD 256;
aB[2] := (nEpochSec / 65536) MOD 256;
aB[3] := (nEpochSec / 256) MOD 256;
aB[4] := nEpochSec MOD 256;

// 段 5｜分数（大端 3 字节）
aB[5] := (nFrac / 65536) MOD 256;
aB[6] := (nFrac / 256) MOD 256;
aB[7] := nFrac MOD 256;

// 段 6｜品质字节
IF bLeapKnown THEN
    nQ := nQ + 1;
END_IF;
IF bClkFail THEN
    nQ := nQ + 2;
END_IF;
IF bClkUnsync THEN
    nQ := nQ + 4;
END_IF;
nQ := nQ + nAccuracy * 8;
aB[8] := nQ;

FC_DL_Iec61850UtcTimeEncode := TRUE;
END_FUNCTION
