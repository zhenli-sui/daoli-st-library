(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChecksumXor8
 * 类型 (Type)           : FC（8 位异或校验和）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：XOR checksum（ASCII 协议常见校验，如 NMEA/自定义串口帧）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 串口 ASCII 帧、简易命令帧校验；单帧 ≤256 字节
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : abyData 数据区；nLen 1..256；bySum 异或结果；bValid；wDiag 16#0001 长度非法
 * 设计约束 (Design)     : ① 逐字节异或折叠，初值 0；② 不含帧头帧尾，语义由调用方约定
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] nLen               : INT ｜ 原文无注
// [INOUT] abyData            : ARRAY[0..255] OF BYTE ｜ 原文无注
// [OUT  ] bySum              : BYTE ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BYTE
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ChecksumXor8(nLen := 1, abyData := aRef, bySum := 16#01, bValid := TRUE, wDiag := 16#01);
//   注：aRef/stTmp/'text' 为复合类型占位实参，按现场实际变量类型替换
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ChecksumXor8 : BYTE
VAR_IN_OUT
    abyData : ARRAY[0..255] OF BYTE;
END_VAR
VAR_INPUT
    nLen : INT;
END_VAR
VAR_OUTPUT
    bySum  : BYTE;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    byAcc : BYTE;
    i     : INT;
END_VAR
byAcc := 16#00;
bValid := FALSE;
wDiag := 0;
IF (nLen >= 1) AND (nLen <= 256) THEN
    FOR i := 0 TO nLen - 1 DO
        byAcc := byAcc XOR abyData[i];
    END_FOR
    bySum := byAcc;
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
    bySum := 16#00;
END_IF
FC_DL_ChecksumXor8 := bySum;
END_FUNCTION
