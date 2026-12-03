(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaHdtHeadingWrap
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 把 HDT 的原始航向做回绕归一与转向速率限幅。两个必踩的坑：① 359°→1° 直接相减
 *                         得 −358°，转向判别会当成左满舵；② 归一化后若不做限幅，接收机单帧
 *                         跳变会让舵机跟着抖。本件用最短路径求带符号差，再按 dt 限幅。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 HDT 字段（1 真航向、2 标识 T）；圆周角最短路径与转向速率惯例
 *                         （船舶一般 ≤3°/s）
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
// [IN   ] rRawHeadingDeg : REAL ｜ 原始航向（可能为负或 ≥360）
// [IN   ] rPrevHeadingDeg: REAL ｜ 上一周期航向（首次调用传同值）
// [IN   ] rMaxRateDegS   : REAL ｜ 允许转向速率上限（度/秒）
// [IN   ] rDtS           : REAL ｜ 周期（秒）
// [OUT  ] rHeadingDeg    : REAL ｜ 归一后航向 0~360
// [OUT  ] rDeltaDeg      : REAL ｜ 带符号最短转向
// [OUT  ] rRateDegS      : REAL ｜ 实际转向速率
// [OUT  ] bLimited       : BOOL ｜ 是否被限幅
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 归一航向        : REAL
// 计算口径 / formula: d = h - prev；d>180 则 d-=360；d<-180 则 d+=360；|d| > max*d t 时限幅
// 调用示例 / usage:
//   rH := FC_DL_SerialNmeaHdtHeadingWrap(rRawHeadingDeg := 359.5, rPrevHeadingDeg := 1.0,
//   rMaxRateDegS := 3.0, rDtS := 1.0, rHeadingDeg => rN, rDeltaDeg => rD,
//   rRateDegS => rR, bLimited => bL, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaHdtHeadingWrap : REAL
VAR_INPUT
    rRawHeadingDeg  : REAL;
    rPrevHeadingDeg : REAL;
    rMaxRateDegS    : REAL;
    rDtS            : REAL;
END_VAR
VAR_OUTPUT
    rHeadingDeg : REAL;
    rDeltaDeg   : REAL;
    rRateDegS   : REAL;
    bLimited    : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rH    : REAL;
    rPrev : REAL;
    rD    : REAL;
    rCap  : REAL;
END_VAR

FC_DL_SerialNmeaHdtHeadingWrap := 0.0;
rHeadingDeg := 0.0;
rDeltaDeg := 0.0;
rRateDegS := 0.0;
bLimited := FALSE;
bBad := FALSE;

IF rDtS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMaxRateDegS <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
// 原始航向允许跨一两个整圈，超出 ±720 视为数据错
IF (rRawHeadingDeg < -720.0) OR (rRawHeadingDeg > 720.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

rH := rRawHeadingDeg;
// 归一：最多两次加减即够（±720 输入）
IF rH < 0.0 THEN
    rH := rH + 360.0;
END_IF;
IF rH < 0.0 THEN
    rH := rH + 360.0;
END_IF;
IF rH >= 360.0 THEN
    rH := rH - 360.0;
END_IF;
IF rH >= 360.0 THEN
    rH := rH - 360.0;
END_IF;

rPrev := rPrevHeadingDeg;
IF rPrev < 0.0 THEN
    rPrev := rPrev + 360.0;
END_IF;
IF rPrev >= 360.0 THEN
    rPrev := rPrev - 360.0;
END_IF;

rD := rH - rPrev;
// 最短路径：359->1 得 +2，而不是 -358
IF rD > 180.0 THEN
    rD := rD - 360.0;
END_IF;
IF rD < -180.0 THEN
    rD := rD + 360.0;
END_IF;

rCap := rMaxRateDegS * rDtS;
IF rD > rCap THEN
    rD := rCap;
    bLimited := TRUE;
ELSIF rD < -rCap THEN
    rD := -rCap;
    bLimited := TRUE;
END_IF;

rHeadingDeg := rH;
rDeltaDeg := rD;
rRateDegS := rD / rDtS;
IF bLimited THEN
    rHeadingDeg := rPrev + rD;
    IF rHeadingDeg < 0.0 THEN
        rHeadingDeg := rHeadingDeg + 360.0;
    END_IF;
    IF rHeadingDeg >= 360.0 THEN
        rHeadingDeg := rHeadingDeg - 360.0;
    END_IF;
END_IF;

FC_DL_SerialNmeaHdtHeadingWrap := rHeadingDeg;
END_FUNCTION
