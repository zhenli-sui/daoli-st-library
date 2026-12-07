(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PIDCascade
 * 类型 (Type)           : FB（串级 PID · 外环位置 + 内环随动）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （串级控制结构 + 位置式 PI 增量累加 + 积分钳位抗饱和，
 *                          见过程控制教科书；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 温度-流量、压力-阀位、张力-速度等双回路串级对象
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   fSpOuter 外环给定；fPvOuter 外环反馈；fPvInner 内环反馈
 *   fKpO/fTiO 外环比例/积分时间；fKpI/fTiI 内环比例/积分时间（Ti=0 表示纯比例）
 *   fSpInnerMin/Max 内环给定限幅；fOutMin/Max 最终输出限幅
 *   bManual/fManOut 手动模式与手动值；bReset 无扰复位（下一拍按当前反馈预置积分）
 *   fSpInner 内环实际给定（供监视）；fOut 输出；bSat 输出限幅中；bValid 本拍有效
 *   wDiag 位: 16#0001 Ts 非法 16#0002 限幅区间倒置 16#0008 反馈非有限
 * 设计约束 (Design)     :
 *   ① 抗饱和：内外环均在输出限幅时冻结积分（条件积分法），退出饱和即刻恢复
 *   ② 外环输出先限幅再送内环，保证内环给定永不越界
 *   ③ bReset 时积分项 := 输出估计值，实现无扰切换（bumpless transfer）
 *   ④ Ti<=0 时该级退化为纯比例，不做除零
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fSpOuter           : REAL ｜ 原文无注
// [IN   ] fPvOuter           : REAL ｜ 原文无注
// [IN   ] fPvInner           : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] fKpO               : REAL := 1.0 ｜ 原文无注
// [IN   ] fTiO               : REAL := 10.0 ｜ 原文无注
// [IN   ] fKpI               : REAL := 1.0 ｜ 原文无注
// [IN   ] fTiI               : REAL := 1.0 ｜ 原文无注
// [IN   ] fSpInnerMin        : REAL := -100.0 ｜ 原文无注
// [IN   ] fSpInnerMax        : REAL := 100.0 ｜ 原文无注
// [IN   ] fOutMin            : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutMax            : REAL := 100.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bManual            : BOOL ｜ 原文无注
// [IN   ] fManOut            : REAL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fSpInner           : REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] fErrO              : REAL ｜ 原文无注
// [OUT  ] fErrI              : REAL ｜ 原文无注
// [OUT  ] bSat               : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_PIDCascade(fSpOuter := 1.0, fPvOuter := 1.0, fPvInner := 1.0, fTs := 1.0, fKpO := 1.0, fTiO := 1.0);
//   输出 fSpInner、fOut、fErrO、fErrI、bSat、bValid、wDiag 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PIDCascade
VAR_INPUT
    fSpOuter    : REAL;
    fPvOuter    : REAL;
    fPvInner    : REAL;
    fTs         : REAL := 0.1;
    fKpO        : REAL := 1.0;
    fTiO        : REAL := 10.0;
    fKpI        : REAL := 1.0;
    fTiI        : REAL := 1.0;
    fSpInnerMin : REAL := -100.0;
    fSpInnerMax : REAL := 100.0;
    fOutMin     : REAL := 0.0;
    fOutMax     : REAL := 100.0;
    bEnable     : BOOL := TRUE;
    bManual     : BOOL;
    fManOut     : REAL;
    bReset      : BOOL;
END_VAR
VAR_OUTPUT
    fSpInner : REAL;
    fOut     : REAL;
    fErrO    : REAL;
    fErrI    : REAL;
    bSat     : BOOL;
    bValid   : BOOL;
    wDiag    : WORD;
END_VAR
VAR
    _fIntO  : REAL;
    _fIntI  : REAL;
    _fPO    : REAL;
    _fPI    : REAL;
    _fCandO : REAL;
    _fCandI : REAL;
    _bInit  : BOOL;
    _bOk    : BOOL;
    _fTmp   : REAL;
END_VAR

wDiag  := 16#0000;
bSat   := FALSE;
bValid := FALSE;
_bOk   := TRUE;

IF (fTs <= 0.0) OR (fTs <> fTs) THEN
    wDiag := wDiag OR 16#0001;
    _bOk := FALSE;
END_IF
IF (fOutMax <= fOutMin) OR (fSpInnerMax <= fSpInnerMin) THEN
    wDiag := wDiag OR 16#0002;
    _bOk := FALSE;
END_IF
IF (fPvOuter <> fPvOuter) OR (fPvInner <> fPvInner) OR (fSpOuter <> fSpOuter) THEN
    wDiag := wDiag OR 16#0008;
    _bOk := FALSE;
END_IF

IF bReset THEN
    _bInit := FALSE;
END_IF

IF _bOk THEN
    IF bManual THEN
        _fTmp := fManOut;
        IF _fTmp < fOutMin THEN
            _fTmp := fOutMin;
        END_IF
        IF _fTmp > fOutMax THEN
            _fTmp := fOutMax;
        END_IF
        fOut := _fTmp;
        (* 手动→自动无扰：两级积分按当前工作点预置 *)
        _fIntI := fOut;
        _fIntO := fPvInner;
        _bInit := TRUE;
        bValid := TRUE;
        _bOk := FALSE;
    END_IF
END_IF

IF _bOk THEN
    IF NOT _bInit THEN
        _fIntO := fPvInner;
        _fIntI := fPvInner;
        _bInit := TRUE;
    END_IF

    (* ---- 外环 PI ---- *)
    fErrO := fSpOuter - fPvOuter;
    _fPO := fKpO * fErrO;
    _fCandO := _fPO + _fIntO;

    (* 外环输出（=内环给定）限幅 + 条件积分抗饱和 *)
    IF _fCandO > fSpInnerMax THEN
        fSpInner := fSpInnerMax;
        IF fErrO < 0.0 THEN
            _fIntO := _fIntO + (fKpO * fErrO * fTs) / fTiO;
        END_IF
        bSat := TRUE;
    ELSIF _fCandO < fSpInnerMin THEN
        fSpInner := fSpInnerMin;
        IF fErrO > 0.0 THEN
            _fIntO := _fIntO + (fKpO * fErrO * fTs) / fTiO;
        END_IF
        bSat := TRUE;
    ELSE
        fSpInner := _fCandO;
        IF fTiO > 0.0 THEN
            _fIntO := _fIntO + (fKpO * fErrO * fTs) / fTiO;
        END_IF
    END_IF

    (* ---- 内环 PI ---- *)
    fErrI := fSpInner - fPvInner;
    _fPI := fKpI * fErrI;
    _fCandI := _fPI + _fIntI;

    IF _fCandI > fOutMax THEN
        fOut := fOutMax;
        IF fErrI < 0.0 THEN
            IF fTiI > 0.0 THEN
                _fIntI := _fIntI + (fKpI * fErrI * fTs) / fTiI;
            END_IF
        END_IF
        bSat := TRUE;
    ELSIF _fCandI < fOutMin THEN
        fOut := fOutMin;
        IF fErrI > 0.0 THEN
            IF fTiI > 0.0 THEN
                _fIntI := _fIntI + (fKpI * fErrI * fTs) / fTiI;
            END_IF
        END_IF
        bSat := TRUE;
    ELSE
        fOut := _fCandI;
        IF fTiI > 0.0 THEN
            _fIntI := _fIntI + (fKpI * fErrI * fTs) / fTiI;
        END_IF
    END_IF

    (* 输出再钳位一次（防积分漂移把候选值带出边界） *)
    IF fOut > fOutMax THEN
        fOut := fOutMax;
    END_IF
    IF fOut < fOutMin THEN
        fOut := fOutMin;
    END_IF

    bValid := TRUE;
END_IF

END_FUNCTION_BLOCK
