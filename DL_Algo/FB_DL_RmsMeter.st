(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RmsMeter
 * 类型 (Type)           : FB（滑动窗口有效值，O(1) 递推 + 周期性全窗重算）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （RMS 定义 sqrt(1/N·sum x^2) 与滑动窗口平方和递推，
 *                          电工测量公开语义；未复制任何源码行）
 * 适配范围 (Scope)      : 电流/电压有效值、振动能量评估、功率波动监视
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用（SQRT）
 * 端口语义 (Interface)  :
 *   fIn        采样值；nWin 窗口长度 1..64（越界钳位并置位）
 *   fTs        采样周期 s（仅用于诊断，不参与运算）
 *   fRms       有效值；fMean 窗口直流分量（同窗）
 *   bReset     清窗重来
 *   wDiag : 16#0001 窗口长度越界（已钳位） 16#0003 输入非有限（跳过该样本）
 * 设计约束 (Design)    :
 *   ① 平方和递推：s2 += x^2 - oldest^2，环形缓冲，O(1)
 *   ② 每 nWin 次采样做一次全窗重算，抵消浮点累加漂移（关键：长时运行不发散）
 *   ③ 窗口未满时按已填充数求均方，不把空槽当 0，避免启动段读数虚低
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] nWin               : INT := 16 ｜ 原文无注
// [IN   ] fTs                : REAL := 1.0 ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fRms               : REAL ｜ 原文无注
// [OUT  ] fMean              : REAL ｜ 原文无注
// [OUT  ] bFull              : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_RmsMeter(fIn := 1.0, nWin := 1, fTs := 1.0, bReset := TRUE);
//   输出 fRms、fMean、bFull、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_RmsMeter
VAR_INPUT
    fIn    : REAL;
    nWin   : INT := 16;
    fTs    : REAL := 1.0;
    bReset : BOOL;
END_VAR
VAR_OUTPUT
    fRms   : REAL;
    fMean  : REAL;
    bFull  : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    afBuf  : ARRAY[0..63] OF REAL;
    nN     : INT;
    iHead  : INT;
    iCnt   : INT;
    iRec   : INT;
    lrS2   : LREAL;
    lrS1   : LREAL;
    lrOld  : LREAL;
    fOld   : REAL;
    bBad   : BOOL;
    i      : INT;
END_VAR

wDiag := 16#0000;

IF bReset THEN
    FOR i := 0 TO 63 DO
        afBuf[i] := 0.0;
    END_FOR
    iHead := 0;
    iCnt  := 0;
    lrS2  := 0.0;
    lrS1  := 0.0;
    fRms  := 0.0;
    fMean := 0.0;
    bFull := FALSE;
    iRec  := 0;
END_IF

nN := nWin;
IF nN < 1 THEN
    nN := 1;
    wDiag := wDiag OR 16#0001;
ELSIF nN > 64 THEN
    nN := 64;
    wDiag := wDiag OR 16#0001;
END_IF

bBad := (fIn <> fIn) OR (fIn > 1.0E30) OR (fIn < -1.0E30);
IF bBad THEN
    wDiag := wDiag OR 16#0003;
ELSE
    IF iCnt >= nN THEN
        fOld := afBuf[iHead];
        lrOld := REAL_TO_LREAL(fOld);
        lrS2 := lrS2 - lrOld * lrOld;
        lrS1 := lrS1 - lrOld;
        iCnt := iCnt - 1;
    END_IF
    afBuf[iHead] := fIn;
    iHead := iHead + 1;
    IF iHead >= nN THEN
        iHead := 0;
    END_IF
    lrS1 := lrS1 + REAL_TO_LREAL(fIn);
    lrS2 := lrS2 + REAL_TO_LREAL(fIn) * REAL_TO_LREAL(fIn);
    iCnt := iCnt + 1;
    iRec := iRec + 1;
END_IF

IF iRec >= nN THEN
    (* 全窗重算，消漂移 *)
    lrS1 := 0.0;
    lrS2 := 0.0;
    FOR i := 0 TO nN - 1 DO
        lrS1 := lrS1 + REAL_TO_LREAL(afBuf[i]);
        lrS2 := lrS2 + REAL_TO_LREAL(afBuf[i]) * REAL_TO_LREAL(afBuf[i]);
    END_FOR
    iRec := 0;
END_IF

IF lrS2 < 0.0 THEN
    lrS2 := 0.0;
END_IF

IF iCnt > 0 THEN
    fMean := LREAL_TO_REAL(lrS1 / INT_TO_LREAL(iCnt));
    fRms  := LREAL_TO_REAL(SQRT(lrS2 / INT_TO_LREAL(iCnt)));
ELSE
    fMean := 0.0;
    fRms  := 0.0;
END_IF

bFull := iCnt >= nN;
END_FUNCTION_BLOCK
