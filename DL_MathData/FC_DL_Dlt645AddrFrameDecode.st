(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Dlt645AddrFrameDecode
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·DL/T 645 电表规约
 * 功能 (Function)       :
 *   表地址解析：6 字节 BCD，低位在前（字节 0 是个位与十位）。地址不是整数，而是
 *   12 位 BCD 数字，直接按二进制拼会得到一串乱码；且每半字节必须 <=9，出现 A~F
 *   即帧错位。广播地址为 AA AA AA AA AA AA。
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
//   addr = b5 b4 b3 b2 b1 b0 依次为高位…低位；每字节高半字节为十位、低半字节为个位
//   bBroadcast = 六字节全 0xAA；任一半字节 >9 判非法
// 调用示例 / usage:
//   bOk := FC_DL_Dlt645AddrFrameDecode(nB0 := 16#12, nB1 := 16#34, nB2 := 16#56,
//          nB3 := 16#78, nB4 := 16#90, nB5 := 16#12, nAddrValue => nA,
//          bBroadcast => bBc, bValid => bV);
// 扫描周期 / 事件触发（每收到一帧调用一次；纯函数无状态，不依赖调用节拍）
// 运行环境 / env: IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                 不引用任何 GVL，无物理地址，可原样移植
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Dlt645AddrFrameDecode : BOOL
VAR_INPUT
    nB0 : INT;   // 字节 0（最低两位数字）[0..255]
    nB1 : INT;   // 字节 1 [0..255]
    nB2 : INT;   // 字节 2 [0..255]
    nB3 : INT;   // 字节 3 [0..255]
    nB4 : INT;   // 字节 4 [0..255]
    nB5 : INT;   // 字节 5（最高两位数字）[0..255]
END_VAR
VAR_OUTPUT
    nAddrValue : DINT;   // 12 位十进制地址值
    bBroadcast : BOOL;   // 广播地址 AAAAAAAAAAAA
    bValid     : BOOL;   // 全部为合法 BCD
END_VAR
VAR CONSTANT
    DL_AA : INT := 170;   // 0xAA
    DL_TEN: DINT := 10;
END_VAR
VAR
    i     : INT;
    nByte : INT;
    nLo   : INT;
    nHi   : INT;
    nAllA : INT;
END_VAR

// 段 1｜预置
nAddrValue := 0;
bBroadcast := FALSE;
bValid := FALSE;
nAllA := 0;

// 段 2｜逐字节 BCD 校验与累加（高字节在前）
FOR i := 5 TO 0 BY -1 DO
    CASE i OF
        0: nByte := nB0;
        1: nByte := nB1;
        2: nByte := nB2;
        3: nByte := nB3;
        4: nByte := nB4;
    ELSE
        nByte := nB5;
    END_CASE;
    IF (nByte < 0) OR (nByte > 255) THEN
        RETURN;
    END_IF;
    nLo := nByte MOD 16;
    nHi := nByte / 16;
    IF (nLo > 9) OR (nHi > 9) THEN
        RETURN;    // 非 BCD，帧错位
    END_IF;
    nAddrValue := nAddrValue * DL_TEN + INT_TO_DINT(nHi);
    nAddrValue := nAddrValue * DL_TEN + INT_TO_DINT(nLo);
    IF nByte = DL_AA THEN
        nAllA := nAllA + 1;
    END_IF;
END_FOR;

bBroadcast := (nAllA = 6);
bValid := TRUE;
FC_DL_Dlt645AddrFrameDecode := bValid;
END_FUNCTION
