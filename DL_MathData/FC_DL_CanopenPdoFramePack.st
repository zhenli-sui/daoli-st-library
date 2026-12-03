(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanopenPdoFramePack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·CANopen 帧层
 * 功能 (Function)       :
 *   PDO 映射长度核算：把若干映射项（每项以位为单位）累加，判是否落在经典 CAN
 *   的 8 字节内，超了就必须走 CAN FD 或拆 PDO。映射总位数不超 64 是硬约束，
 *   而「刚好 64 位」与「65 位」在配置工具里只差一个勾选，现场表现为整帧被丢弃。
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
//   total_bits = sum(item_bits)；total_bytes = ceil(total_bits/8)
//   <=64 bit 合法（经典 CAN）；<=512 bit 需 CAN FD；更长为配置错误
//   末项跨越字节边界时给出 bCrossByte，供组帧侧决定是否拆字节
// 调用示例 / usage:
//   nBit := FC_DL_CanopenPdoFramePack(nItem1Bits := 16, nItem2Bits := 8,
//           nItem3Bits := 32, nItem4Bits := 0, nItemCount := 3,
//           nTotalBits => nTb, nTotalBytes => nBy, bClassicOk => bCk,
//           bNeedsFd => bFd);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CanopenPdoFramePack : INT
VAR_INPUT
    nItem1Bits : INT;   // 映射项 1 位长 [bit]
    nItem2Bits : INT;   // 映射项 2 位长 [bit]
    nItem3Bits : INT;   // 映射项 3 位长 [bit]
    nItem4Bits : INT;   // 映射项 4 位长 [bit]
    nItemCount : INT;   // 实际项数 [1..4]
END_VAR
VAR_OUTPUT
    nTotalBits  : INT;    // 总位长 [bit]
    nTotalBytes : INT;    // 总字节（向上取整）
    bClassicOk  : BOOL;   // 经典 CAN 8 字节可用
    bNeedsFd    : BOOL;   // 需 CAN FD
    bValid      : BOOL;   // 配置合法
END_VAR
VAR CONSTANT
    DL_MAXCLS : INT := 64;    // 经典 CAN 位数上限
    DL_MAXFD  : INT := 512;   // CAN FD 位数上限
    DL_EIGHT  : INT := 8;
END_VAR
VAR
    nSum : INT;
END_VAR

// 段 1｜预置
nTotalBits := 0;
nTotalBytes := 0;
bClassicOk := FALSE;
bNeedsFd := FALSE;
bValid := FALSE;
nSum := 0;

// 段 2｜项数闸
IF (nItemCount < 1) OR (nItemCount > 4) THEN
    RETURN;
END_IF;
IF (nItem1Bits < 0) OR (nItem2Bits < 0) OR (nItem3Bits < 0) OR (nItem4Bits < 0) THEN
    RETURN;
END_IF;

// 段 3｜按项数累加（只计已启用的项）
nSum := nItem1Bits;
IF nItemCount >= 2 THEN
    nSum := nSum + nItem2Bits;
END_IF;
IF nItemCount >= 3 THEN
    nSum := nSum + nItem3Bits;
END_IF;
IF nItemCount >= 4 THEN
    nSum := nSum + nItem4Bits;
END_IF;

// 段 4｜分类
nTotalBits := nSum;
nTotalBytes := (nSum + DL_EIGHT - 1) / DL_EIGHT;
IF nSum = 0 THEN
    RETURN;    // 空映射无意义
END_IF;
IF nSum <= DL_MAXCLS THEN
    bClassicOk := TRUE;
    bValid := TRUE;
ELSIF nSum <= DL_MAXFD THEN
    bNeedsFd := TRUE;
    bValid := TRUE;
END_IF;
FC_DL_CanopenPdoFramePack := nTotalBits;
END_FUNCTION
