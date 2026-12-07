(*==============================================================================
 * 组件名称 (Component)  : FB_DL_LeadLagComp
 * 类型 (Type)           : FB（超前-滞后补偿器 · 一阶）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （连续域 G(s)=K·(T2·s+1)/(T1·s+1) 后向欧拉离散：
 *                          y[k]=a1·y[k-1]+b0·x[k]+b1·x[k-1]，
 *                          a1=T1/(T1+Ts)，b0=K(T2+Ts)/(T1+Ts)，b1=-K·T2/(T1+Ts)；
 *                          经典过程控制教科书式，未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 回路相位补偿、给定值整形、串级副回路快速性提升
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   fIn 输入；fTs 采样周期 s；fT1 滞后时间 s（>0）；fT2 超前时间 s（≥0）；fK 增益
 *   bEnable 使能；bReset 复位（清历史）；bBypass 旁通（fOut:=fIn）
 *   fOut 补偿输出；bValid 本拍有效；wDiag 诊断字
 *   wDiag 位: 16#0001 Ts 非法 16#0002 T1 非法 16#0008 入参非有限
 * 设计约束 (Design)     :
 *   ① 系数按 Ts/T1/T2/K 每拍重算，支持在线改参数（改参不清历史，无扰切换）
 *   ② T1<=0 时退化为纯比例 K·(T2/Ts+1)，并置诊断位（不除零）
 *   ③ 首拍以 x[k-1]=x[k] 初始化，避免上电冲击
 *   ④ 非有限入参保留上一拍输出，不污染状态
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.01 ｜ 原文无注
// [IN   ] fT1                : REAL := 1.0 ｜ 原文无注
// [IN   ] fT2                : REAL := 0.1 ｜ 原文无注
// [IN   ] fK                 : REAL := 1.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [IN   ] bBypass            : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_LeadLagComp(fIn := 1.0, fTs := 1.0, fT1 := 1.0, fT2 := 1.0, fK := 1.0, bEnable := TRUE);
//   输出 fOut、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_LeadLagComp
VAR_INPUT
    fIn     : REAL;
    fTs     : REAL := 0.01;
    fT1     : REAL := 1.0;
    fT2     : REAL := 0.1;
    fK      : REAL := 1.0;
    bEnable : BOOL := TRUE;
    bReset  : BOOL;
    bBypass : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    _fXp    : REAL;
    _fYp    : REAL;
    _fA1    : REAL;
    _fB0    : REAL;
    _fB1    : REAL;
    _bInit  : BOOL;
    _bOk    : BOOL;
END_VAR

wDiag  := 16#0000;
bValid := FALSE;
_bOk   := TRUE;

IF bReset THEN
    _bInit := FALSE;
    _fXp := 0.0;
    _fYp := 0.0;
    fOut := 0.0;
    IF bBypass THEN
        fOut := fIn;
    END_IF
    bValid := TRUE;
    _bOk := FALSE;
END_IF

IF (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30) THEN
    wDiag := wDiag OR 16#0008;
    _bOk := FALSE;
END_IF
IF (fTs <= 0.0) OR (fTs <> fTs) THEN
    wDiag := wDiag OR 16#0001;
    _bOk := FALSE;
END_IF

IF _bOk AND bBypass THEN
    fOut := fIn;
    _fXp := fIn;
    _fYp := fIn;
    _bInit := TRUE;
    bValid := TRUE;
    _bOk := FALSE;
END_IF

IF _bOk THEN
    IF fT1 <= 0.0 THEN
        wDiag := wDiag OR 16#0002;
        _fA1 := 0.0;
        _fB0 := fK * (1.0 + fT2 / fTs);
        _fB1 := -fK * fT2 / fTs;
    ELSE
        _fA1 := fT1 / (fT1 + fTs);
        _fB0 := fK * (fT2 + fTs) / (fT1 + fTs);
        _fB1 := -fK * fT2 / (fT1 + fTs);
    END_IF

    IF NOT _bInit THEN
        _fXp := fIn;
        _fYp := fK * fIn;
        _bInit := TRUE;
    END_IF

    IF bEnable THEN
        fOut := _fA1 * _fYp + _fB0 * fIn + _fB1 * _fXp;
        IF (fOut <> fOut) OR (fOut > 1.0E30) OR (fOut < -1.0E30) THEN
            fOut := _fYp;
            wDiag := wDiag OR 16#0008;
        END_IF
        _fYp := fOut;
        _fXp := fIn;
    ELSE
        fOut := _fYp;
    END_IF
    bValid := TRUE;
END_IF

END_FUNCTION_BLOCK
