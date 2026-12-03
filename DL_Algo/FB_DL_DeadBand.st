(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DeadBand
 * 类型 (Type)           : FB（带输出回差的死区，可选残差透传）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （deadband / dead-zone with hysteresis，控制阀死区
 *                          补偿与信号去抖的公开语义；未复制任何源码行）
 * 适配范围 (Scope)      : 设定值微调抑制、阀位死区补偿、传感器零点漂移屏蔽
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn        输入；fBand 死区半宽（>0）；fHyst 输出回差（0..fBand）
 *   bPassThru  真：输出 = 上次输出 + 超出死区的残差（不丢小幅变化，抗积分饱和）
 *              假：死区内输出冻结在上次值（经典死区）
 *   fOut       输出；bActive 表示当前处于死区外（补偿生效）
 *   wDiag : 16#0001 带宽非法（钳位为 0 → 直通） 16#0002 回差 > 带宽（钳到带宽）
 *           16#0003 输入非有限（输出保持）
 * 设计约束 (Design)    :
 *   ① 回差作用于「进入死区」的门限：已出死区后需回落到 fBand - fHyst 才冻结，
 *      防止在边界抖动导致输出高频跳变
 *   ② 首扫以 fIn 播种输出，不做 0 起步
 *   ③ 透传模式下输出单调跟随残差累计，无静差
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fBand              : REAL := 0.0 ｜ 原文无注
// [IN   ] fHyst              : REAL := 0.0 ｜ 原文无注
// [IN   ] bPassThru          : BOOL := FALSE ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bActive            : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_DeadBand(fIn := 1.0, fBand := 1.0, fHyst := 1.0, bPassThru := TRUE, bReset := TRUE);
//   输出 fOut、bActive、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DeadBand
VAR_INPUT
    fIn        : REAL;
    fBand      : REAL := 0.0;
    fHyst      : REAL := 0.0;
    bPassThru  : BOOL := FALSE;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;
    bActive : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    fBandE  : REAL;
    fErr    : REAL;
    bOut    : BOOL;
    bPrim   : BOOL;
END_VAR

wDiag := 16#0000;

IF bReset THEN
    bPrim := FALSE;
    bOut  := FALSE;
    bActive := FALSE;
END_IF

fBandE := ABS(fBand);
IF (fBand <> fBand) OR (fBandE > 1.0E12) THEN
    wDiag := wDiag OR 16#0001;
    fBandE := 0.0;
END_IF

IF fHyst < 0.0 THEN
    wDiag := wDiag OR 16#0002;
    fHyst := 0.0;
ELSIF fHyst > fBandE THEN
    wDiag := wDiag OR 16#0002;
    fHyst := fBandE;
END_IF

IF (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30) THEN
    wDiag := wDiag OR 16#0003;
    RETURN;
END_IF

IF NOT bPrim THEN
    fOut := fIn;
    bPrim := TRUE;
    bOut := FALSE;
    bActive := FALSE;
    RETURN;
END_IF

fErr := fIn - fOut;

IF bOut THEN
    (* 已出死区：需回落到 (band - hyst) 内才重新冻结 *)
    IF ABS(fErr) <= (fBandE - fHyst) THEN
        bOut := FALSE;
    END_IF
ELSE
    IF ABS(fErr) > fBandE THEN
        bOut := TRUE;
    END_IF
END_IF

IF bOut THEN
    IF fBandE > 0.0 THEN
        IF fErr > fBandE THEN
            fErr := fErr - fBandE;
        ELSIF fErr < -fBandE THEN
            fErr := fErr + fBandE;
        ELSE
            fErr := 0.0;
        END_IF
    END_IF
    IF bPassThru THEN
        fOut := fOut + fErr;
    ELSE
        fOut := fIn;
    END_IF
END_IF

IF fOut > 1.0E30 THEN
    fOut := 1.0E30;
ELSIF fOut < -1.0E30 THEN
    fOut := -1.0E30;
END_IF

bActive := bOut;
END_FUNCTION_BLOCK
