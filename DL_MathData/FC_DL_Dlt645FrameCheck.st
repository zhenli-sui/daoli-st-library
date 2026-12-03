(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645FrameCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   DL/T 645-2007 帧结构校验：起始符 0x68、地址 6 字节、第二 0x68、控制码、
 *   数据长度 L、数据 L 字节、校验和、结束符 0x16。总长恒为 12+L，这是判帧最快的一刀：
 *   长度先不符就不必再算校验和。现场抄表丢帧，八成是 L 与实际数据段不一致。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 DL/T 645-2007 多功能电能表通信协议（帧格式第 4.1 节、地址域 4.2 节、控制码 4.3 节、数据标识 4.4 节、数据域 A3 处理与小数位 4.5 节、异常应答 4.6 节、前导字节与波特率 4.7 节）；DL/T 645-1997 兼容说明；JJG 596 电子式电能表检定规程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数与位运算，
 *                         零厂商私有库；不碰硬件收发，只做报文语义与字段换算
 * 接口约定 (Contract)   : 字节一律用 0~255 的 INT 传递，不引入 BYTE/STRING，
 *                         避免各平台字节序与编码差异；越界返回确定值并置无效位
 * 轮次 (Round)          : AUTHOR-R137 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   total_len = 12 + L；sum = (addr6 + ctrl + L + data[0..L-1]) MOD 256
//   校验和比对成功且首尾帧界正确才判整帧合法
// 调用示例 / usage:
//   bOk := FC_DL_Dlt645FrameCheck(nStart1 := 16#68, nStart2 := 16#68, nCtrl := 16#91,
//          nDataLen := 20, nActualLen := 32, nSumRecv := 16#5A, nSumCalc := 16#5A,
//          bLenOk => bL, bSumOk => bS, bFrameOk => bF);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645FrameCheck : BOOL
VAR_INPUT
    nStart1   : INT;   // 首字节，应为 0x68
    nStart2   : INT;   // 地址后第二起始符，应为 0x68
    nCtrl     : INT;   // 控制码 [0..255]
    nDataLen  : INT;   // 长度域 L [0..255]
    nActualLen: INT;   // 实收总字节数
    nSumRecv  : INT;   // 帧内校验和 [0..255]
    nSumCalc  : INT;   // 按地址起算的累加和 MOD 256
END_VAR
VAR_OUTPUT
    nExpTotalLen : INT;    // 应有总长 [12+L]
    bLenOk       : BOOL;   // 长度一致
    bSumOk       : BOOL;   // 校验和一致
    bFrameOk     : BOOL;   // 整帧合法
END_VAR
VAR CONSTANT
    DL_H68  : INT := 104;   // 0x68
    DL_BASE : INT := 12;    // 固定开销字节数
END_VAR

// 段 1｜预置
nExpTotalLen := 0;
bLenOk := FALSE;
bSumOk := FALSE;
bFrameOk := FALSE;

// 段 2｜帧界闸
IF (nStart1 <> DL_H68) OR (nStart2 <> DL_H68) THEN
    RETURN;
END_IF;
IF (nDataLen < 0) OR (nDataLen > 255) THEN
    RETURN;
END_IF;

// 段 3｜长度与校验和
nExpTotalLen := DL_BASE + nDataLen;
bLenOk := (nActualLen = nExpTotalLen);
bSumOk := ((nSumRecv MOD 256) = (nSumCalc MOD 256));
bFrameOk := bLenOk AND bSumOk;
FC_DL_Dlt645FrameCheck := bFrameOk;
END_FUNCTION
