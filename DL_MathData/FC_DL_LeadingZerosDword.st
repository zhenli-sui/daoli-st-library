(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeadingZerosDword
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 32 位字最高有效位之前的零位个数（count-leading-zeros）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 count leading zeros（数值归一化/浮点规格化的通用
 *                         算法描述）；因本编译器不支持 DOWNTO，改为升序外层+反向索引
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 仅 SHL/AND/EXIT，不依赖内建 CLZ
 * 接口约定 (Contract)   : 入 0 返回 32（全零特例，调用方须自判）
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 32 位字最高有效位之前的零位个数（count-leading-zeros）
// [IN   ] dwVal              : DWORD ｜ 原文无注
// [RET  ] <return>           : INT
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_LeadingZerosDword(dwVal := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LeadingZerosDword : INT
VAR_INPUT
    dwVal : DWORD;
END_VAR
VAR
    k : INT;
    i : INT;
    n : INT;
END_VAR

n := 32;
IF dwVal <> DWORD#16#00000000 THEN
    FOR k := 0 TO 31 DO
        i := 31 - k;
        IF (dwVal AND SHL(DWORD#16#00000001, i)) <> DWORD#16#00000000 THEN
            n := 31 - i;
            EXIT;
        END_IF;
    END_FOR;
END_IF;

FC_DL_LeadingZerosDword := n;
END_FUNCTION
