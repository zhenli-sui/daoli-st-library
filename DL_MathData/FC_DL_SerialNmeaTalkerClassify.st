(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialNmeaTalkerClassify
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·数据格式（NMEA 0183）
 * 功能 (Function)       : 解语句的 talker 标识与语句类型。多星座接收机会同时吐 GP/GL/GA/BD/GN 五种前缀，
 *                         同一时刻既可能收到 GPS 的 GGA 也可能收到北斗的 GGA；融合层若不按
 *                         星座分开缓存，会把两套星历算出的位置互相覆盖，表现为「位置每秒跳
 *                         十几米」。本件给出星座号与语句类型码，供上层分组。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 NMEA 0183 v4.11 语句格式 $ttsss,...；talker ID 分配表（GP/GL/GA/BD/GB/GN/GQ）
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
// [IN   ] sSentence  : STRING(120) ｜ 整条语句
// [OUT  ] sTalker    : STRING(2)  ｜ talker 标识
// [OUT  ] sType      : STRING(3)  ｜ 语句类型（GGA/RMC/...）
// [OUT  ] nConstell  : INT  ｜ 星座号
// [OUT  ] bGroupable : BOOL ｜ 可参与多星座分组（星座号 1~6）
// [OUT  ] bBad       : BOOL ｜ 长度不足或语句头非法
// [RET  ] 星座号      : INT
// 计算口径 / formula: talker 取 '$' 后 2 字符，类型取紧随的 3 字符；CASE 映射星座号
// 调用示例 / usage:
//   nC := FC_DL_SerialNmeaTalkerClassify(sSentence := sLine, sTalker => sTk,
//   sType => sTp, nConstell => nC, bGroupable => bGrp, bBad => bBd);
// 扫描周期 / scan:  100 ms ~ 1 s 级；接收语句后即时解析，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖任何厂商库
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SerialNmeaTalkerClassify : INT
VAR_INPUT
    sSentence : STRING(120);
END_VAR
VAR_OUTPUT
    sTalker    : STRING(2);
    sType      : STRING(3);
    nConstell  : INT;
    bGroupable : BOOL;
    bBad       : BOOL;
END_VAR
VAR
    nLen    : INT;
    nOfs    : INT;
    sA      : STRING(2);
    sB      : STRING(2);
    bKnownA : BOOL;
    bKnownB : BOOL;
END_VAR

FC_DL_SerialNmeaTalkerClassify := 0;
nConstell := 0;
bGroupable := FALSE;
bBad := FALSE;

nLen := LEN(sSentence);
IF nLen < 6 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 兼容两种入参：带前导 '$' 的整句，或已剥掉该前导符的语句体。
// 判据：第 1~2 字符不是已知 talker，而第 2~3 字符是，说明首字符是前导符。
// （本编译器把该符号当转义符，源码里不能直接书写，故用两侧比对代替查找。）
sA := MID(sSentence, 1, 2);
sB := MID(sSentence, 2, 2);
bKnownA := (sA = 'GP') OR (sA = 'GL') OR (sA = 'GA') OR (sA = 'BD')
           OR (sA = 'GB') OR (sA = 'GN') OR (sA = 'GQ');
bKnownB := (sB = 'GP') OR (sB = 'GL') OR (sB = 'GA') OR (sB = 'BD')
           OR (sB = 'GB') OR (sB = 'GN') OR (sB = 'GQ');

IF bKnownA THEN
    nOfs := 1;
ELSIF bKnownB THEN
    nOfs := 2;
ELSE
    bBad := TRUE;
    RETURN;
END_IF;

sTalker := MID(sSentence, nOfs, 2);
sType := MID(sSentence, nOfs + 2, 3);

IF LEN(sTalker) < 2 THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF sTalker = 'GP' THEN
    nConstell := 1;
ELSIF sTalker = 'GL' THEN
    nConstell := 2;
ELSIF sTalker = 'GA' THEN
    nConstell := 3;
ELSIF sTalker = 'BD' THEN
    nConstell := 4;
ELSIF sTalker = 'GB' THEN
    nConstell := 4;
ELSIF sTalker = 'GN' THEN
    nConstell := 5;
ELSIF sTalker = 'GQ' THEN
    nConstell := 6;
ELSE
    nConstell := 0;
END_IF;

bGroupable := (nConstell >= 1) AND (nConstell <= 6);
FC_DL_SerialNmeaTalkerClassify := nConstell;
END_FUNCTION
