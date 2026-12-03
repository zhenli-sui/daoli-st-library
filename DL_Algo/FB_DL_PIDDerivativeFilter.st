(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PIDDerivativeFilter
 * 类型 (Type)           : FB（微分先行 + 一阶滤波（防微分冲击））
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：derivative-on-measurement with first-order filter（Åström & Hägglund, PID Controllers 2nd ed. §3.4）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 温度/压力回路，给定阶跃时避免微分冲击；与存量 PID 抗饱和口径一致
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fPV 过程值；fTs 采样周期 s；fTd 微分时间 s；fTf 滤波时间 s（0=不滤）；bEnable；bReset 复位内部状态；fD 微分项；fDFilt 滤波后微分；bValid；wDiag 16#0001 Ts 非法
 * 设计约束 (Design)     : ① 微分作用于测量值（不含给定），阶跃给定无冲击；② alpha=Ts/(Ts+Tf) 后向欧拉离散；③ 首扫以当前 PV 初始化，输出 0 不跳变
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fPV                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fTd                : REAL := 0.0 ｜ 原文无注
// [IN   ] fTf                : REAL := 0.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fD                 : REAL ｜ 原文无注
// [OUT  ] fDFilt             : REAL ｜ 原文无注
// [OUT  ] fRaw               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_PIDDerivativeFilter(fPV := 1.0, fTs := 1.0, fTd := 1.0, fTf := 1.0, bEnable := TRUE, bReset := TRUE);
//   输出 fD、fDFilt、fRaw、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PIDDerivativeFilter
VAR_INPUT
    fPV     : REAL;
    fTs     : REAL := 0.1;
    fTd     : REAL := 0.0;
    fTf     : REAL := 0.0;
    bEnable : BOOL := TRUE;
    bReset  : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fD      : REAL;
    fDFilt  : REAL;
    fRaw    : REAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    fPVPrev : REAL;
    fAlpha  : REAL;
    bInit   : BOOL;
END_VAR
wDiag := 0;
bValid := FALSE;
IF bReset OR (NOT bInit) THEN
    fPVPrev := fPV;
    fDFilt := 0.0;
    fRaw := 0.0;
    fD := 0.0;
    bInit := TRUE;
    bValid := TRUE;
ELSIF fTs <= 0.0 THEN
    wDiag := 16#0001;
    fD := 0.0;
ELSIF NOT bEnable THEN
    fRaw := 0.0;
    fDFilt := 0.0;
    fD := 0.0;
    bValid := TRUE;
ELSE
    fRaw := (fPV - fPVPrev) / fTs;
    IF fTf > 0.0 THEN
        fAlpha := fTs / (fTs + fTf);
    ELSE
        fAlpha := 1.0;
    END_IF
    fDFilt := fDFilt + fAlpha * (fRaw - fDFilt);
    fD := fTd * fDFilt;
    fPVPrev := fPV;
    bValid := TRUE;
END_IF
END_FUNCTION_BLOCK
