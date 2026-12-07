(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitReverse32
 * 类型 (Type)           : FC（32 位位序反转）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：bit reversal permutation（FFT 蝶形重排惯例）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 通信字节/位序适配（大小端混用设备）、FFT 位反转重排前置
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : dwIn 输入字；FC_DL_BitReverse32 返回反转字；nBits 实际处理位宽 1..32
 * 设计约束 (Design)     : ① 左移累加 + 取最低位，32 次；② nBits<32 时做 nBits 位局部反转（等价右对齐）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] dwIn               : DWORD ｜ 原文无注
// [IN   ] nBits              : INT := 32 ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : DWORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_BitReverse32(dwIn := 16#01, nBits := 1, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BitReverse32 : DWORD
VAR_INPUT
    dwIn  : DWORD;
    nBits : INT := 32;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    dwOut : DWORD;
    i     : INT;
    n     : INT;
END_VAR
bValid := FALSE;
wDiag := 0;
IF (nBits >= 1) AND (nBits <= 32) THEN
    n := nBits;
    dwOut := 16#00000000;
    FOR i := 0 TO n - 1 DO
        dwOut := SHL(dwOut, 1) OR (SHR(dwIn, i) AND 16#00000001);
    END_FOR
    FC_DL_BitReverse32 := dwOut;
    bValid := TRUE;
ELSE
    wDiag := 16#0001;
    FC_DL_BitReverse32 := dwIn;
END_IF
END_FUNCTION
