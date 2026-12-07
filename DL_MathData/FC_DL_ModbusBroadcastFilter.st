(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusBroadcastFilter
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·Modbus 报文层
 * 功能 (Function)       :
 *                         广播地址过滤与应答抑制。地址 0 是广播：所有从站都执行写操作，但一律不得应答，否则总线
 *                         上多个从站同时开口，波形叠成垃圾。这条规则在调试时最容易被绕开——单机联调时从站回了
 *                         一帧「正确」应答，工程师以为是好事，接到多机总线上就崩。另外 248~255 为保留地址，
 *                         既不是从站也不能当广播用，收到即判非法。本件把「要不要执行」与「要不要应答」拆成两个
 *                         输出，因为广播的语义正是「执行但不答」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据
 *                         Modbus over Serial Line V1.02 第 2.2 节地址域（0 广播、1~247 从站、248~255 保留）与
 *                         广播不应答规定；执行/应答双输出为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与四则运算，
 *                         零厂商私有库；不做物理层收发，只做报文语义与长度/时序计算
 * 接口约定 (Contract)   : 地址为 0~255 的整数，另给功能码用于判定广播是否允许该操作。
 * 轮次 (Round)          : AUTHOR-R136 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nSlaveAddr : INT  ｜ 报文中的地址字节
// [IN   ] nFuncCode  : INT  ｜ 功能码（用于判断读操作能否广播）
// [OUT  ] bBroadcast : BOOL ｜ 是否广播地址 0
// [OUT  ] bExecute   : BOOL ｜ 本从站是否应执行该报文
// [OUT  ] bRespond   : BOOL ｜ 本从站是否应回应答
// [OUT  ] bReadOp    : BOOL ｜ 是否为读类功能码（广播读无意义）
// [OUT  ] nLevel     : INT  ｜ 0 合法 1 广播读（无意义）2 保留地址/非法地址
// [OUT  ] bBad       : BOOL ｜ 入参非法
// 计算口径 / formula:
//   地址 0 → 广播：执行 TRUE、应答 FALSE
//   地址 1~247 → 单播：执行与应答均 TRUE（本件不做本站地址比对）
//   地址 248~255 → 保留：执行与应答均 FALSE，判 2 级
//   读类功能码（01/02/03/04/07/11/0x14/0x18）参与广播无意义，判 1 级
// 调用示例 / usage:
//   bAns := FC_DL_ModbusBroadcastFilter(nSlaveAddr := 0, nFuncCode := 6,
//           bBroadcast => bBc, bExecute => bEx, bRespond => bRs,
//           bReadOp => bRd, nLevel => nLv, bBad => bBd);
// 扫描周期 / 事件触发（每收到一帧时判定）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 字节一律按 0~255 的 INT/DINT 传递，不引入 STRING，避免编码差异
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusBroadcastFilter : BOOL
VAR_INPUT
    nSlaveAddr : INT;   // 地址字节 [-] / Address byte
    nFuncCode  : INT;   // 功能码 [-] / Function code
END_VAR
VAR_OUTPUT
    bBroadcast : BOOL;  // 广播 [-] / Broadcast
    bExecute   : BOOL;  // 执行 [-] / Execute
    bRespond   : BOOL;  // 应答 [-] / Respond
    bReadOp    : BOOL;  // 读操作 [-] / Read operation
    nLevel     : INT;   // 等级 / Level
    bBad       : BOOL;  // 非法 / Bad
END_VAR

// 段 1｜预置
FC_DL_ModbusBroadcastFilter := FALSE;
bBroadcast := FALSE;
bExecute := FALSE;
bRespond := FALSE;
bReadOp := FALSE;
nLevel := 0;
bBad := FALSE;

// 段 2｜域闸
IF (nSlaveAddr < 0) OR (nSlaveAddr > 255) OR (nFuncCode < 0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜读类功能码识别（广播读无意义：没人有资格回答）
IF (nFuncCode = 1) OR (nFuncCode = 2) OR (nFuncCode = 3) OR (nFuncCode = 4)
   OR (nFuncCode = 7) OR (nFuncCode = 11) OR (nFuncCode = 20) OR (nFuncCode = 24) THEN
    bReadOp := TRUE;
END_IF;

// 段 4｜地址分类
IF nSlaveAddr = 0 THEN
    bBroadcast := TRUE;
    bExecute := TRUE;     // 广播：执行
    bRespond := FALSE;    // 广播：绝不应答
    IF bReadOp THEN
        nLevel := 1;      // 广播读没有任何意义（无应答可收）
    END_IF;
ELSIF nSlaveAddr <= 247 THEN
    bExecute := TRUE;     // 单播：本站地址比对由调用方完成
    bRespond := TRUE;
ELSE
    bExecute := FALSE;    // 248~255 保留：既不执行也不应答
    bRespond := FALSE;
    nLevel := 2;
END_IF;

FC_DL_ModbusBroadcastFilter := bRespond;
END_FUNCTION
