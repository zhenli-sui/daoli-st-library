(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenCobIdFrameSplit
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   COB-ID 拆分：11 位标识符 = 功能码（bit10..7）+ 节点号（bit6..0）。预定义连接集
 *   的功能码固定（0x0 NMT、0x1 SYNC/EMCY 区、0x3/0x4 PDO1、0x5/0x6 PDO2…），
 *   拆错一位就会把 PDO 当 SDO 处理。本件同时给出是否落在预定义连接集内。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CiA 301 V4.2.0 CANopen Application Layer and Communication Profile（SDO 分段传输第 7.2.4 节、PDO 映射第 7.2.2 节、EMCY 第 7.2.7 节、NMT 第 7.2.8 节、SYNC 第 7.2.5 节、LSS 第 7.2.10 节、预定义连接集 COB-ID 分配第 7.1.2 节）；CiA 302 附加协议；ISO 11898-1 数据链路层
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   func = COB-ID / 128（即 bit10..7）；node = COB-ID MOD 128（bit6..0）
//   
// 调用示例 / usage:
//   nNode := FC_DL_CanopenCobIdFrameSplit(nCobId := 16#181, nFuncCode => nF,
//            bPredefined => bPd, bIsNmt => bNmt, bIsSync => bSyn, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenCobIdFrameSplit : INT
VAR_INPUT
    nCobId : INT;   // 11 位 COB-ID [0..2047]
END_VAR
VAR_OUTPUT
    nFuncCode   : INT;    // 功能码 [0..15]
    nNodeId     : INT;    // 节点号 [0..127]
    bPredefined : BOOL;   // 落在预定义连接集（1..14）
    bIsNmt      : BOOL;   // NMT（func 0 且 node 0）
    bIsSync     : BOOL;   // SYNC（0x080）
    bValid      : BOOL;   // 标识符合法
END_VAR

// 段 1｜预置
nFuncCode := -1;
nNodeId := -1;
bPredefined := FALSE;
bIsNmt := FALSE;
bIsSync := FALSE;
bValid := FALSE;

// 段 2｜范围闸（11 位）
IF (nCobId < 0) OR (nCobId > 2047) THEN
    RETURN;
END_IF;

// 段 3｜拆分
nFuncCode := nCobId / 128;
nNodeId := nCobId MOD 128;
bIsNmt := (nCobId = 0);
bIsSync := (nCobId = 128);
IF (nFuncCode >= 1) AND (nFuncCode <= 14) THEN
    bPredefined := TRUE;
END_IF;
bValid := TRUE;
FC_DL_CanopenCobIdFrameSplit := nNodeId;
END_FUNCTION
