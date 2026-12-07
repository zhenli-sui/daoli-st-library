(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Crc16Xmodem
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : CRC-16/XMODEM（poly=16#1021, init=16#0000, 不反射,
 *                         xorout=16#0000）逐位实现，不依赖查表
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开规范 CRC-16/XMODEM（XMODEM/YMODEM 文件校验族的公开
 *                         算法描述）；仅参考多项式与位序定义，未复制任何源码行
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop —— 仅用 SHL/XOR/
 *                         BYTE_TO_WORD，无平台依赖
 * 接口约定 (Contract)   : nLen 越界自动钳位 0..256；返回即 CRC（高位先出）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: CRC-16/XMODEM（poly=16#1021, init=16#0000, 不反射,
// [RET  ] <return>           : WORD
// 调用示例 / usage:  FC_DL_Crc16Xmodem();
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Crc16Xmodem : WORD
VAR_INPUT
    pData : ARRAY[0..255] OF BYTE;   (* 载荷缓冲 *)
    nLen  : INT;                     (* 有效字节数 *)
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
    wCrc := wCrc XOR SHL(BYTE_TO_WORD(pData[i]), 8);
    FOR j := 1 TO 8 DO
        IF (wCrc AND WORD#16#8000) <> WORD#16#0000 THEN
            wCrc := SHL(wCrc, 1) XOR WORD#16#1021;
        ELSE
            wCrc := SHL(wCrc, 1);
        END_IF;
    END_FOR;
END_FOR;

FC_DL_Crc16Xmodem := wCrc;
END_FUNCTION
