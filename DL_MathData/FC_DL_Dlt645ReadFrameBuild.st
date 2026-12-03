(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645ReadFrameBuild
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   读数据命令帧构造：控制码 0x11、数据域为 4 字节 DI、长度 0x04，总长 16 字节。
 *   校验和从地址域第一字节累加到数据域最后一字节，取低 8 位。校验和漏掉地址域
 *   是最常见的自制主站错误——表会静默丢弃，表现为「一直不回应答」。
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
//   frame = 68 + addr6 + 68 + 11 + 04 + DI4 + CS + 16，总长 16
//   CS = (Σ addr6 + 0x11 + 0x04 + DI4) MOD 256
// 调用示例 / usage:
//   nCs := FC_DL_Dlt645ReadFrameBuild(nAddr0 := 16#12, nAddr1 := 16#34, nAddr2 := 16#56,
//          nAddr3 := 16#78, nAddr4 := 16#90, nAddr5 := 16#12,
//          nDi0 := 16#00, nDi1 := 16#00, nDi2 := 16#00, nDi3 := 16#00,
//          nChecksum => nCs, nTotalLen => nLen, bValid => bOk);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645ReadFrameBuild : INT
VAR_INPUT
    nAddr0 : INT;   // 地址字节 0 [0..255]
    nAddr1 : INT;   // 地址字节 1 [0..255]
    nAddr2 : INT;   // 地址字节 2 [0..255]
    nAddr3 : INT;   // 地址字节 3 [0..255]
    nAddr4 : INT;   // 地址字节 4 [0..255]
    nAddr5 : INT;   // 地址字节 5 [0..255]
    nDi0   : INT;   // 数据标识 DI0 [0..255]
    nDi1   : INT;   // 数据标识 DI1 [0..255]
    nDi2   : INT;   // 数据标识 DI2 [0..255]
    nDi3   : INT;   // 数据标识 DI3 [0..255]
END_VAR
VAR_OUTPUT
    nChecksum : INT;    // 校验和 [0..255]
    nTotalLen : INT;    // 帧总长 [16]
    nCtrlCode : INT;    // 控制码 [0x11]
    nDataLen  : INT;    // 数据长度 [4]
    bValid    : BOOL;   // 参数合法
END_VAR
VAR
    nSum : INT;
END_VAR

// 段 1｜预置
nChecksum := 0;
nTotalLen := 0;
nCtrlCode := 17;    (* 0x11 读数据 *)
nDataLen := 4;
bValid := FALSE;
nSum := 0;

// 段 2｜范围闸
IF (nAddr0 < 0) OR (nAddr1 < 0) OR (nAddr2 < 0) OR (nAddr3 < 0) OR (nAddr4 < 0) OR (nAddr5 < 0) THEN
    RETURN;
END_IF;
IF (nAddr0 > 255) OR (nAddr1 > 255) OR (nAddr2 > 255) OR (nAddr3 > 255) OR (nAddr4 > 255) OR (nAddr5 > 255) THEN
    RETURN;
END_IF;
IF (nDi0 < 0) OR (nDi1 < 0) OR (nDi2 < 0) OR (nDi3 < 0) THEN
    RETURN;
END_IF;
IF (nDi0 > 255) OR (nDi1 > 255) OR (nDi2 > 255) OR (nDi3 > 255) THEN
    RETURN;
END_IF;

// 段 3｜校验和：地址域 + 控制码 + 长度 + DI
nSum := nAddr0 + nAddr1 + nAddr2 + nAddr3 + nAddr4 + nAddr5;
nSum := nSum + nCtrlCode + nDataLen + nDi0 + nDi1 + nDi2 + nDi3;
nChecksum := nSum MOD 256;
nTotalLen := 12 + nDataLen;
bValid := TRUE;
FC_DL_Dlt645ReadFrameBuild := nChecksum;
END_FUNCTION
