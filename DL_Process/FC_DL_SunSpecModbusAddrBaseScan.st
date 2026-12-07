(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SunSpecModbusAddrBaseScan
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B4 通信·协议·数据格式（SunSpec Modbus / OCPP 充电桩）
 * 功能 (Function)       :
 *   SunSpec 基础地址扫描：在寄存器块里找 "SunS" 标记（0x5375 0x6E53），返回标记后第一个
 *   模型头的偏移。所有 SunSpec 设备的后续解析都从这个偏移开始，偏移算错就全军覆没。
 * 溯源 (Origin)         : 道莅自研 · 依据 SunSpec Modbus 规范（SunSpec Alliance）第 4 节 Base Address 与 40000 段偏移规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 寄存器值 0~65535；偏移单位为寄存器数（16 位字）
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   anRegs   读到的寄存器数组（从块起始地址开始，长度不足时按 0 处理）
//   nCount   有效寄存器数
//   nStart   块起始地址（通常是 40000 或 0 基）
// 计算口径 / formula:
//   标记：regs[i]=16#5375 ('S''u') 且 regs[i+1]=16#6E53 ('n''S')
//   返回 = i + 2（标记之后即第一个模型 ID）
//   未找到返回 -1，调用方必须判负再继续
// 调用示例 / usage:
//   nOff := FC_DL_SunSpecModbusAddrBaseScan(anRegs := aBlk, nCount := 120,
//           nStart := 40000, bFound => bFound);
// 扫描周期 / 按需（设备上线握手时一次）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SunSpecModbusAddrBaseScan : INT
VAR_INPUT
    anRegs  : ARRAY[0..124] OF INT;  // 寄存器块（有符号承载，按位比较）
    nCount  : INT;                   // 有效数
    nStart  : INT;                   // 块起始地址
END_VAR
VAR_OUTPUT
    bFound  : BOOL;                  // TRUE = 找到标记
    nRegAddr: INT;                   // 标记所在实际寄存器地址
END_VAR
VAR CONSTANT
    DL_S1 : INT := 21365;   // 16#5375
    DL_S2 : INT := 28243;   // 16#6E53
    DL_2  : INT := 2;
END_VAR
VAR
    i    : INT;
    nOff : INT;
    nW1  : INT;
    nW2  : INT;
END_VAR

// 段 1｜预置
bFound := FALSE;
nRegAddr := 0;
nOff := -1;

// 段 2｜逐字比较（尾部留一个字的余量，避免越界）
IF nCount >= DL_2 THEN
    FOR i := 0 TO 123 DO
        IF (NOT bFound) AND (i + 1 < nCount) THEN
            nW1 := anRegs[i];
            nW2 := anRegs[i + 1];
            IF (nW1 = DL_S1) AND (nW2 = DL_S2) THEN
                bFound := TRUE;
                nOff := i + DL_2;
                nRegAddr := nStart + i;
            END_IF;
        END_IF;
    END_FOR;
END_IF;

FC_DL_SunSpecModbusAddrBaseScan := nOff;
END_FUNCTION
