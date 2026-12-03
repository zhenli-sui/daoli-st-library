(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenLssFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   LSS（层设置服务）帧解析：切状态（0x04）、设节点号（0x11）、存储（0x17），
 *   错误码 0 成功 / 1 节点号越界 / 2 非法命令。LSS 是产线换型改站号的唯一免拨码通道，
 *   节点号 1~127 是硬约束——填 0 会把从站变广播地址，整条总线跟着乱。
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
//   cmd 0x04 → 目标状态 nArg（0 运行/1 配置）；cmd 0x11 → 节点号 nArg（1..127）
//   cmd 0x17 → 存储（无参数）；其余为非法命令，回错误码 2
// 调用示例 / usage:
//   nErr := FC_DL_CanopenLssFrameDecode(nCmd := 16#11, nArg := 12,
//           nNewNodeId => nNode, nTargetState => nSt, nErrorCode => nEc,
//           bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenLssFrameDecode : INT
VAR_INPUT
    nCmd : INT;   // LSS 命令字 [0..255]
    nArg : INT;   // 命令参数 [0..255]
END_VAR
VAR_OUTPUT
    nNewNodeId    : INT;    // 新节点号 [0..127]，-1 表示未改
    nTargetState  : INT;    // 目标状态 [0..1]，-1 表示未改
    nErrorCode    : INT;    // 0 成功 1 节点号越界 2 非法命令
    bValid        : BOOL;   // 成功 / valid
END_VAR

// 段 1｜预置
nNewNodeId := -1;
nTargetState := -1;
nErrorCode := 2;
bValid := FALSE;

// 段 2｜命令分派
CASE nCmd OF
    4:                        (* switch state global *)
        IF (nArg = 0) OR (nArg = 1) THEN
            nTargetState := nArg;
            nErrorCode := 0;
            bValid := TRUE;
        ELSE
            nErrorCode := 2;
        END_IF;
    17:                       (* configure node id *)
        IF (nArg >= 1) AND (nArg <= 127) THEN
            nNewNodeId := nArg;
            nErrorCode := 0;
            bValid := TRUE;
        ELSE
            nErrorCode := 1;    // 节点号越界（0 与 >127 都不许）
        END_IF;
    23:                       (* store configuration *)
        nErrorCode := 0;
        bValid := TRUE;
ELSE
    nErrorCode := 2;
END_CASE;

FC_DL_CanopenLssFrameDecode := nErrorCode;
END_FUNCTION
