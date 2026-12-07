(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusFunction08CounterParse
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         功能码 08（诊断）子功能解析与计数器语义。08 是个「一个功能码挂十几个子功能」的容器：
 *                         0x0000 是回环测试，0x0001 重启通信，0x000A 清计数器，0x000B~0x0012 分别是总线报文数、
 *                         CRC 错、异常数、从站报文数、从站无应答、从站 NAK、从站忙、字符溢出。
 *                         现场排查通信用它最省事：CRC 错计数器在涨说明线路干扰，异常数在涨说明组态不匹配，
 *                         无应答在涨说明丢站——但这要求按子功能正确分派，把 0x000B 当数据读出来是没意义的。
 *                         本件只做子功能分派与语义标注，计数器读到多少由调用方从数据域取。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus Application Protocol V1.1b3 第 6.8 节 Diagnostics（子功能 0x0000/0x0001/0x0004/
 *                         0x000A~0x0012 定义）；子功能→计数器语义映射表为独立整理。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 子功能码 0~0xFFFF，计数值 0~65535。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSubFunc : INT ｜ 子功能码（0x0000~0x0012）
// [IN   ] nDataVal : INT ｜ 数据域原文（回环数据或计数值）
// [OUT  ] nCounterKind : INT ｜ 0 非计数器 1 总线报文 2 CRC错 3 异常 4 从站报文
// [OUT  ] bIsCounter   : BOOL ｜ 是否计数器类子功能
// [OUT  ] bIsClear     : BOOL ｜ 是否清计数器（0x000A）
// [OUT  ] bIsLoopback  : BOOL ｜ 是否回环测试（0x0000）
// [OUT  ] nCounterVal  : INT ｜ 计数器值（非计数器类给 0）
// [OUT  ] nLevel       : INT ｜ 0 已知子功能 1 保留/未定义 2 入参非法
// [OUT  ] bBad         : BOOL ｜ 入参非法
// 计算口径 / formula:
//   0x0000 回环、0x0001 重启通信、0x0004 强制侦听模式、0x000A 清计数器
//   0x000B 总线报文数、0x000C 总线通信错、0x000D 从站异常数、0x000E 从站报文数
//   0x000F 从站无应答、0x0010 从站 NAK、0x0011 从站忙、0x0012 字符溢出
//   计数器类子功能把 nDataVal 原样作为计数值返回，不做累加（累加属从站内部状态）
// 调用示例 / usage:
//   nKind := FC_DL_ModbusFunction08CounterParse(nSubFunc := 16#000B, nDataVal := 42,
//           nCounterKind => nK, bIsCounter => bIc, bIsClear => bCl,
//           bIsLoopback => bLp, nCounterVal => nCv, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每次收到 08 请求或应答时）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusFunction08CounterParse : INT
VAR_INPUT
    nSubFunc : INT;   // 子功能码 [-] / Sub-function code
    nDataVal : INT;   // 数据域 [-] / Data field
END_VAR
VAR_OUTPUT
    nCounterKind : INT;   // 计数器类别 [-] / Counter kind
    bIsCounter   : BOOL;  // 计数器类 [-] / Is counter
    bIsClear     : BOOL;  // 清计数器 [-] / Clear counters
    bIsLoopback  : BOOL;  // 回环测试 [-] / Loopback
    nCounterVal  : INT;   // 计数值 [-] / Counter value
    nLevel       : INT;   // 等级 / Level
    bBad         : BOOL;  // 非法 / Bad
END_VAR
VAR CONSTANT
    DL_MINUX : INT := 65535;   // 数据域上限 [-] / max 16 bit
END_VAR

// 段 1｜预置
FC_DL_ModbusFunction08CounterParse := 0;
nCounterKind := 0;
bIsCounter := FALSE;
bIsClear := FALSE;
bIsLoopback := FALSE;
nCounterVal := 0;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nSubFunc < 0) OR (nSubFunc > DL_MINUX) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (nDataVal < 0) OR (nDataVal > DL_MINUX) THEN
    bBad := TRUE;    // 数据域按 16 位无符号解释，越界说明打包错位
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜特殊子功能
IF nSubFunc = 0 THEN
    bIsLoopback := TRUE;    // 0x0000：数据域原样回送
    nCounterKind := 0;
ELSIF nSubFunc = 10 THEN
    bIsClear := TRUE;       // 0x000A：清全部计数器
    nCounterKind := 0;
ELSIF nSubFunc = 11 THEN
    nCounterKind := 1;      // 0x000B 总线报文数
ELSIF nSubFunc = 12 THEN
    nCounterKind := 2;      // 0x000C 总线通信错（含 CRC/奇偶）
ELSIF nSubFunc = 13 THEN
    nCounterKind := 3;      // 0x000D 从站异常应答数
ELSIF nSubFunc = 14 THEN
    nCounterKind := 4;      // 0x000E 从站收到报文数
ELSIF (nSubFunc >= 15) AND (nSubFunc <= 18) THEN
    nCounterKind := 5;      // 0x000F~0x0012 从站侧细分计数（无应答/NAK/忙/溢出）
ELSE
    nCounterKind := 0;
    nLevel := 1;            // 未定义或厂商自定义子功能
END_IF;

// 段 4｜计数器类取数据域原值
IF nCounterKind <> 0 THEN
    bIsCounter := TRUE;
    nCounterVal := nDataVal;
END_IF;

FC_DL_ModbusFunction08CounterParse := nCounterKind;
END_FUNCTION
