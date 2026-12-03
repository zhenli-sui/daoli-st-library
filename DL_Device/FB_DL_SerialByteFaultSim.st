(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SerialByteFaultSim
 * 类型 (Type)           : FB（仿真：串行字节流故障注入——丢弃/重复/位翻转）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 仿真·通信对端
 * 功能 (Function)       : 插在"发出字节"与"对端接收"之间，按确定性规律制造三类
 *                         真实串口故障：字节丢失、字节重复、单比特翻转。三者对
 *                         上层的影响完全不同——丢失会让定长帧错位（后续全部解析
 *                         失败），重复会让计数字段多发（业务层重复执行），位翻转
 *                         只会让校验失败（偶发单帧错误）。用确定性规律（第 N 个
 *                         字节）而不是随机数，是为了让回归可重复、失败可复现。
 *                         仅做字节级变换，不生成校验与成帧。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RS-485/RS-232 现场干扰
 *                         失效模式（丢字节、回波重复、单比特翻转）与串口联调
 *                         经验独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : byOut 仅在 bOutValid=TRUE 时有效；bDupOut 提示调用方
 *                         把同一字节再发一次（重复故障）。nFlipBit 超界钳位到 0..7。
 *                         丢弃与重复互斥，优先级：丢弃 > 位翻转 > 重复。
 * 轮次 (Round)          : AUTHOR-R129 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable     : BOOL ｜ 使能注入（FALSE 时原样透传）
// [IN   ] bInValid    : BOOL ｜ 输入字节有效（单周期）
// [IN   ] byIn        : BYTE ｜ 输入字节
// [IN   ] nDropEvery  : INT  ｜ 每第 N 个字节丢弃（0 不丢）
// [IN   ] nDupEvery   : INT  ｜ 每第 N 个字节重复（0 不重复）
// [IN   ] nFlipEvery  : INT  ｜ 每第 N 个字节翻转一位（0 不翻）
// [IN   ] nFlipBit    : INT  ｜ 翻转位号（0..7，超界钳位）
// [OUT  ] bOutValid   : BOOL ｜ 输出字节有效
// [OUT  ] byOut       : BYTE ｜ 输出字节
// [OUT  ] bDupOut     : BOOL ｜ 需再发一次（重复故障）
// [OUT  ] nCount      : DINT ｜ 已处理字节数
// [OUT  ] nDropped    : DINT ｜ 丢弃字节数
// [OUT  ] nDuplicated : DINT ｜ 重复字节数
// [OUT  ] nFlipped    : DINT ｜ 翻转字节数
// 调用示例 / usage:
//   fbFault(bEnable := bInject, bInValid := bTxValid, byIn := byTx,
//           nDropEvery := 37, nDupEvery := 53, nFlipEvery := 71, nFlipBit := 3);
//   IF fbFault.bOutValid THEN send(fbFault.byOut); END_IF
//   IF fbFault.bDupOut THEN send(fbFault.byOut); END_IF
// 扫描周期 / scan:   逐字节调用，与字节节拍同步；不做缓冲，无延时
// 运行环境 / env:   IEC 61131-3 标准 ST；BYTE 位运算，CODESYS / TwinCAT 3 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// -----------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SerialByteFaultSim
VAR_INPUT
    bEnable    : BOOL;
    bInValid   : BOOL;
    byIn       : BYTE;
    nDropEvery : INT := 0;
    nDupEvery  : INT := 0;
    nFlipEvery : INT := 0;
    nFlipBit   : INT := 0;
END_VAR
VAR_OUTPUT
    bOutValid   : BOOL;
    byOut       : BYTE;
    bDupOut     : BOOL;
    nCount      : DINT;
    nDropped    : DINT;
    nDuplicated : DINT;
    nFlipped    : DINT;
END_VAR
VAR
    nBit   : INT;
    byMask : BYTE;
    nMod   : DINT;
END_VAR

bOutValid := FALSE;
bDupOut := FALSE;
IF NOT bInValid THEN
    RETURN;
END_IF

nCount := nCount + 1;
nMod := nCount;

// 参数钳位：位号必须在 0..7，否则 SHL 结果不可预期
IF nFlipBit < 0 THEN
    nBit := 0;
ELSIF nFlipBit > 7 THEN
    nBit := 7;
ELSE
    nBit := nFlipBit;
END_IF

IF NOT bEnable THEN
    byOut := byIn;
    bOutValid := TRUE;
    RETURN;
END_IF

// 优先级 1：丢弃（整字节消失，帧从此错位）
IF (nDropEvery > 0) AND ((nMod MOD INT_TO_DINT(nDropEvery)) = 0) THEN
    bOutValid := FALSE;
    nDropped := nDropped + 1;
    RETURN;
END_IF

// 优先级 2：位翻转（校验必失败，长度不变）
IF (nFlipEvery > 0) AND ((nMod MOD INT_TO_DINT(nFlipEvery)) = 0) THEN
    byMask := SHL(BYTE#1, nBit);
    byOut := byIn XOR byMask;
    bOutValid := TRUE;
    nFlipped := nFlipped + 1;
    RETURN;
END_IF

// 优先级 3：重复（业务层会看到同一字节两次）
byOut := byIn;
bOutValid := TRUE;
IF (nDupEvery > 0) AND ((nMod MOD INT_TO_DINT(nDupEvery)) = 0) THEN
    bDupOut := TRUE;
    nDuplicated := nDuplicated + 1;
END_IF

END_FUNCTION_BLOCK
