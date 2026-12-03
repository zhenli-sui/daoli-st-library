(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc8Maxim
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : CRC-8/MAXIM-DOW（Dallas/1-Wire，poly=16#31 反射为 16#8C，
 *                         init=16#00，refin/refout=true，xorout=16#00）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开规范 CRC-8/MAXIM（Maxim/Dallas 1-Wire 器件 ROM 校验
 *                         的公开算法描述）；仅参考多项式与反射位序
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 用 WORD 承载 8 位累加后掩码，
 *                         规避各平台 BYTE 移位宽度差异
 * 接口约定 (Contract)   : nLen 钳位 0..256；返回低 8 位有效
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: CRC-8/MAXIM-DOW（Dallas/1-Wire，poly=16#31 反射为 16#8C，
// [IN   ] pData              : ARRAY[0..255] OF BYTE ｜ 原文无注
// [IN   ] nLen               : INT ｜ 原文无注
// [RET  ] <return>           : BYTE
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_Crc8Maxim(pData := aRef, nLen := 1);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Crc8Maxim : BYTE
VAR_INPUT
    pData : ARRAY[0..255] OF BYTE;
    nLen  : INT;
END_VAR
VAR
    i    : INT;
    j    : INT;
    wCrc : WORD;
END_VAR

wCrc := WORD#16#0000;
IF nLen > 256 THEN
    nLen := 256;
ELSIF nLen < 0 THEN
    nLen := 0;
END_IF;

FOR i := 0 TO nLen - 1 DO
    wCrc := wCrc XOR BYTE_TO_WORD(pData[i]);
    FOR j := 1 TO 8 DO
        IF (wCrc AND WORD#16#0001) <> WORD#16#0000 THEN
            wCrc := SHR(wCrc, 1) XOR WORD#16#008C;
        ELSE
            wCrc := SHR(wCrc, 1);
        END_IF;
    END_FOR;
    wCrc := wCrc AND WORD#16#00FF;
END_FOR;

FC_DL_Crc8Maxim := WORD_TO_BYTE(wCrc AND WORD#16#00FF);
END_FUNCTION
