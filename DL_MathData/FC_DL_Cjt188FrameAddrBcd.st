(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cjt188FrameAddrBcd
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（CJ/T 188 户用计量仪表（水/热/气表））
 * 功能 (Function)       :
 *   CJ/T 188 表号（7 字节 BCD）解析：校验每个半字节都不大于 9，
 *   再按大端拼出厂商代码与表序号。表号写反是现场"抄表抄到邻居家"的根因，
 *   而 BCD 里混进 A~F 则是串口干扰的典型痕迹——两者都必须在解析入口拦。

 * 溯源 (Origin)         : 道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 表号（7 字节 BCD）编码规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 7 个 BCD 字节；输出合法性、厂商码、序号
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byA0..byA6 : BYTE                  ｜ 表号 7 字节（低字节在前的大端报文里按报文序传入）
// [IN  ] nByteOrder : INT                   ｜ 1 报文序直拼 2 反序拼
// [OUT ] bBcdValid  : BOOL                  ｜ TRUE = 所有半字节 0~9
// [OUT ] nVendorCode: DINT                  ｜ 厂商代码（高 4 字节）
// [OUT ] nSerialNo  : DINT                  ｜ 表序号（低 3 字节）
// [OUT ] nBadNibble : INT                   ｜ 首个非法半字节位置（-1 = 无）
// 计算口径 / formula:
//   半字节合法性：((b >> 4) <= 9) 且 ((b AND 0x0F) <= 9)
//   厂商码 = 前 4 字节按大端十进制拼装；序号 = 后 3 字节
//   反序时按 A6..A0 顺序处理
// 调用示例 / usage:
//   bOk := FC_DL_Cjt188FrameAddrBcd(byA0 := 16#12, byA1 := 16#34, byA2 := 16#56,
//           byA3 := 16#78, byA4 := 16#90, byA5 := 16#12, byA6 := 16#34, nByteOrder := 1,
//           bBcdValid => bV, nVendorCode => nV, nSerialNo => nS, nBadNibble => nB);
//     // 全合法，厂商码 12345678，序号 901234
// 扫描周期 / scan: 每次抄表解析表号时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cjt188FrameAddrBcd : INT
VAR_INPUT
    byA0      : BYTE;  // 表号字节 0
    byA1      : BYTE;  // 表号字节 1
    byA2      : BYTE;  // 表号字节 2
    byA3      : BYTE;  // 表号字节 3
    byA4      : BYTE;  // 表号字节 4
    byA5      : BYTE;  // 表号字节 5
    byA6      : BYTE;  // 表号字节 6
    nByteOrder: INT;   // 1 直拼 2 反序
END_VAR
VAR_OUTPUT
    bBcdValid  : BOOL; // BCD 合法
    nVendorCode: DINT; // 厂商码
    nSerialNo  : DINT; // 序号
    nBadNibble : INT;  // 非法位置
END_VAR
VAR CONSTANT
    DL_M0F : BYTE := 16#0F;
    DL_9   : INT := 9;
    DL_10  : DINT := 10;
END_VAR
VAR
    nHi   : INT;
    nLo   : INT;
    nBad  : INT;
    nIdx  : INT;
    abyT  : ARRAY[0..6] OF BYTE;
    byT   : BYTE;
END_VAR

bBcdValid := TRUE;
nVendorCode := 0;
nSerialNo := 0;
nBadNibble := -1;

// 段 1｜按字节序装本地数组
abyT[0] := byA0;
abyT[1] := byA1;
abyT[2] := byA2;
abyT[3] := byA3;
abyT[4] := byA4;
abyT[5] := byA5;
abyT[6] := byA6;
nBad := -1;

// 段 2｜半字节合法性（逐字节检查，只看 0~9）
FOR nIdx := 0 TO 6 DO
    byT := abyT[nIdx];
    nHi := BYTE_TO_INT((byT AND 16#F0) / 16);
    nLo := BYTE_TO_INT(byT AND DL_M0F);
    IF nHi > DL_9 OR nLo > DL_9 THEN
        bBcdValid := FALSE;
        IF nBad < 0 THEN
            nBad := nIdx;
        END_IF;
    END_IF;
END_FOR;
nBadNibble := nBad;

// 段 3｜按字节序拼装（直拼：低位在前累乘；反序：高位在前累乘）
IF bBcdValid THEN
    IF nByteOrder = 1 THEN
        nVendorCode := BYTE_TO_DINT(abyT[0]);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT(abyT[1] AND DL_M0F);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT((abyT[1] AND 16#F0) / 16);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT(abyT[2] AND DL_M0F);
        nSerialNo := BYTE_TO_DINT(abyT[3]);
        nSerialNo := nSerialNo * DL_10 + BYTE_TO_DINT(abyT[4]);
        nSerialNo := nSerialNo * DL_10 + BYTE_TO_DINT(abyT[5]);
        nSerialNo := nSerialNo * DL_10 + BYTE_TO_DINT(abyT[6] AND DL_M0F);
    ELSE
        nVendorCode := BYTE_TO_DINT(abyT[6] AND DL_M0F);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT(abyT[5]);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT(abyT[4]);
        nVendorCode := nVendorCode * DL_10 + BYTE_TO_DINT(abyT[3]);
        nSerialNo := BYTE_TO_DINT(abyT[2]);
        nSerialNo := nSerialNo * DL_10 + BYTE_TO_DINT(abyT[1] AND DL_M0F);
        nSerialNo := nSerialNo * DL_10 + BYTE_TO_DINT(abyT[0]);
    END_IF;
END_IF;
FC_DL_Cjt188FrameAddrBcd := nBadNibble;

END_FUNCTION
