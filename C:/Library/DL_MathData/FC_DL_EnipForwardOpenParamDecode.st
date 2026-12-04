(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EnipForwardOpenParamDecode
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·EtherNet/IP
 * 功能 (Function)       :
 *   Forward Open（服务 0x54）里 16 字节连接参数区解析：优先级、时基位数、RPI 周期、
 *   连接超时、双向连接号、连接序列号、双向数据尺寸。
 *   ① RPI 不是直读值，而是「基准 × 2^时基位数」：低 4 位 0..15 只表示指数，
 *      按直读处理会把 20 ms 的周期读成 5；
 *   ② 字节 0 高 4 位是优先级（0 低 / 1 高 / 2 紧急），与时基挤在同一字节，
 *      掩码写错会得负周期；
 *   ③ 超时 = 超时计数 × RPI，且规范要求超时 ∈ [4×RPI, 512×RPI]（计数 4..511），
 *      本件不夹取，只把越界以 bTimeoutOutOfRange 报出，避免静默改成"看似合法"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ODVA《EtherNet/IP Adaptation
 *                         of CIP》Vol 1 第 3-5.5.2 节（Forward Open 连接参数：
 *                         Priority/Time_tick、Timeout_ticks、Connection ID、
 *                         Connection Serial、O→T/T→O Connection Size）；超时约束见
 *                         同节 Timeout Multiplier 说明
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/DWORD
 * 接口约定 (Contract)   : abyBuf 恰为 16 字节连接参数区（不含服务码与路径）
 * 轮次 (Round)          : AUTHOR-R141 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN_OUT] abyBuf   : ARRAY[0..15] OF BYTE ｜ 连接参数区
// [IN ] nBaseUs     : DINT ｜ RPI 时基（µs），常规实现取 1（即 2^n 微秒）
// [OUT] nPriority   : INT  ｜ 优先级 0..3
// [OUT] nTickBits   : INT  ｜ 时基指数 0..15
// [OUT] diRpiUs     : DINT ｜ 请求包间隔（µs）= nBaseUs × 2^nTickBits
// [OUT] nTimeoutMul : INT  ｜ 超时倍数 0..255
// [OUT] diTimeoutUs : DINT ｜ 连接超时（µs）= nTimeoutMul × diRpiUs
// [OUT] diOTConnId  : DINT ｜ O→T 连接号
// [OUT] diTOConnId  : DINT ｜ T→O 连接号
// [OUT] nSerial     : INT  ｜ 连接序列号（同序列号视为同一次连接请求，可幂等重发）
// [OUT] nOTSize     : INT  ｜ O→T 数据尺寸（字节）
// [OUT] nTOSize     : INT  ｜ T→O 数据尺寸（字节）
// [OUT] bTimeoutOutOfRange : BOOL ｜ 超时倍数 <4 或 >511
// [OUT] bBad        : BOOL ｜ 尺寸为 0 或时基异常
// [RET] 成功        : BOOL
// 计算口径 / formula: RPI = BASE × 2^TICK；TIMEOUT = MUL × RPI
// 调用示例 / usage:
//   bOk := FC_DL_EnipForwardOpenParamDecode(abyBuf := aParam, nBaseUs := 1,
//            nPriority => nPri, nTickBits => nTb, diRpiUs => diRpi,
//            nTimeoutMul => nMul, diTimeoutUs => diTmo, diOTConnId => diOT,
//            diTOConnId => diTo, nSerial => nSr, nOTSize => nOs, nTOSize => nTs,
//            bTimeoutOutOfRange => bOr, bBad => bB);
// 扫描周期 / scan:  每次收到 Forward Open 响应调用一次；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；无 2 的幂运算依赖
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_EnipForwardOpenParamDecode : BOOL
VAR_IN_OUT
    abyBuf   : ARRAY[0..15] OF BYTE;   // 参数区 / Parameter block
END_VAR
VAR_INPUT
    nBaseUs  : DINT;      // RPI 时基 / RPI base in us
END_VAR
VAR_OUTPUT
    nPriority   : INT;    // 优先级 / Priority
    nTickBits   : INT;    // 时基指数 / Tick bits
    diRpiUs     : DINT;   // 周期 / RPI us
    nTimeoutMul : INT;    // 超时倍数 / Timeout multiplier
    diTimeoutUs : DINT;   // 超时 / Timeout us
    diOTConnId  : DINT;   // O→T 连接号 / O to T connection id
    diTOConnId  : DINT;   // T→O 连接号 / T to O connection id
    nSerial     : INT;    // 连接序列号 / Connection serial
    nOTSize     : INT;    // O→T 尺寸 / O to T size
    nTOSize     : INT;    // T→O 尺寸 / T to O size
    bTimeoutOutOfRange : BOOL;  // 超时越界 / Timeout out of range
    bBad        : BOOL;   // 参数非法 / Bad parameter
END_VAR
VAR
    i        : INT;       // 循环量 / Loop index
    diPow    : DINT;      // 2^n / Power of two
END_VAR
VAR CONSTANT
    DL_TICK_MAX : INT  := 15;    // 时基上限 / Max tick bits
    DL_MUL_MIN  : INT  := 4;     // 超时下限 / Min multiplier
    DL_MUL_MAX  : INT  := 511;   // 超时上限 / Max multiplier
END_VAR

FC_DL_EnipForwardOpenParamDecode := FALSE;
nPriority := 0; nTickBits := 0; diRpiUs := 0; nTimeoutMul := 0; diTimeoutUs := 0;
diOTConnId := 0; diTOConnId := 0; nSerial := 0; nOTSize := 0; nTOSize := 0;
bTimeoutOutOfRange := FALSE; bBad := FALSE;

// 段 1｜时基校验：高 4 位优先级，低 4 位指数
IF nBaseUs < 1 THEN
    bBad := TRUE;
    RETURN;
END_IF;
nPriority := BYTE_TO_INT(SHR(abyBuf[0], 4));
nTickBits := BYTE_TO_INT(abyBuf[0] AND 16#0F);
IF (nTickBits < 0) OR (nTickBits > DL_TICK_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜RPI = 基准 × 2^n（累乘，不依赖幂函数）
diPow := 1;
FOR i := 1 TO nTickBits DO
    diPow := diPow * 2;
END_FOR;
diRpiUs := nBaseUs * diPow;

// 段 3｜超时 = 倍数 × RPI；倍数越界只报不改
nTimeoutMul := BYTE_TO_INT(abyBuf[1]);
diTimeoutUs := INT_TO_DINT(nTimeoutMul) * diRpiUs;
IF (nTimeoutMul < DL_MUL_MIN) OR (nTimeoutMul > DL_MUL_MAX) THEN
    bTimeoutOutOfRange := TRUE;
END_IF;

// 段 4｜双向连接号（小端 4 字节）
diOTConnId := DWORD_TO_DINT(BYTE_TO_DWORD(abyBuf[2]) OR SHL(BYTE_TO_DWORD(abyBuf[3]), 8)
             OR SHL(BYTE_TO_DWORD(abyBuf[4]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[5]), 24));
diTOConnId := DWORD_TO_DINT(BYTE_TO_DWORD(abyBuf[6]) OR SHL(BYTE_TO_DWORD(abyBuf[7]), 8)
             OR SHL(BYTE_TO_DWORD(abyBuf[8]), 16) OR SHL(BYTE_TO_DWORD(abyBuf[9]), 24));

// 段 5｜连接序列号与双向尺寸
nSerial := BYTE_TO_INT(abyBuf[10]) + BYTE_TO_INT(abyBuf[11]) * 256;
nOTSize := BYTE_TO_INT(abyBuf[12]) + BYTE_TO_INT(abyBuf[13]) * 256;
nTOSize := BYTE_TO_INT(abyBuf[14]) + BYTE_TO_INT(abyBuf[15]) * 256;
IF (nOTSize < 1) OR (nTOSize < 1) THEN
    bBad := TRUE;
    RETURN;
END_IF;

FC_DL_EnipForwardOpenParamDecode := TRUE;
END_FUNCTION
