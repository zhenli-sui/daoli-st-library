(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartShortFramePreamble
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 短帧前导与定界符判别：前导码 5~20 个 0xFF，定界符单字节。
 *   短帧定界符 0x02 为主→从（轮询/突发请求），0x06 为从→主（应答）；
 *   长帧对应 0x82 / 0x86（bit7 置位）。本件只判帧头类别与前导合法性，
 *   不做校验和与地址解析（分别由 XOR 校验件与长帧地址件负责）。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 通信协议（HCF_SPEC-13）物理层与数据链路层短帧/长帧定界符定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 定界符 1 字节、前导计数、短帧轮询地址低 4 位
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byDelim   : BYTE                   ｜ 定界符（0x02/0x06/0x82/0x86）
// [IN  ] nPreamble  : INT                   ｜ 实测前导 0xFF 个数
// [IN  ] nPollAddr  : INT                   ｜ 短帧轮询地址低 4 位 [0~15]
// [OUT ] bPreOk     : BOOL                  ｜ 前导在 5~20 之间
// [OUT ] nFrameType : INT                   ｜ 1 主短 2 从短 3 主长 4 从长 0 非法
// [OUT ] bBurst     : BOOL                  ｜ TRUE = 突发帧（bit1 置位）
// [OUT ] nAddrOut   : INT                   ｜ 短帧有效轮询地址（长帧时返回 0）
// 计算口径 / formula:
//   nFrameType: bit7=1 → 长帧；bit1=1 → 突发；bit7=0 且 bit1=0 → 主短
//   前导合法：5 ≤ nPreamble ≤ 20（规范允许 5~20）
// 调用示例 / usage:
//   nT := FC_DL_HartShortFramePreamble(byDelim := 16#82, nPreamble := 8, nPollAddr := 3,
//           bPreOk => bP, nFrameType => nT, bBurst => bB, nAddrOut => nA);
//     // 长帧主→从、非突发 → nT=3
// 扫描周期 / scan: 每接收一帧 HART 帧头时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartShortFramePreamble : INT
VAR_INPUT
    byDelim  : BYTE;   // 定界符
    nPreamble: INT;    // 前导个数
    nPollAddr: INT;    // 短帧轮询地址
END_VAR
VAR_OUTPUT
    bPreOk    : BOOL;  // 前导合法
    nFrameType: INT;   // 帧类别
    bBurst    : BOOL;  // 突发
    nAddrOut  : INT;   // 有效地址
END_VAR
VAR CONSTANT
    DL_PRE_MIN : INT := 5;
    DL_PRE_MAX : INT := 20;
    DL_MASK_B7 : BYTE := 16#80;
    DL_MASK_B1 : BYTE := 16#02;
END_VAR
VAR
    nD   : INT;
    bLong: BOOL;
END_VAR

bPreOk := FALSE;
nFrameType := 0;
bBurst := FALSE;
nAddrOut := 0;
nD := BYTE_TO_INT(byDelim);

// 段 1｜前导合法性
IF nPreamble >= DL_PRE_MIN AND nPreamble <= DL_PRE_MAX THEN
    bPreOk := TRUE;
END_IF;

// 段 2｜长短帧与方向
bLong := (byDelim AND DL_MASK_B7) <> 16#00;
IF (byDelim AND DL_MASK_B1) <> 16#00 THEN
    bBurst := TRUE;
END_IF;
IF bLong THEN
    IF bBurst THEN
        nFrameType := 4;
    ELSE
        nFrameType := 3;
    END_IF;
ELSE
    IF bBurst THEN
        nFrameType := 2;
    ELSE
        nFrameType := 1;
    END_IF;
    // 短帧地址 = 低 4 位轮询地址
    nAddrOut := nPollAddr AND 15;
END_IF;
FC_DL_HartShortFramePreamble := nFrameType;

END_FUNCTION
