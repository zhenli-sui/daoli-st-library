(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusTcpGatewayUnitRoute
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式·Modbus-TCP
 * 功能 (Function)       :
 *   Modbus-TCP 网关下的单元标识路由与超时预算：判定广播/保留地址，给出是否需过网关、
 *   每跳附加延迟与建议超时。
 *   ① 单元标识 0 是广播：TCP 上「广播」语义不被规范支持（无应答、多从站同时执行），
 *      只允许在串口段使用；网关会把 0 转成串口广播并立即回一个空响应，
 *      上层若等响应会一直等到超时——本件必须返回 bExpectResp=FALSE；
 *   ② 248..255 是保留地址（部分厂商把 255 当"本网关"），不得当普通从站；
 *   ③ 超时不能全网点统一：每过一跳网关增加一次串口事务时间（典型 8~30 ms），
 *      统一 300 ms 在三级网关下会让正常响应被判超时，进而触发无谓重试放大总线负载。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 2.2 节（寻址与广播）与第 4.2 节
 *                         （TCP 上的单元标识用途）；Modbus over Serial Line V1.02
 *                         第 2.2 节（广播地址）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nGatewayHops 为请求路径上的网关跳数 0..4
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nUnitId      : INT ｜ 单元标识 0..255
// [IN ] nGatewayHops : INT ｜ 网关跳数 0..4（0=直连从站）
// [IN ] nBaseTimeoutMs : DINT ｜ 直连时的基础超时（建议 200）
// [OUT] bBroadcast   : BOOL ｜ 单元标识 0
// [OUT] bReserved    : BOOL ｜ 248..255 保留
// [OUT] bDirect      : BOOL ｜ 1..247 且 0 跳
// [OUT] bExpectResp  : BOOL ｜ 是否需要等待响应（广播为 FALSE）
// [OUT] nExtraMs     : DINT ｜ 网关附加延迟（每跳 30 ms）
// [OUT] nTimeoutMs   : DINT ｜ 建议超时 = 基础 + 附加 + 串口事务余量 50 ms/跳
// [OUT] bBad         : BOOL ｜ 入参越界
// [RET] 可用         : BOOL（非 bBad）
// 计算口径 / formula: extra = hops*30；timeout = base + hops*(30+50)
// 调用示例 / usage:
//   bOk := FC_DL_ModbusTcpGatewayUnitRoute(nUnitId := 17, nGatewayHops := 2,
//            nBaseTimeoutMs := 200, bBroadcast => bBc, bReserved => bRs,
//            bDirect => bD, bExpectResp => bEr, nExtraMs => nEx,
//            nTimeoutMs => nTo, bBad => bB);
// 扫描周期 / scan:  建立轮询表时算一次；网关增删时重算
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusTcpGatewayUnitRoute : BOOL
VAR_INPUT
    nUnitId        : INT;    // 单元标识 / Unit id
    nGatewayHops   : INT;    // 网关跳数 / Gateway hops
    nBaseTimeoutMs : DINT;   // 基础超时 / Base timeout
END_VAR
VAR_OUTPUT
    bBroadcast  : BOOL;   // 广播 / Broadcast
    bReserved   : BOOL;   // 保留地址 / Reserved
    bDirect     : BOOL;   // 直连 / Direct
    bExpectResp : BOOL;   // 需等响应 / Expect response
    nExtraMs    : DINT;   // 附加延迟 / Extra latency
    nTimeoutMs  : DINT;   // 建议超时 / Suggested timeout
    bBad        : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_HOP_MS     : DINT := 30;    // 每跳串口事务延迟
    DL_HOP_MARGIN : DINT := 50;    // 每跳排队余量
END_VAR

FC_DL_ModbusTcpGatewayUnitRoute := FALSE;
bBroadcast := FALSE; bReserved := FALSE; bDirect := FALSE; bExpectResp := FALSE;
nExtraMs := 0; nTimeoutMs := 0; bBad := FALSE;

// 段 1｜入参校验
IF (nUnitId < 0) OR (nUnitId > 255) OR (nGatewayHops < 0) OR (nGatewayHops > 4) OR
   (nBaseTimeoutMs <= 0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜地址分类
bBroadcast := (nUnitId = 0);
bReserved := (nUnitId >= 248);
bDirect := (nUnitId >= 1) AND (nUnitId <= 247) AND (nGatewayHops = 0);

// 段 3｜广播在 TCP 上不产生响应，必须告知上层不要等
bExpectResp := NOT bBroadcast;

// 段 4｜超时预算
nExtraMs := INT_TO_DINT(nGatewayHops) * DL_HOP_MS;
nTimeoutMs := nBaseTimeoutMs + INT_TO_DINT(nGatewayHops) * (DL_HOP_MS + DL_HOP_MARGIN);

FC_DL_ModbusTcpGatewayUnitRoute := TRUE;
END_FUNCTION
