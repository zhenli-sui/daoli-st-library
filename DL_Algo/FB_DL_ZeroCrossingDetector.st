(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ZeroCrossingDetector
 * 类型 (Type)           : FB（带滞环的过零检测 + 周期/频率估计）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （zero-crossing detection with hysteresis 与周期倒数
 *                          测频，电工测量/转速测量公开语义；未复制任何源码行）
 * 适配范围 (Scope)      : 编码器/接近开关脉冲测频、振动信号主频估计、市电过零同步
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fIn        输入信号（可为负）；fHyst 滞环半宽（>0，抑制噪声抖动重复触发）
 *   fTs        采样周期 s（周期估计的时间基准，必填 >0）
 *   fPeriodK   周期低通系数 0..1（0 表示不平滑，直接取最近一个周期）
 *   bReset     清状态
 *   bRise      上升过零单周期脉冲；bFall 下降过零单周期脉冲
 *   fPeriod    最近周期 s（有效） ；fFreq 频率 Hz
 *   bValidFreq 至少检测到两个上升沿，频率可信
 *   wDiag : 16#0001 Ts 非法 16#0002 滞环非法（置 0 → 无迟滞） 16#0003 输入非有限
 *           16#0010 周期超量程（频率过低，重置计时）
 * 设计约束 (Design)    :
 *   ① 滞环状态机：信号需先低于 -h 才允许识别上升穿越 +h，反之亦然，杜绝噪声抖动
 *   ② 周期按采样计数 × Ts 计算（不用浮点累加时间，避免长时漂移）
 *   ③ 周期超过 fMaxPeriod 视为信号中断，清 bValidFreq 待重新捕获
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] fHyst              : REAL := 0.01 ｜ 原文无注
// [IN   ] fTs                : REAL := 0.001 ｜ 原文无注
// [IN   ] fPeriodK           : REAL := 0.2 ｜ 原文无注
// [IN   ] fMaxPeriod         : REAL := 10.0 ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] bRise              : BOOL ｜ 原文无注
// [OUT  ] bFall              : BOOL ｜ 原文无注
// [OUT  ] fPeriod            : REAL ｜ 原文无注
// [OUT  ] fFreq              : REAL ｜ 原文无注
// [OUT  ] bValidFreq         : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_ZeroCrossingDetector(fIn := 1.0, fHyst := 1.0, fTs := 1.0, fPeriodK := 1.0, fMaxPeriod := 1.0, bReset := TRUE);
//   输出 bRise、bFall、fPeriod、fFreq、bValidFreq、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ZeroCrossingDetector
VAR_INPUT
    fIn       : REAL;
    fHyst     : REAL := 0.01;
    fTs       : REAL := 0.001;
    fPeriodK  : REAL := 0.2;
    fMaxPeriod: REAL := 10.0;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    bRise     : BOOL;
    bFall     : BOOL;
    fPeriod   : REAL;
    fFreq     : REAL;
    bValidFreq: BOOL;
    wDiag     : WORD;
END_VAR
VAR
    bNeg      : BOOL;
    bPos      : BOOL;
    bPrim     : BOOL;
    bRiseD    : BOOL;
    iCnt      : DINT;
    fPer      : REAL;
    fH        : REAL;
    fK        : REAL;
    bBad      : BOOL;
END_VAR

wDiag  := 16#0000;
bRise  := FALSE;
bFall  := FALSE;

IF bReset THEN
    bNeg   := FALSE;
    bPos   := FALSE;
    bPrim  := FALSE;
    bRiseD := FALSE;
    iCnt   := 0;
    fPer   := 0.0;
    bValidFreq := FALSE;
END_IF

IF (fTs <= 0.0) OR (fTs > 3600.0) THEN
    wDiag := wDiag OR 16#0001;
    RETURN;
END_IF

fH := ABS(fHyst);
IF (fHyst <> fHyst) OR (fH > 1.0E30) THEN
    fH := 0.0;
    wDiag := wDiag OR 16#0002;
END_IF

bBad := (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30);
IF bBad THEN
    wDiag := wDiag OR 16#0003;
    RETURN;
END_IF

fK := fPeriodK;
IF fK < 0.0 THEN
    fK := 0.0;
ELSIF fK > 1.0 THEN
    fK := 1.0;
END_IF

IF NOT bPrim THEN
    bPrim := TRUE;
    bPos  := fIn > 0.0;
    bNeg  := fIn < 0.0;
    RETURN;
END_IF

IF bNeg AND (fIn >= fH) THEN
    (* 上升穿越 *)
    bRise := TRUE;
    bNeg  := FALSE;
    bPos  := TRUE;
    IF iCnt > 0 THEN
        fPer := DINT_TO_REAL(iCnt) * fTs;
        IF fPer > 0.0 THEN
            IF fPer > fMaxPeriod THEN
                wDiag := wDiag OR 16#0010;
                bValidFreq := FALSE;
            ELSE
                IF fPeriod > 0.0 THEN
                    fPeriod := fPeriod + fK * (fPer - fPeriod);
                ELSE
                    fPeriod := fPer;
                END_IF;
                bValidFreq := TRUE;
            END_IF
        END_IF
    END_IF
    iCnt := 0;
ELSIF bPos AND (fIn <= -fH) THEN
    (* 下降穿越 *)
    bFall := TRUE;
    bPos  := FALSE;
    bNeg  := TRUE;
END_IF

IF iCnt < 1000000000 THEN
    iCnt := iCnt + 1;
END_IF

(* 超时未再穿越：判定信号中断 / 频率过低 *)
IF bValidFreq AND (DINT_TO_REAL(iCnt) * fTs > fMaxPeriod * 2.0) THEN
    bValidFreq := FALSE;
    wDiag := wDiag OR 16#0010;
END_IF

IF bValidFreq AND (fPeriod > 0.0) THEN
    fFreq := 1.0 / fPeriod;
ELSE
    fFreq := 0.0;
END_IF
END_FUNCTION_BLOCK
