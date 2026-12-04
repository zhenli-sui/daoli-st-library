(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpTransactionMatch
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   判定收到的响应帧是否属于当前在途事务，并把"迟到响应"与"陌生事务号"分开。
 *   ① 事务标识 16 位，0→65535 回绕，直接比较两个无符号数会把 0 与 65535 判成相隔 65535；
 *      必须按模 65536 求环差（delta = (pending - resp) MOD 65536）；
 *   ② delta=0 才是本次的响应；delta=1..2 是刚才超时那笔的迟到响应，必须丢弃——
 *      若把它当成本笔响应，数据会整体错位一拍（现场表现为"读数跳变后自恢复"）；
 *   ③ delta 很大说明对端混入了别的客户端的数据，属连接被串用，应断链而不是重试。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Messaging on TCP/IP
 *                         Implementation Guide V1.0b 第 4.2 节（事务标识与响应对应）；
 *                         模运算口径依 IEC 61131-3 整数语义自行实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 DINT 运算
 * 接口约定 (Contract)   : 事务号入参范围 0..65535；超时判定只用调用方给的已耗时
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nPendingTid : DINT ｜ 在途事务号 0..65535
// [IN ] nRespTid    : DINT ｜ 收到帧的事务号 0..65535
// [IN ] nElapsedMs  : DINT ｜ 本笔已等待毫秒
// [IN ] nTimeoutMs  : DINT ｜ 本笔超时门限毫秒（建议 >= 300，含网关排队）
// [OUT] nTidDelta   : DINT ｜ 环差 (pending - resp) MOD 65536
// [OUT] bMatch      : BOOL ｜ delta = 0，属本次事务
// [OUT] bLate       : BOOL ｜ delta = 1..2，属已超时事务的迟到响应
// [OUT] bAlien      : BOOL ｜ delta >= 3，陌生事务号（疑似连接被串用）
// [OUT] bTimeout    : BOOL ｜ 已耗时 >= 门限
// [OUT] bBad        : BOOL ｜ 入参越界
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: delta = (pending - resp + 65536) MOD 65536
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpTransactionMatch(nPendingTid := 1200, nRespTid := 1200,
//            nElapsedMs := 85, nTimeoutMs := 500, nTidDelta => nD,
//            bMatch => bM, bLate => bL, bAlien => bA, bTimeout => bT, bBad => bB);
// 扫描周期 / scan:  每收到一帧响应调用一次
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpTransactionMatch : BOOL
VAR_INPUT
    nPendingTid : DINT;   // 在途事务号 / Pending TID
    nRespTid    : DINT;   // 响应事务号 / Response TID
    nElapsedMs  : DINT;   // 已等待 / Elapsed ms
    nTimeoutMs  : DINT;   // 超时门限 / Timeout ms
END_VAR
VAR_OUTPUT
    nTidDelta : DINT;     // 环差 / Ring delta
    bMatch    : BOOL;     // 本次事务 / Current
    bLate     : BOOL;     // 迟到 / Late
    bAlien    : BOOL;     // 陌生 / Alien
    bTimeout  : BOOL;     // 超时 / Timed out
    bBad      : BOOL;     // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_TID_SPAN : DINT := 65536;   // 事务号模 / TID modulus
    DL_LATE_MAX : DINT := 2;       // 允许的迟到深度 / Late depth
END_VAR

FC_DL_ModbusTcpTransactionMatch := FALSE;
nTidDelta := 0;
bMatch := FALSE; bLate := FALSE; bAlien := FALSE; bTimeout := FALSE; bBad := FALSE;

// 段 1｜入参校验
IF (nPendingTid < 0) OR (nPendingTid >= DL_TID_SPAN) OR
   (nRespTid < 0) OR (nRespTid >= DL_TID_SPAN) OR (nElapsedMs < 0) OR (nTimeoutMs <= 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜环差：先加一个模再取余，负数不会出现
nTidDelta := (nPendingTid - nRespTid + DL_TID_SPAN) MOD DL_TID_SPAN;

// 段 3｜三分类，互斥
bMatch := (nTidDelta = 0);
bLate := (nTidDelta >= 1) AND (nTidDelta <= DL_LATE_MAX);
bAlien := (nTidDelta > DL_LATE_MAX);

// 段 4｜超时与匹配分开报告：迟到帧既可能 bTimeout 也可能不超时
bTimeout := (nElapsedMs >= nTimeoutMs);

FC_DL_ModbusTcpTransactionMatch := TRUE;
END_FUNCTION
