(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104QdsFrameUnpack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 品质描述词 QDS 位域解包。QDS 字节：IV(bit7) 无效、NT(bit6) 非当前、
 *                         SB(bit5) 被取代、BL(bit4) 被闭锁、bit3~1 保留、OV(bit0) 溢出。
 *                         这些位不是"参考信息"：BL=1 表示该点被闭锁、禁止遥控；OV=1 表示
 *                         测量值已超量程、数值不可信。只取数值不看品质，会把溢出值当正常值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-101 第 7.2.1.1 节
 *                         品质描述词定义；独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；BYTE 位与运算。
 * 接口约定 (Contract)   : 输入 QDS 字节；输出五位标志与可用性等级。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nQds      : BYTE ｜ 品质描述词字节
// [OUT  ] bInvalid  : BOOL ｜ IV 无效（bit7）
// [OUT  ] bNotTopical: BOOL ｜ NT 非当前（bit6）
// [OUT  ] bSubstituted: BOOL｜ SB 被取代（bit5）
// [OUT  ] bBlocked  : BOOL ｜ BL 被闭锁（bit4）
// [OUT  ] bOverflow : BOOL ｜ OV 溢出（bit0）
// [OUT  ] nUsability: INT  ｜ 0 可用 1 降级 2 不可用
// [OUT  ] bBad      : BOOL ｜ 保留位非零（位域解读存疑）
// [RET  ] 可用性等级: INT
// 计算口径 / formula: 逐位与掩码；IV 或 OV → 不可用；NT/SB → 降级
// 调用示例 / usage:
//   nU := FC_DL_Iec104QdsFrameUnpack(nQds := 16#41, bInvalid => bI, bNotTopical => bN,
//   bSubstituted => bS, bBlocked => bBk, bOverflow => bO, nUsability => nU, bBad => bB);
// 扫描周期 / scan:  事件触发（每个信息对象解析时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；保留位 bit3~1 非零只提示，不判死
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104QdsFrameUnpack : INT
VAR_INPUT
    nQds : BYTE;   // 品质描述词 / Quality descriptor
END_VAR
VAR_OUTPUT
    bInvalid     : BOOL;   // IV 无效 / Invalid
    bNotTopical  : BOOL;   // NT 非当前 / Not topical
    bSubstituted : BOOL;   // SB 被取代 / Substituted
    bBlocked     : BOOL;   // BL 闭锁 / Blocked
    bOverflow    : BOOL;   // OV 溢出 / Overflow
    nUsability   : INT;    // 可用性 / Usability
    bBad         : BOOL;   // 保留位异常 / Reserved bits set
END_VAR
VAR CONSTANT
    M_IV : BYTE := 16#80;   // 无效位 / Invalid bit
    M_NT : BYTE := 16#40;   // 非当前位 / Not topical bit
    M_SB : BYTE := 16#20;   // 被取代位 / Substituted bit
    M_BL : BYTE := 16#10;   // 闭锁位 / Blocked bit
    M_RSV: BYTE := 16#0E;   // 保留位 / Reserved bits
    M_OV : BYTE := 16#01;   // 溢出位 / Overflow bit
END_VAR

FC_DL_Iec104QdsFrameUnpack := 0;
bInvalid := FALSE;
bNotTopical := FALSE;
bSubstituted := FALSE;
bBlocked := FALSE;
bOverflow := FALSE;
nUsability := 0;
bBad := FALSE;

IF (nQds AND M_IV) <> 0 THEN
    bInvalid := TRUE;
END_IF;
IF (nQds AND M_NT) <> 0 THEN
    bNotTopical := TRUE;
END_IF;
IF (nQds AND M_SB) <> 0 THEN
    bSubstituted := TRUE;
END_IF;
IF (nQds AND M_BL) <> 0 THEN
    bBlocked := TRUE;
END_IF;
IF (nQds AND M_OV) <> 0 THEN
    bOverflow := TRUE;
END_IF;
IF (nQds AND M_RSV) <> 0 THEN
    bBad := TRUE;
END_IF;

// 分级：无效或溢出直接不可用；非当前/被取代属降级（值可用但需标注来源）
IF bInvalid OR bOverflow THEN
    nUsability := 2;
ELSIF bNotTopical OR bSubstituted THEN
    nUsability := 1;
ELSE
    nUsability := 0;
END_IF;

FC_DL_Iec104QdsFrameUnpack := nUsability;
END_FUNCTION
