(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusBitFieldInsert
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 把一段位域写入 16 位寄存器的指定位置，**保留其余位不变**。
 *                         用于组合命令字（bit0 启动、bit1 复位、bit4..6 速度档）——现场
 *                         最易出错的就是「直接整字赋值把别人写的位冲掉」。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 61131-3 第 3 版位串类型位
 *                         操作语义，与 Modbus 控制字按位定义的通行写法（变频器控制字 1
 *                         位表）；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         清位用 XOR 掩码而非 NOT 运算符，规避个别平台对位串 NOT 的
 *                         宽度提升差异。
 * 接口约定 (Contract)   : nStart 0..15、nWidth 1..16、nStart+nWidth ≤ 16，否则置 bErr 并
 *                         原值返回；写入值超出位域宽度时按低位截断并置 bTruncated，
 *                         不静默溢出到相邻位域。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] wReg       : WORD ｜ 原寄存器值（其余位将被保留）
// [IN   ] nStart     : INT  ｜ 位域起始位（0 = 最低位 LSB）
// [IN   ] nWidth     : INT  ｜ 位域宽度，1..16
// [IN   ] diVal      : DINT ｜ 待写入的值（负值按二补码低 width 位写入）
// [OUT  ] bErr       : BOOL ｜ TRUE = 位置/宽度越界，返回值等于入参 wReg
// [OUT  ] bTruncated : BOOL ｜ TRUE = 值超宽被截断（只保留低位）
// [RET  ] 新寄存器值 : WORD
// 计算口径 / formula: mask = ((1 SHL width) - 1) SHL start；
//   keep = reg AND (16#FFFFFFFF XOR mask)；put = (val AND maskall) AND mask；
//   result = keep OR put
// 调用示例 / usage: wCmd := FC_DL_ModbusBitFieldInsert(wReg := wCmdOld, nStart := 4,
//   nWidth := 3, diVal := 5, bErr => bE, bTruncated => bT);   // bit4..6 写入档位 5
// 扫描周期 / scan:  FUNCTION 无内部状态；建议先读出整字、改位、再整体写回，避免读改写竞态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusBitFieldInsert : WORD
VAR_INPUT
    wReg   : WORD;
    nStart : INT;
    nWidth : INT;
    diVal  : DINT;
END_VAR
VAR_OUTPUT
    bErr       : BOOL;
    bTruncated : BOOL;
END_VAR
VAR
    dwReg  : DWORD;
    dwMask : DWORD;
    dwFull : DWORD;
    dwKeep : DWORD;
    dwPut  : DWORD;
    dwVal  : DWORD;
    dwOne  : DWORD;
    dwAll  : DWORD;
END_VAR

bErr := FALSE;
bTruncated := FALSE;
FC_DL_ModbusBitFieldInsert := wReg;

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

dwOne := 16#00000001;
dwAll := 16#FFFFFFFF;
dwFull := SHL(dwOne, nWidth) - dwOne;                 (* 宽 width 的全 1 *)
dwMask := SHL(dwFull, nStart);                        (* 定位到目标位域 *)
dwReg := WORD_TO_DWORD(wReg);
dwVal := DINT_TO_DWORD(diVal);

(* 超宽检测：值的高位是否还有内容（宽度 = 16 时不检测，位型本就 16 位） *)
IF nWidth < 16 THEN
    IF (dwVal AND (dwAll XOR dwFull)) <> 0 THEN
        bTruncated := TRUE;
    END_IF;
END_IF;

dwKeep := dwReg AND (dwAll XOR dwMask);
dwPut := (dwVal AND dwFull) AND dwMask;
FC_DL_ModbusBitFieldInsert := DWORD_TO_WORD(dwKeep OR dwPut);

END_FUNCTION
