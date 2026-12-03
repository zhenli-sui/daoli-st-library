(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenNmtFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   NMT 命令解析与目标状态映射。NMT 只有 5 个合法命令（1/2/0x80/0x81/0x82），
 *   对应 operational/stopped/pre-operational/boot-up，node id 0 为广播。
 *   常见错误是把 0x81（reset node）当 0x01（start）处理，结果节点复位而主站以为在运行。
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
//   cmd=1 → state 5 operational；cmd=2 → 4 stopped；cmd=0x80 → 127 pre-operational
//   cmd=0x81 → 0 boot-up（复位节点）；cmd=0x82 → 0 boot-up（复位通信）
//   node id 0 = 广播；1..127 单节点；>127 非法
// 调用示例 / usage:
//   nState := FC_DL_CanopenNmtFrameDecode(nCmd := 16#81, nNodeId := 5,
//             nNewState => nSt, bBroadcast => bBc, bReset => bRs, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenNmtFrameDecode : INT
VAR_INPUT
    nCmd    : INT;   // NMT 命令字 [0..255]
    nNodeId : INT;   // 目标节点号 [0..127]
END_VAR
VAR_OUTPUT
    nNewState   : INT;    // 目标状态（CiA 301 状态值）
    bBroadcast  : BOOL;   // 广播（node 0）
    bReset      : BOOL;   // 复位类命令
    bValid      : BOOL;   // 命令合法 / valid
END_VAR
VAR CONSTANT
    DL_OP   : INT := 5;     // operational
    DL_STOP : INT := 4;     // stopped
    DL_PRE  : INT := 127;   // pre-operational
    DL_BOOT : INT := 0;     // boot-up
END_VAR

// 段 1｜预置
nNewState := -1;
bBroadcast := FALSE;
bReset := FALSE;
bValid := FALSE;

// 段 2｜节点号闸
IF (nNodeId < 0) OR (nNodeId > 127) THEN
    RETURN;
END_IF;
IF nNodeId = 0 THEN
    bBroadcast := TRUE;
END_IF;

// 段 3｜命令分派（CASE + ELSE 兜底）
CASE nCmd OF
    1:
        nNewState := DL_OP;
    2:
        nNewState := DL_STOP;
    128:                      (* 16#80 进入预运行 *)
        nNewState := DL_PRE;
    129:                      (* 16#81 复位节点 *)
        nNewState := DL_BOOT;
        bReset := TRUE;
    130:                      (* 16#82 复位通信 *)
        nNewState := DL_BOOT;
        bReset := TRUE;
ELSE
    nNewState := -1;          // 非法命令，不外发
END_CASE;

IF nNewState >= 0 THEN
    bValid := TRUE;
END_IF;
FC_DL_CanopenNmtFrameDecode := nNewState;
END_FUNCTION
