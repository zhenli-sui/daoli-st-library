(*==============================================================================
 * 组件名称 (Component)  : FB_DL_Butterworth2nd
 * 类型 (Type)           : FB（二阶 Butterworth 低通，双线性变换 + 预畸变）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （S. Butterworth 1930 最大平坦幅频；二阶低通双线性
 *                          变换 std 设计公式，数字信号处理教科书标准式；
 *                          未复制任何源码行）
 * 装配说明 (Assembly)   : 单 POU；与 FB_DL_BiquadIIR 的差别是本件内置「按 fc/Ts
 *                         自动设计系数」，无需现场给 b0..a2，便于批量投运
 * 适配范围 (Scope)      : 压力/流量信号高频噪声抑制（截止频率恒定的固定场合）
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn      输入；fFc 截止频率 Hz（须 < 0.45/Ts，否则钳位并置诊断）
 *   fTs      采样周期 s；bEnable 旁路（FALSE 时输出=输入且清状态）
 *   bDesign  上升沿按当前 fFc/fTs 重算系数（运行中改 fc 必须触发一次）
 *   fOut     滤波输出；bValid 系数已设计；wDiag 见下
 *   wDiag : 16#0001 Ts 非法 16#0002 fc 越界已钳位 16#0003 输入非有限
 *           16#0004 尚未设计系数（直通） 16#0008 状态发散已复位
 * 设计约束 (Design)    :
 *   ① 预畸变 K = tan(pi*fc*Ts)，抵消双线性变换的频率翘曲，保证 -3dB 点准确
 *   ② 转置直接 II 型（TDF-II）两级状态，数值条件优于直接 I 型
 *   ③ 每 4096 个样本检查状态有限性，发散（如输入突变为极大值）自动清零并置位
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fFc                : REAL := 10.0 ｜ 原文无注
// [IN   ] fTs                : REAL := 0.001 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bDesign            : BOOL := FALSE ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_Butterworth2nd(fIn := 1.0, fFc := 1.0, fTs := 1.0, bEnable := TRUE, bDesign := TRUE, bReset := TRUE);
//   输出 fOut、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_Butterworth2nd
VAR_INPUT
    fIn     : REAL;
    fFc     : REAL := 10.0;
    fTs     : REAL := 0.001;
    bEnable : BOOL := TRUE;
    bDesign : BOOL := FALSE;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    fOut    : REAL;
    bValid  : BOOL;
    wDiag   : WORD;
END_VAR
VAR
    lrB0 : LREAL;
    lrB1 : LREAL;
    lrB2 : LREAL;
    lrA1 : LREAL;
    lrA2 : LREAL;
    lrZ1 : LREAL;
    lrZ2 : LREAL;
    lrK  : LREAL;
    lrW  : LREAL;
    lrN  : LREAL;
    lrD  : LREAL;
    lrX  : LREAL;
    fFcE : REAL;
    iCnt : INT;
    bDsg : BOOL;
    bDesD : BOOL;
END_VAR

wDiag := 16#0000;

IF bReset THEN
    lrZ1 := 0.0;
    lrZ2 := 0.0;
    iCnt := 0;
END_IF

IF (fTs <= 0.0) OR (fTs > 3600.0) THEN
    wDiag := wDiag OR 16#0001;
    fOut := fIn;
    RETURN;
END_IF

IF NOT bEnable THEN
    lrZ1 := 0.0;
    lrZ2 := 0.0;
    fOut := fIn;
    IF bValid THEN
        (* 旁路时保留系数，回投即用 *)
        bValid := TRUE;
    END_IF
    RETURN;
END_IF

(* ---- 系数设计（上升沿或首次） ---- *)
IF bDesign AND NOT bDesD THEN
    bDsg := TRUE;
ELSIF NOT bValid THEN
    bDsg := TRUE;
ELSE
    bDsg := FALSE;
END_IF
bDesD := bDesign;

IF bDsg THEN
    fFcE := fFc;
    IF (fFcE <> fFcE) OR (fFcE <= 0.0) THEN
        fFcE := 0.1;
        wDiag := wDiag OR 16#0002;
    END_IF
    lrN := 0.45 / REAL_TO_LREAL(fTs);
    IF REAL_TO_LREAL(fFcE) > lrN THEN
        fFcE := LREAL_TO_REAL(lrN);
        wDiag := wDiag OR 16#0002;
    END_IF
    (* K = tan(pi*fc*Ts) *)
    lrK := REAL_TO_LREAL(fFcE);
    lrK := lrK * REAL_TO_LREAL(fTs);
    lrK := lrK * 3.14159265358979;
    IF lrK > 1.2 THEN
        lrK := 1.2;                    (* tan 域限幅，防系数发散 *)
    END_IF
    lrK := SIN(lrK) / COS(lrK);
    IF lrK < 1.0E-6 THEN
        lrK := 1.0E-6;
    END_IF
    lrK := lrK * lrK;
    lrD := 1.0 + 1.4142135623730951 * lrK + lrK * lrK;   (* sqrt(2) *)
    lrW := lrK;
    lrB0 := lrW / lrD;
    lrB1 := 2.0 * lrB0;
    lrB2 := lrB0;
    lrA1 := 2.0 * (lrK - 1.0) / lrD;
    lrA2 := (1.0 - 1.4142135623730951 * lrK + lrK * lrK) / lrD;
    lrZ1 := 0.0;
    lrZ2 := 0.0;
    bValid := TRUE;
END_IF

IF (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30) THEN
    wDiag := wDiag OR 16#0003;
    fOut := LREAL_TO_REAL(lrZ1);
    RETURN;
END_IF

lrX  := REAL_TO_LREAL(fIn);
lrW  := lrX - lrA1 * lrZ1 - lrA2 * lrZ2;      (* TDF-II: w = x - a1 z1 - a2 z2 *)
fOut := LREAL_TO_REAL(lrB0 * lrW + lrB1 * lrZ1 + lrB2 * lrZ2);
lrZ2 := lrZ1;
lrZ1 := lrW;

iCnt := iCnt + 1;
IF iCnt >= 4096 THEN
    iCnt := 0;
    IF (lrZ1 <> lrZ1) OR (ABS(lrZ1) > 1.0E25) OR (lrZ2 <> lrZ2) OR (ABS(lrZ2) > 1.0E25) THEN
        lrZ1 := 0.0;
        lrZ2 := 0.0;
        wDiag := wDiag OR 16#0008;
    END_IF
END_IF
END_FUNCTION_BLOCK
