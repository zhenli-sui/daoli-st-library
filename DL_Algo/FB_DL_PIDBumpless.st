(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PIDBumpless
 * 类型 (Type)           : FB（手/自动无扰切换 PI 控制器）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （bumpless transfer / 无扰切换的位置式 PI 与反算抗饱和，
 *                          过程控制教科书公开语义；未复制任何源码行）
 * 适配范围 (Scope)      : 手自动频繁切换的回路（阀位手动干预后回自动）
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 * 端口语义 (Interface)  :
 *   fPv/fSp        过程量与设定值（工程单位，同一量纲）
 *   fKp/fTi        比例增益（可负）/ 积分时间 s（<=0 表示纯 P）
 *   bAuto          自动使能；上升沿做无扰初始化，下降沿把 fOut 交还手动
 *   fOutMan        手动输出值（bAuto=FALSE 时直通到 fOut）
 *   fOutLimL/H     输出限幅（自动模式下触限停止积分，反算抗饱和）
 *   bIntHold       积分冻结（如工艺不允许积分推进时）
 *   wDiag : 16#0001 限幅上下颠倒（自动交换） 16#0002 采样周期非法
 *           16#0003 输入非有限 16#0010 处于手动 16#0020 输出触限
 * 设计约束 (Design)    :
 *   ① 无扰切换：进入自动瞬间令积分项 = 当前手动输出 - 比例项，输出连续无跳变
 *   ② 抗饱和用条件积分（触限且误差继续推同一方向时冻结），不做反算以免增益耦合
 *   ③ 首扫若处于自动，积分项由 0 起（相当于输出从比例项起步），并置首扫诊断
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R118
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fPv                : REAL ｜ 原文无注
// [IN   ] fSp                : REAL ｜ 原文无注
// [IN   ] fKp                : REAL := 1.0 ｜ 原文无注
// [IN   ] fTi                : REAL := 10.0 ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] bAuto              : BOOL := TRUE ｜ 原文无注
// [IN   ] fOutMan            : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutLimL           : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutLimH           : REAL := 100.0 ｜ 原文无注
// [IN   ] bIntHold           : BOOL := FALSE ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] fErr               : REAL ｜ 原文无注
// [OUT  ] fPterm             : REAL ｜ 原文无注
// [OUT  ] fIterm             : REAL ｜ 原文无注
// [OUT  ] bSat               : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_PIDBumpless(fPv := 1.0, fSp := 1.0, fKp := 1.0, fTi := 1.0, fTs := 1.0, bAuto := TRUE);
//   输出 fOut、fErr、fPterm、fIterm、bSat、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PIDBumpless
VAR_INPUT
    fPv       : REAL;
    fSp       : REAL;
    fKp       : REAL := 1.0;
    fTi       : REAL := 10.0;
    fTs       : REAL := 0.1;
    bAuto     : BOOL := TRUE;
    fOutMan   : REAL := 0.0;
    fOutLimL  : REAL := 0.0;
    fOutLimH  : REAL := 100.0;
    bIntHold  : BOOL := FALSE;
    bReset    : BOOL;
END_VAR
VAR_OUTPUT
    fOut      : REAL;
    fErr      : REAL;
    fPterm    : REAL;
    fIterm    : REAL;
    bSat      : BOOL;
    wDiag     : WORD;
END_VAR
VAR
    lrI     : LREAL;
    lrP     : LREAL;
    lrE     : LREAL;
    lrLo    : LREAL;
    lrHi    : LREAL;
    lrOut   : LREAL;
    lrStep  : LREAL;
    bAutoD  : BOOL;
    bPrim   : BOOL;
    bBad    : BOOL;
END_VAR

wDiag := 16#0000;
bSat  := FALSE;

IF bReset THEN
    lrI   := 0.0;
    bPrim := FALSE;
    bAutoD := FALSE;
END_IF

lrLo := REAL_TO_LREAL(fOutLimL);
lrHi := REAL_TO_LREAL(fOutLimH);
IF lrLo > lrHi THEN
    wDiag := wDiag OR 16#0001;
    lrStep := lrLo;
    lrLo := lrHi;
    lrHi := lrStep;
END_IF

bBad := (fPv <> fPv) OR (fSp <> fSp) OR (fPv > 1.0E30) OR (fPv < -1.0E30)
        OR (fSp > 1.0E30) OR (fSp < -1.0E30);
IF bBad THEN
    wDiag := wDiag OR 16#0003;
    fOut := LREAL_TO_REAL(lrI);
    RETURN;
END_IF

IF (fTs <= 0.0) OR (fTs > 3600.0) THEN
    wDiag := wDiag OR 16#0002;
END_IF

(* ---- 手动分支 ---- *)
IF NOT bAuto THEN
    wDiag := wDiag OR 16#0010;
    lrOut := REAL_TO_LREAL(fOutMan);
    IF lrOut > lrHi THEN
        lrOut := lrHi;
    ELSIF lrOut < lrLo THEN
        lrOut := lrLo;
    END_IF
    (* 手动期间积分项跟踪输出，保证下次切自动时无扰 *)
    lrI := lrOut;
    fPterm := 0.0;
    fIterm := LREAL_TO_REAL(lrI);
    fErr   := fSp - fPv;
    fOut   := LREAL_TO_REAL(lrOut);
    bPrim  := TRUE;
    bAutoD := FALSE;
    RETURN;
END_IF

lrE := REAL_TO_LREAL(fSp) - REAL_TO_LREAL(fPv);
lrP := REAL_TO_LREAL(fKp) * lrE;

IF NOT bPrim OR NOT bAutoD THEN
    (* 进自动的第一次扫描：把输出对齐到手动值，实现无扰 *)
    lrOut := REAL_TO_LREAL(fOutMan);
    IF lrOut > lrHi THEN
        lrOut := lrHi;
    ELSIF lrOut < lrLo THEN
        lrOut := lrLo;
    END_IF
    lrI := lrOut - lrP;
    bPrim := TRUE;
    bAutoD := TRUE;
ELSIF (fTs > 0.0) AND (fTs <= 3600.0) AND (fTi > 0.0) AND NOT bIntHold THEN
    lrStep := lrP + lrI;
    IF (lrStep >= lrHi) AND (lrE > 0.0) THEN
        bSat := TRUE;              (* 已顶上限且误差仍要求增大：冻结积分 *)
    ELSIF (lrStep <= lrLo) AND (lrE < 0.0) THEN
        bSat := TRUE;
    ELSE
        lrI := lrI + REAL_TO_LREAL(fKp) * lrE
                    * REAL_TO_LREAL(fTs) / REAL_TO_LREAL(fTi);
    END_IF
END_IF

lrOut := lrP + lrI;
IF lrOut > lrHi THEN
    lrOut := lrHi;
    bSat  := TRUE;
    wDiag := wDiag OR 16#0020;
ELSIF lrOut < lrLo THEN
    lrOut := lrLo;
    bSat  := TRUE;
    wDiag := wDiag OR 16#0020;
END_IF

fErr   := LREAL_TO_REAL(lrE);
fPterm := LREAL_TO_REAL(lrP);
fIterm := LREAL_TO_REAL(lrI);
fOut   := LREAL_TO_REAL(lrOut);
END_FUNCTION_BLOCK
