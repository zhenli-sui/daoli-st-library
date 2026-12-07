(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusBitFieldExtract
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 从 16 位寄存器中抽取一段连续位域（起始位 + 宽度），可选按
 *                         二补码做符号扩展。用于状态字（bit0 运行、bit3 故障…）、
 *                         档位编码、报警位图、多路开关量打包等现场最常见的解包动作。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 第 3 版位串类型
 *                         (WORD/DWORD) 位访问语义与 Modbus 寄存器位映射通行做法
 *                         （状态字按 bit 位定义，见各变频器/伺服手册「状态字 1」章节）；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         用 DWORD 承载移位与掩码，避开各平台对 WORD 移位溢出位的差异。
 * 接口约定 (Contract)   : nStart 0..15、nWidth 1..16、nStart+nWidth ≤ 16，否则置 bErr 并
 *                         返回 0（不返回看似合理的脏值）。bSigned=TRUE 时按位域最高位
 *                         做符号扩展，可正确读出 -40..125 这类带符号温度档。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wReg    : WORD ｜ 源寄存器值
// [IN   ] nStart  : INT  ｜ 位域起始位（0 = 最低位 LSB）
// [IN   ] nWidth  : INT  ｜ 位域宽度，1..16
// [IN   ] bSigned : BOOL ｜ TRUE = 按二补码解释（最高位为符号位）
// [OUT  ] bErr    : BOOL ｜ TRUE = 位置/宽度越界，返回值不可用
// [RET  ] 位域值  : DINT ｜ 无符号解释时为 0..65535；有符号解释时为 -32768..32767
// 计算口径 / formula: mask = ((1 SHL width) - 1) SHL start；v = (reg AND mask) SHR start；
//   bSigned 且 v ≥ 2^(width-1) 时 v := v - 2^width
// 调用示例 / usage: diFault := FC_DL_ModbusBitFieldExtract(wReg := 16#0008, nStart := 3,
//   nWidth := 1, bSigned := FALSE, bErr => bE);   // 返回 1（bit3 故障位）
// 扫描周期 / scan:  FUNCTION 无内部状态；在应答解析步逐字段调用，结果落中间变量
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusBitFieldExtract : DINT
VAR_INPUT
    wReg    : WORD;
    nStart  : INT;
    nWidth  : INT;
    bSigned : BOOL;
END_VAR
VAR_OUTPUT
    bErr : BOOL;
END_VAR
VAR
    dwReg  : DWORD;
    dwMask : DWORD;
    dwVal  : DWORD;
    diVal  : DINT;
    dSign  : DINT;
    dHalf  : DINT;
    dwOne  : DWORD;
END_VAR

bErr := FALSE;
FC_DL_ModbusBitFieldExtract := 0;

IF (nStart < 0) OR (nStart > 15) THEN
    bErr := TRUE;
    RETURN;
END_IF;
IF (nWidth < 1) OR (nWidth > 16) THEN
    bErr := TRUE;
    RETURN;
END_IF;
IF (nStart + nWidth) > 16 THEN
    bErr := TRUE;
    RETURN;
END_IF;

dwReg := WORD_TO_DWORD(wReg);
dwOne := 16#00000001;
dwMask := SHL(dwOne, nWidth) - dwOne;
dwMask := SHL(dwMask, nStart);
dwVal := SHR(dwReg AND dwMask, nStart);
diVal := DWORD_TO_DINT(dwVal);

IF bSigned AND (nWidth >= 2) THEN
    dHalf := DWORD_TO_DINT(SHL(dwOne, nWidth - 1));
    dSign := DWORD_TO_DINT(SHL(dwOne, nWidth));
    IF diVal >= dHalf THEN
        diVal := diVal - dSign;                 (* 符号扩展：减去 2^width *)
    END_IF;
END_IF;

FC_DL_ModbusBitFieldExtract := diVal;

END_FUNCTION
