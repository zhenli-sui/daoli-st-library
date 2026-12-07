(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ComplexExp
 * 类型 (Type)           : FC（复数指数 exp(a+jb)）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：Euler 公式 e^(a+jb)=e^a(cos b + j sin b)；|a| 上限钳位 80 防 EXP 溢出
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 频域分析、复阻抗计算、解析信号构造
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : cIn 复数输入（COMPLEX，依赖 DL_Base/GVL_DL_ShimTypes）；cOut 结果；fMag 中间模；bValid；wDiag 16#0001 实部越界钳位
 * 设计约束 (Design)     : ① 实部钳位 ±80（e^80≈5.5E34，LREAL 安全）；② 三角函数直接取平台标准 COS/SIN；③ 编译单元须并入 Shim 类型文件（bundle 模式）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] cIn                : COMPLEX ｜ 原文无注
// [OUT  ] cOut               : COMPLEX ｜ 原文无注
// [OUT  ] fMag               : LREAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// [RET  ] <return>           : BOOL
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := FC_DL_ComplexExp(cIn := 0, cOut := 0, fMag := 1.0, bValid := TRUE, wDiag := 16#01);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ComplexExp : BOOL
VAR_INPUT
    cIn : COMPLEX;
END_VAR
VAR_OUTPUT
    cOut   : COMPLEX;
    fMag   : LREAL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    fA : LREAL;
END_VAR
wDiag := 0;
fA := cIn.re;
IF fA > 80.0 THEN
    fA := 80.0;
    wDiag := 16#0001;
ELSIF fA < -80.0 THEN
    fA := -80.0;
    wDiag := 16#0001;
END_IF
fMag := EXP(fA);
cOut.re := fMag * COS(cIn.im);
cOut.im := fMag * SIN(cIn.im);
bValid := TRUE;
FC_DL_ComplexExp := bValid;
END_FUNCTION
