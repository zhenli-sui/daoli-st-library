(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BcdPackDigits
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 四位十进制数（千/百/十/个）打包为 16 位 BCD，如 3,7,2,5 → 16#3725
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开规范 IEC 61131-3 BCD 字表示 + 拨码/数码管编码通用惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 纯整数位拼接，无平台依赖
 * 接口约定 (Contract)   : 任一位越界（<0 或 >9）时 bValid=FALSE 且输出 16#FFFF 哨兵，
 *                         调用方不得把哨兵当合法 BCD 使用
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 四位十进制数（千/百/十/个）打包为 16 位 BCD，如 3,7,2,5 → 16#3725
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [RET  ] <return>           : WORD
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_BcdPackDigits(bValid := TRUE);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BcdPackDigits : WORD
VAR_INPUT
    nThousand : INT;   (* 千位 0..9 *)
    nHundred  : INT;   (* 百位 0..9 *)
    nTen      : INT;   (* 十位 0..9 *)
    nUnit     : INT;   (* 个位 0..9 *)
END_VAR
VAR_OUTPUT
    bValid : BOOL;
END_VAR
VAR
    wOut : WORD;
END_VAR

bValid := TRUE;
IF (nThousand < 0) OR (nThousand > 9)
   OR (nHundred < 0) OR (nHundred > 9)
   OR (nTen < 0) OR (nTen > 9)
   OR (nUnit < 0) OR (nUnit > 9) THEN
    bValid := FALSE;
    wOut := WORD#16#FFFF;
ELSE
    wOut := SHL(INT_TO_WORD(nThousand), 12)
         OR SHL(INT_TO_WORD(nHundred), 8)
         OR SHL(INT_TO_WORD(nTen), 4)
         OR INT_TO_WORD(nUnit);
END_IF;

FC_DL_BcdPackDigits := wOut;
END_FUNCTION
