(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusWordOrderPack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 两个相邻 16 位寄存器 → 一个 32 位量的字序/字节序组合。现场
 *                         对 32 位整型、累计量、双字状态字存在 ABCD / CDAB / BADC /
 *                         DCBA 四种通行排列，本函数按序参数一次成型，避免每台设备各写
 *                         一套移位代码。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 4.3 节「寄存器与多寄存器量的字节序
 *                         由设备厂商定义」，及现场四类字序命名的通行表述；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         全程 DWORD 位运算，不依赖平台字节序（大端/小端主机同结果）。
 * 接口约定 (Contract)   : nOrder 取值 0..3，其它值置 bErr 并返回 0；本函数只做位型重排，
 *                         不做符号扩展、不做量程换算（先重排再交 FC_DL_ModbusRegisterToEng）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wFirst  : WORD ｜ 报文里先到的 16 位（低地址寄存器）
// [IN   ] wSecond : WORD ｜ 报文里后到的 16 位（高地址寄存器）
// [IN   ] nOrder  : INT  ｜ 0 = ABCD（首字在高位，最常见） 1 = CDAB（字交换）
//                          2 = BADC（字节交换） 3 = DCBA（字与字节均交换）
// [OUT  ] bErr    : BOOL ｜ TRUE = nOrder 越界（非 0..3）
// [RET  ] 32 位量 : DWORD ｜ 按选定排列拼装的结果，可直接转 REAL/UDINT/TIME
// 计算口径 / formula: swap16(w) = (w AND 16#00FF) SHL 8 OR (w SHR 8)；
//   0: first<<16 OR second；1: second<<16 OR first；2: swap(first)<<16 OR swap(second)；
//   3: swap(second)<<16 OR swap(first)
// 调用示例 / usage: dwV := FC_DL_ModbusWordOrderPack(wFirst := 16#0001, wSecond := 16#0002,
//   nOrder := 0, bErr => bE);   // 返回 16#00010002，bE=FALSE
// 扫描周期 / scan:  FUNCTION 无内部状态；在应答解析步调用，或在组帧步反用同一排列
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusWordOrderPack : DWORD
VAR_INPUT
    wFirst  : WORD;
    wSecond : WORD;
    nOrder  : INT;
END_VAR
VAR_OUTPUT
    bErr : BOOL;
END_VAR
VAR
    dwA : DWORD;
    dwB : DWORD;
    dwS : DWORD;
END_VAR

bErr := FALSE;
FC_DL_ModbusWordOrderPack := 0;
dwA := WORD_TO_DWORD(wFirst);
dwB := WORD_TO_DWORD(wSecond);

CASE nOrder OF
    0:                                          (* ABCD：首字在高位 *)
        FC_DL_ModbusWordOrderPack := SHL(dwA, 16) OR dwB;
    1:                                          (* CDAB：字交换 *)
        FC_DL_ModbusWordOrderPack := SHL(dwB, 16) OR dwA;
    2:                                          (* BADC：每字内字节交换 *)
        dwS := (dwA AND 16#000000FF);
        dwS := SHL(dwS, 8) OR SHR(dwA, 8);
        FC_DL_ModbusWordOrderPack := SHL(dwS, 16);
        dwS := (dwB AND 16#000000FF);
        dwS := SHL(dwS, 8) OR SHR(dwB, 8);
        FC_DL_ModbusWordOrderPack := FC_DL_ModbusWordOrderPack OR dwS;
    3:                                          (* DCBA：字交换 + 字节交换 *)
        dwS := (dwB AND 16#000000FF);
        dwS := SHL(dwS, 8) OR SHR(dwB, 8);
        FC_DL_ModbusWordOrderPack := SHL(dwS, 16);
        dwS := (dwA AND 16#000000FF);
        dwS := SHL(dwS, 8) OR SHR(dwA, 8);
        FC_DL_ModbusWordOrderPack := FC_DL_ModbusWordOrderPack OR dwS;
ELSE
    bErr := TRUE;                               (* 越界：保持 0，不产出歧义位型 *)
END_CASE;

END_FUNCTION
