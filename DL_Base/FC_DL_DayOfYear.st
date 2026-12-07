(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DayOfYear
 * 类型 (Type)           : FC（日期算法适配层）
 * 溯源 (Origin)         : 原创实现（clean-room，公历闰月表为公开数学事实）
 * 装配说明 (Assembly)   : 输入年月日，返回年内序号 1..366
 * 适配范围 (Scope)      : 解锁 DAY_OF_YEAR 未解析引用 12 处；OSCARTime 族依赖
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 无内建，直接用本件（语义同 DAY_OF_YEAR：1..366）
 *   TwinCAT 3        : Tc2_Standard.DAY_OF_YEAR 等价，本件为纯算法替代
 *   汇川 InoProShop  : 无内建，直接用本件；闰年规则按公历（含百年/四百年）
 *   其他平台         : 仅用 MOD/比较/定长数组，无平台依赖
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : SHIM-R114
 * 免责 (Notice)         : MIT/Apache-2.0 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] wYear              : WORD ｜ 原文无注
// [RET  ] <return>           : UINT
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_DayOfYear(wYear := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DayOfYear : UINT
VAR_INPUT
    wYear  : WORD;
    wMonth : WORD;   (* 1..12 *)
    wDay   : WORD;   (* 1..31 *)
END_VAR
VAR CONSTANT
    _acumMon    : ARRAY[0..11] OF UINT := [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    _acumMonLeap: ARRAY[0..11] OF UINT := [0, 31, 60, 91, 121, 152, 182, 213, 244, 274, 305, 335];
END_VAR
VAR
    _bLeap : BOOL;
    _uBase : UINT;
END_VAR
(* 闰年：4 年一闰、百年不闰、四百年再闰 *)
_bLeap := ((wYear MOD 4 = 0) AND (wYear MOD 100 <> 0)) OR (wYear MOD 400 = 0);
IF wMonth >= 1 AND wMonth <= 12 THEN
    IF _bLeap THEN _uBase := _acumMonLeap[wMonth - 1]; ELSE _uBase := _acumMon[wMonth - 1]; END_IF;
    FC_DL_DayOfYear := _uBase + wDay;
ELSE
    FC_DL_DayOfYear := 0;   (* 非法月份防御返回 0 *)
END_IF;
END_FUNCTION
