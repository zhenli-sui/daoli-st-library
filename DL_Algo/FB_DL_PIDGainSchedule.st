(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PIDGainSchedule
 * 类型 (Type)           : FB（增益调度 PI · 折线插值调度）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述
 *                         （分段线性增益调度 + 位置式 PI + 条件积分抗饱和，
 *                          见过程控制与自适应控制教科书；未复制任何 C 源码行）
 * 装配说明 (Assembly)   : 单 POU 自包含，仅依赖 IEC 标准运算
 * 适配范围 (Scope)      : 负荷/流量/温度大范围变化下增益需随之调整的回调
 *                         （锅炉负荷段、换热器大温差段、风机风量段）
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : 直接可用（无平台依赖）
 *   TwinCAT 3        : 直接可用
 *   汇川 InoProShop  : 直接可用
 * 端口语义 (Interface)  :
 *   fSched 调度变量（如负荷 %）；afSched[0..iPoints-1] 严格递增断点
 *   afKp/afTi 对应断点上的比例/积分时间；iPoints 断点数 1..8
 *   fSp/fPv 给定与反馈；fTs 采样周期；fOutMin/Max 输出限幅
 *   fKpAct/fTiAct 本拍实际生效参数（供监视）；fOut 输出；bSat 限幅中
 *   wDiag 位: 16#0001 Ts 非法 16#0002 断点非法(非递增) 16#0004 限幅倒置 16#0008 反馈非有限
 * 设计约束 (Design)     :
 *   ① 断点外按端点值外推钳位（不外插），避免极端负荷下参数爆炸
 *   ② 参数切换按拍连续插值，不产生阶跃跳变；积分项不清零（无扰）
 *   ③ 抗饱和：输出饱和且误差同向时冻结积分
 *   ④ Ti<=0 退化为纯比例
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R116
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fSp                : REAL ｜ 原文无注
// [IN   ] fPv                : REAL ｜ 原文无注
// [IN   ] fSched             : REAL ｜ 原文无注
// [IN   ] fTs                : REAL := 0.1 ｜ 原文无注
// [IN   ] iPoints            : INT := 3 ｜ 原文无注
// [IN   ] afSched            : ARRAY[0..7] OF REAL ｜ 原文无注
// [IN   ] afKp               : ARRAY[0..7] OF REAL ｜ 原文无注
// [IN   ] afTi               : ARRAY[0..7] OF REAL ｜ 原文无注
// [IN   ] fOutMin            : REAL := 0.0 ｜ 原文无注
// [IN   ] fOutMax            : REAL := 100.0 ｜ 原文无注
// [IN   ] bEnable            : BOOL := TRUE ｜ 原文无注
// [IN   ] bManual            : BOOL ｜ 原文无注
// [IN   ] fManOut            : REAL ｜ 原文无注
// [IN   ] bReset             : BOOL ｜ 原文无注
// [OUT  ] fKpAct             : REAL ｜ 原文无注
// [OUT  ] fTiAct             : REAL ｜ 原文无注
// [OUT  ] fOut               : REAL ｜ 原文无注
// [OUT  ] fErr               : REAL ｜ 原文无注
// [OUT  ] bSat               : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// [OUT  ] wDiag              : WORD ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_PIDGainSchedule(fSp := 1.0, fPv := 1.0, fSched := 1.0, fTs := 1.0, iPoints := 1, afSched := aRef);
//   输出 fKpAct、fTiAct、fOut、fErr、bSat、bValid、wDiag 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_PIDGainSchedule
VAR_INPUT
    fSp     : REAL;
    fPv     : REAL;
    fSched  : REAL;
    fTs     : REAL := 0.1;
    iPoints : INT := 3;
    afSched : ARRAY[0..7] OF REAL;
    afKp    : ARRAY[0..7] OF REAL;
    afTi    : ARRAY[0..7] OF REAL;
    fOutMin : REAL := 0.0;
    fOutMax : REAL := 100.0;
    bEnable : BOOL := TRUE;
    bManual : BOOL;
    fManOut : REAL;
    bReset  : BOOL;
END_VAR
VAR_OUTPUT
    fKpAct : REAL;
    fTiAct : REAL;
    fOut   : REAL;
    fErr   : REAL;
    bSat   : BOOL;
    bValid : BOOL;
    wDiag  : WORD;
END_VAR
VAR
    _fInt  : REAL;
    _fP    : REAL;
    _fCand : REAL;
    _bInit : BOOL;
    _bOk   : BOOL;
    _i     : INT;
    _fW    : REAL;
    _fTmp  : REAL;
    _bMono : BOOL;
END_VAR

wDiag  := 16#0000;
bSat   := FALSE;
bValid := FALSE;
_bOk   := TRUE;

IF (fTs <= 0.0) OR (fTs <> fTs) THEN
    wDiag := wDiag OR 16#0001;
    _bOk := FALSE;
END_IF
IF (fOutMax <= fOutMin) THEN
    wDiag := wDiag OR 16#0004;
    _bOk := FALSE;
END_IF
IF (fSp <> fSp) OR (fPv <> fPv) OR (fSched <> fSched) THEN
    wDiag := wDiag OR 16#0008;
    _bOk := FALSE;
END_IF
IF (iPoints < 1) OR (iPoints > 8) THEN
    wDiag := wDiag OR 16#0002;
    _bOk := FALSE;
END_IF

(* 断点单调性校验 *)
IF _bOk AND (iPoints >= 2) THEN
    _bMono := TRUE;
    FOR _i := 1 TO iPoints - 1 DO
        IF afSched[_i] <= afSched[_i - 1] THEN
            _bMono := FALSE;
        END_IF
    END_FOR
    IF NOT _bMono THEN
        wDiag := wDiag OR 16#0002;
        _bOk := FALSE;
    END_IF
END_IF

IF bReset THEN
    _bInit := FALSE;
END_IF

(* 参数调度：分段线性插值 *)
IF _bOk THEN
    IF iPoints = 1 THEN
        fKpAct := afKp[0];
        fTiAct := afTi[0];
    ELSIF fSched <= afSched[0] THEN
        fKpAct := afKp[0];
        fTiAct := afTi[0];
    ELSIF fSched >= afSched[iPoints - 1] THEN
        fKpAct := afKp[iPoints - 1];
        fTiAct := afTi[iPoints - 1];
    ELSE
        _i := 0;
        FOR _i := 0 TO iPoints - 2 DO
            (* 取不到则沿用最后一段，由上面两端钳位保证不会发生 *)
            IF (fSched >= afSched[_i]) AND (fSched < afSched[_i + 1]) THEN
                _fTmp := afSched[_i + 1] - afSched[_i];
                IF _fTmp > 0.0 THEN
                    _fW := (fSched - afSched[_i]) / _fTmp;
                ELSE
                    _fW := 0.0;
                END_IF
                fKpAct := afKp[_i] + _fW * (afKp[_i + 1] - afKp[_i]);
                fTiAct := afTi[_i] + _fW * (afTi[_i + 1] - afTi[_i]);
            END_IF
        END_FOR
    END_IF
END_IF

IF _bOk AND bManual THEN
    _fTmp := fManOut;
    IF _fTmp < fOutMin THEN
        _fTmp := fOutMin;
    END_IF
    IF _fTmp > fOutMax THEN
        _fTmp := fOutMax;
    END_IF
    fOut := _fTmp;
    _fInt := fOut;
    _bInit := TRUE;
    bValid := TRUE;
    _bOk := FALSE;
END_IF

IF _bOk THEN
    IF NOT _bInit THEN
        _fInt := fPv;
        _bInit := TRUE;
    END_IF

    fErr := fSp - fPv;
    _fP := fKpAct * fErr;
    _fCand := _fP + _fInt;

    IF _fCand > fOutMax THEN
        fOut := fOutMax;
        bSat := TRUE;
        IF (fErr < 0.0) AND (fTiAct > 0.0) THEN
            _fInt := _fInt + (fKpAct * fErr * fTs) / fTiAct;
        END_IF
    ELSIF _fCand < fOutMin THEN
        fOut := fOutMin;
        bSat := TRUE;
        IF (fErr > 0.0) AND (fTiAct > 0.0) THEN
            _fInt := _fInt + (fKpAct * fErr * fTs) / fTiAct;
        END_IF
    ELSE
        fOut := _fCand;
        IF fTiAct > 0.0 THEN
            _fInt := _fInt + (fKpAct * fErr * fTs) / fTiAct;
        END_IF
    END_IF

    IF fOut > fOutMax THEN
        fOut := fOutMax;
    END_IF
    IF fOut < fOutMin THEN
        fOut := fOutMin;
    END_IF
    bValid := TRUE;
END_IF

END_FUNCTION_BLOCK
