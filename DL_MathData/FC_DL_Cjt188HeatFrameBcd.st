(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cjt188HeatFrameBcd
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（CJ/T 188 户用计量仪表（水/热/气表））
 * 功能 (Function)       :
 *   CJ/T 188 累计热量（5 字节 BCD）定点解析：热量表通常以 0.01 kWh 或
 *   0.01 GJ 为单位用 5 字节 BCD 报累计值。BCD 逐位乘 10 累加后再乘刻度，
 *   避免"先转 INT 再乘"造成的溢出（5 字节 BCD 最大值约 10^10，超 32 位）。

 * 溯源 (Origin)         : 道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 累计热量数据格式（5 字节 BCD）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 5 个 BCD 字节 + 刻度；输出实值与合法性
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byB0..byB4 : BYTE                  ｜ 5 字节 BCD（高字节在前）
// [IN  ] rScale     : REAL                  ｜ 刻度（0.01 kWh 传 0.01）
// [OUT ] rValue     : REAL                  ｜ 累计热量实值
// [OUT ] bBcdValid  : BOOL                  ｜ TRUE = 半字节均 0~9
// [OUT ] bOverflow  : BOOL                  ｜ TRUE = 超出 REAL 有效精度（>1e6）
// 计算口径 / formula:
//   逐字节：v = v × 100 + (高半字节×10 + 低半字节)
//   实值 = v × rScale ；v > 1e6 时置 bOverflow（REAL 仅 7 位有效数字）
// 调用示例 / usage:
//   rV := FC_DL_Cjt188HeatFrameBcd(byB0 := 16#00, byB1 := 16#00, byB2 := 16#12,
//           byB3 := 16#34, byB4 := 16#56, rScale := 0.01,
//           rValue => rV, bBcdValid => bV, bOverflow => bO);
//     // BCD 123456 × 0.01 = 1234.56 kWh
// 扫描周期 / scan: 每次读累计量时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cjt188HeatFrameBcd : REAL
VAR_INPUT
    byB0  : BYTE;      // BCD 高字节
    byB1  : BYTE;
    byB2  : BYTE;
    byB3  : BYTE;
    byB4  : BYTE;      // BCD 低字节
    rScale: REAL;      // 刻度
END_VAR
VAR_OUTPUT
    rValue   : REAL;   // 实值
    bBcdValid: BOOL;   // BCD 合法
    bOverflow: BOOL;   // 超精度
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_10  : INT := 10;
    DL_9   : INT := 9;
    DL_1E6 : REAL := 1000000.0;
    DL_M0F : BYTE := 16#0F;
END_VAR
VAR
    abyT : ARRAY[0..4] OF BYTE;
    nIdx : INT;
    nHi  : INT;
    nLo  : INT;
    rAcc : REAL;
END_VAR

rValue := 0.0;
bBcdValid := TRUE;
bOverflow := FALSE;
abyT[0] := byB0;
abyT[1] := byB1;
abyT[2] := byB2;
abyT[3] := byB3;
abyT[4] := byB4;

// 段 1｜合法性
FOR nIdx := 0 TO 4 DO
    nHi := BYTE_TO_INT((abyT[nIdx] AND 16#F0) / 16);
    nLo := BYTE_TO_INT(abyT[nIdx] AND DL_M0F);
    IF nHi > DL_9 OR nLo > DL_9 THEN
        bBcdValid := FALSE;
    END_IF;
END_FOR;

// 段 2｜BCI 累加（用 REAL 承接，避开 10^10 溢出）
IF bBcdValid THEN
    rAcc := 0.0;
    FOR nIdx := 0 TO 4 DO
        nHi := BYTE_TO_INT((abyT[nIdx] AND 16#F0) / 16);
        nLo := BYTE_TO_INT(abyT[nIdx] AND DL_M0F);
        rAcc := rAcc * DL_100 + INT_TO_REAL(nHi * DL_10 + nLo);
    END_FOR;
    rValue := rAcc * rScale;
    IF rAcc > DL_1E6 THEN
        bOverflow := TRUE;
    END_IF;
END_IF;
FC_DL_Cjt188HeatFrameBcd := rValue;

END_FUNCTION
