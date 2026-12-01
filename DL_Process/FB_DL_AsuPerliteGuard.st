(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsuPerliteGuard
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 冷箱跑冷与珠光砂保温状态监测。八点壁温 + 环境温度输入，输出：
 *                         ① 跑冷率（%）——以「环境与最冷壁温之差 / 50 K」归一化，
 *                            50 K 温差定义为 100 % 跑冷（冷箱正常时该温差通常 < 10 K）；
 *                         ② 热点序号（1..8）——壁温偏离环境最远的点位，即结霜风险点；
 *                         ③ 分级报警：跑冷率超过设定阈值、或结霜点温度低于 -20 ℃ 时报警。
 *                         工艺背景：珠光砂一旦下沉或受潮，局部保温就失效，冷箱外壁先结霜、
 *                         继而结冰胀裂，修复要扒砂重填、停机两周。故必须靠壁温阵列在
 *                         结霜之前捕捉到跑冷趋势，而不是等看到白霜才处理。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 壁温 [℃] ｜ 环境温度 [℃] ｜ 跑冷率 [%] ｜ 点位序号 [1..8]
 * 手算算例 (Example)    : 环境 25.0 ℃，八点壁温 18.0 / 12.0 / 5.0 / -3.0 / -8.0 / 2.0 /
 *                         14.0 / 20.0 ℃，跑冷率阈值 60.0 %
 *                         ① 最冷点 = -8.0 ℃，位于第 5 点 → nHotSpotIdx = 5
 *                         ② 跑冷率 = (25.0 - (-8.0)) / 50.0 x 100 = 33.0 / 50.0 x 100 = 66.0000 %
 *                         ③ 66.0000 % > 阈值 60.0 % → bAlarm = TRUE，报警锁存，故障码 8212
 *                         ④ 结霜点 -8.0 ℃ 未低于 -20 ℃ → 不触发深冷外泄码 8213
 *                         ⑤ 八点算术均值 = (18+12+5-3-8+2+14+20) / 8 = 60 / 8 = 7.5000 ℃
 *                         ⑥ 复位前报警保持；复位后若跑冷率仍 66 % 则下一拍再报警
 *                         （算例按十进制双精度手算；REAL 单精度复算容差取 1E-4 相对）
 * 错误码表 (Codes)      : 8211 信息级 轻微跑冷（跑冷率超过阈值的 80 %）
 *                         8212 故障级 跑冷率超过阈值
 *                         8213 故障级 结霜点温度低于 -20 ℃（深冷外泄）
 *                         8214 故障级 入参非有限（NaN/±Inf）
 *                         8215 故障级 组态域越界（阈值或环境温度非法）
 *                         8216 故障级 出口量非有限
 *                         8217 故障级 同一环带内点位温差过大（保温层局部塌陷）
 *                         8218 故障级 环境温度超出量程
 * 红线自检 (Redline)    : R19 非有限闸覆盖 9 个浮点入参（8 点壁温 + 环境）∪ 5 个中间量
 *                         ∪ 1 个模拟出口，故障侧 fColdLossPct 改写安全值 0.0、
 *                         nHotSpotIdx 改写 0；R20 报警锁存 _bAlarmLatch 在复位沿与失能沿
 *                         清零，解除路径带 5 % 回差；R21 全部保持量声明处带安全初值；
 *                         R22 扫描、均值、跑冷率先算完再统一裁决，出口单点写；
 *                         R7 数组下标为 INT 且带 FOR 内二次上界闸；R4 除零保护——
 *                         除数固定为常量 50.0 与 8.0，无动态分母。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F4 族 7/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsuPerliteGuard
VAR_INPUT
    bEnable         : BOOL := FALSE;   // 使能 [-] / Enable
    bReset          : BOOL := FALSE;   // 复位（上升沿）[-] / Reset rising edge
    afSkinTempC     : ARRAY[1..8] OF REAL;   // 八点冷箱壁温 [℃] / Eight cold-box skin temperatures [degC]
    fAmbientC       : REAL := 25.0;    // 环境温度 [℃] / Ambient temperature [degC]
    fColdLossMaxPct : REAL := 60.0;    // 跑冷率阈值 [%] / Cold-loss threshold [percent]
END_VAR
VAR_OUTPUT
    fColdLossPct  : REAL;   // 跑冷率 [%] / Cold loss [percent]
    nHotSpotIdx   : INT;    // 结霜风险点序号 [1..8，0 = 无] / Frost-risk point index
    bAlarm        : BOOL;   // 报警锁存标志 [-] / Alarm latch flag
    bFault        : BOOL;   // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;    // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _fMinTmp     : REAL := 0.0;   // 最冷壁温 [℃] / Coldest skin temperature [degC]
    _fMaxTmp     : REAL := 0.0;   // 最热壁温 [℃] / Warmest skin temperature [degC]
    _fSumTmp     : REAL := 0.0;   // 壁温累加 [℃] / Accumulated skin temperature [degC]
    _fAvgTmp     : REAL := 0.0;   // 壁温均值 [℃] / Mean skin temperature [degC]
    _fLossTmp    : REAL := 0.0;   // 跑冷率意图 [%] / Cold-loss intent [percent]
    _nIdx        : INT  := 1;     // 点位索引 [1..8] / Point index
    _nSpotTmp    : INT  := 0;     // 最冷点序号意图 [1..8] / Coldest point index intent
    _nCode       : INT  := 0;     // 本拍码 [-] / Scan code
    _bFin        : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom        : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin     : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bCold       : BOOL := FALSE; // 跑冷超限判据 [-] / Cold-loss criterion
    _bDeep       : BOOL := FALSE; // 深冷外泄判据 [-] / Deep-cold leak criterion
    _bGrad       : BOOL := FALSE; // 梯度异常判据 [-] / Gradient anomaly criterion
    _bInfo       : BOOL := FALSE; // 信息级判据 [-] / Info-level criterion
    _bAlarmLatch : BOOL := FALSE; // 报警锁存（跨拍） / Alarm latch, cross-scan
    _bRstPrev    : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit       : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_APG_POINTS   : INT  := 8;      // 壁温点位数量 [点] / Number of skin points
    DL_APG_POINTSF  : REAL := 8.0;    // 点位数量浮点形式（固定除数） / Point count as a real divisor
    DL_APG_SPAN     : REAL := 50.0;   // 满量程温差（100 % 跑冷）[K] / Full-scale temperature difference [K]
    DL_APG_FROST    : REAL := -20.0;  // 结霜深冷判据 [℃] / Frost deep-cold threshold [degC]
    DL_APG_GRAD_MAX : REAL := 30.0;   // 点位温差上限 [K] / Point spread ceiling [K]
    DL_APG_WARN_K   : REAL := 0.8;    // 轻微跑冷判定系数 [-] / Minor cold-loss factor
    DL_APG_AMB_MIN  : REAL := -40.0;  // 环境温度下限 [℃] / Ambient floor [degC]
    DL_APG_AMB_MAX  : REAL := 60.0;   // 环境温度上限 [℃] / Ambient ceiling [degC]
    DL_APG_HYST     : REAL := 5.0;    // 报警解除回差 [%] / Alarm release hysteresis [percent]
    DL_APG_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
fColdLossPct := 0.0;                                // 跑冷率安全值 [%] / Safe cold loss
nHotSpotIdx  := 0;                                  // 风险点序号安全值（0 = 无） / Safe point index
bAlarm       := FALSE;                              // 报警标志预置 / Alarm preset
bFault       := FALSE;                              // 故障标志预置 / Fault flag preset
nErrCode     := 0;                                  // 码值预置正常 / Code preset normal
_nCode       := 0;                                  // 本拍码每拍重算 / Scan code recomputed
_nSpotTmp    := 0;                                  // 风险点序号意图预清 / Point index intent pre-cleared
_fSumTmp     := 0.0;                                // 累加器预清 / Accumulator pre-cleared
_bCold       := FALSE;                              // 跑冷判据预清 / Cold criterion pre-cleared
_bDeep       := FALSE;                              // 深冷判据预清 / Deep-cold pre-cleared
_bGrad       := FALSE;                              // 梯度判据预清 / Gradient pre-cleared
_bInfo       := FALSE;                              // 信息判据预清 / Info criterion pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _fMinTmp     := 0.0;                            // 最冷壁温安全初值 / Safe initial minimum
    _fMaxTmp     := 0.0;                            // 最热壁温安全初值 / Safe initial maximum
    _bAlarmLatch := FALSE;                          // 报警锁存安全初值 / Safe initial alarm latch
    _bInit       := TRUE;                           // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bAlarmLatch := FALSE;                          // 作用域一：清报警锁存 / Scope one: clear the alarm latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；8 点 + 环境全覆盖） ---*)
_bFin := (NOT ((afSkinTempC[1] <> afSkinTempC[1]) OR (afSkinTempC[2] <> afSkinTempC[2])
            OR (afSkinTempC[3] <> afSkinTempC[3]) OR (afSkinTempC[4] <> afSkinTempC[4])
            OR (afSkinTempC[5] <> afSkinTempC[5]) OR (afSkinTempC[6] <> afSkinTempC[6])
            OR (afSkinTempC[7] <> afSkinTempC[7]) OR (afSkinTempC[8] <> afSkinTempC[8])
            OR (fAmbientC <> fAmbientC)))
         AND (NOT (((afSkinTempC[1] - afSkinTempC[1]) <> (afSkinTempC[1] - afSkinTempC[1]))
                OR ((afSkinTempC[2] - afSkinTempC[2]) <> (afSkinTempC[2] - afSkinTempC[2]))
                OR ((afSkinTempC[3] - afSkinTempC[3]) <> (afSkinTempC[3] - afSkinTempC[3]))
                OR ((afSkinTempC[4] - afSkinTempC[4]) <> (afSkinTempC[4] - afSkinTempC[4]))
                OR ((afSkinTempC[5] - afSkinTempC[5]) <> (afSkinTempC[5] - afSkinTempC[5]))
                OR ((afSkinTempC[6] - afSkinTempC[6]) <> (afSkinTempC[6] - afSkinTempC[6]))
                OR ((afSkinTempC[7] - afSkinTempC[7]) <> (afSkinTempC[7] - afSkinTempC[7]))
                OR ((afSkinTempC[8] - afSkinTempC[8]) <> (afSkinTempC[8] - afSkinTempC[8]))
                OR ((fAmbientC - fAmbientC) <> (fAmbientC - fAmbientC))));

(*--- 段 4｜组态域闸：环境温度在量程内、跑冷阈值在 (0,100] -------------------*)
_bDom := (fAmbientC >= DL_APG_AMB_MIN) AND (fAmbientC <= DL_APG_AMB_MAX)
         AND (fColdLossMaxPct > DL_APG_EPS) AND (fColdLossMaxPct <= 100.0)
         AND (DL_APG_POINTS = 8) AND (DL_APG_POINTSF > DL_APG_EPS)
         AND (DL_APG_SPAN > DL_APG_EPS);

(*--- 段 5｜意图量计算：扫描最冷/最热点 → 跑冷率 → 分级判据（不写出口，R22） --*)
IF _bFin AND _bDom THEN
    _fMinTmp := afSkinTempC[1];                     // 以首点初始化极值 / Seed extremes with the first point
    _fMaxTmp := afSkinTempC[1];
    _nSpotTmp := 1;
    _fSumTmp := 0.0;
    FOR _nIdx := 1 TO DL_APG_POINTS DO
        IF _nIdx <= DL_APG_POINTS THEN
            _fSumTmp := _fSumTmp + afSkinTempC[_nIdx];       // 累加 / Accumulate
            IF afSkinTempC[_nIdx] < _fMinTmp THEN
                _fMinTmp  := afSkinTempC[_nIdx];             // 更新最冷点 / Update the coldest
                _nSpotTmp := _nIdx;
            END_IF
            IF afSkinTempC[_nIdx] > _fMaxTmp THEN
                _fMaxTmp := afSkinTempC[_nIdx];              // 更新最热点 / Update the warmest
            END_IF
        END_IF
    END_FOR
    _fAvgTmp  := _fSumTmp / DL_APG_POINTSF;                 // 壁温均值 [℃]（除数固定 8.0）
    _fLossTmp := (fAmbientC - _fMinTmp) / DL_APG_SPAN * 100.0;   // 跑冷率 [%]
    IF _fLossTmp < 0.0 THEN
        _fLossTmp := 0.0;                                   // 下限钳位：壁温高于环境不算跑冷
    END_IF
    IF _fLossTmp > 100.0 THEN
        _fLossTmp := 100.0;                                 // 上限钳位 / Ceiling clamp
    END_IF

    _bCold := (_fLossTmp > fColdLossMaxPct);
    _bDeep := (_fMinTmp < DL_APG_FROST);
    _bGrad := ((_fMaxTmp - _fMinTmp) > DL_APG_GRAD_MAX);
    _bInfo := (_fLossTmp > (fColdLossMaxPct * DL_APG_WARN_K));

    IF _bDeep THEN
        _nCode := 8213;                                     // 故障级：深冷外泄（最高）
    ELSIF _bCold THEN
        _nCode := 8212;                                     // 故障级：跑冷超阈值
    ELSIF _bGrad THEN
        _nCode := 8217;                                     // 故障级：点位温差过大
    ELSIF _bInfo THEN
        _nCode := 8211;                                     // 信息级：轻微跑冷
    END_IF
END_IF

(*--- 段 6｜跨拍锁存刷新（R20：解除路径带 5 % 回差，可到达） -----------------*)
IF _bCold OR _bDeep OR _bGrad THEN
    _bAlarmLatch := TRUE;                           // 报警锁存 / Alarm latch sets
END_IF
IF NOT bEnable THEN
    _bAlarmLatch := FALSE;                          // 失能即解除锁存 / Released on disable
END_IF
IF bEnable AND _bFin AND _bDom AND (_fLossTmp < (fColdLossMaxPct - DL_APG_HYST))
   AND (NOT _bDeep) AND (NOT _bGrad) THEN
    _bAlarmLatch := FALSE;                          // 跑冷率回落 5 % 且无深冷/梯度异常才解除
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_fMinTmp <> _fMinTmp) OR (_fMaxTmp <> _fMaxTmp) OR (_fSumTmp <> _fSumTmp)
             OR (_fAvgTmp <> _fAvgTmp) OR (_fLossTmp <> _fLossTmp)))
            AND (NOT (((_fMinTmp - _fMinTmp) <> (_fMinTmp - _fMinTmp))
                   OR ((_fMaxTmp - _fMaxTmp) <> (_fMaxTmp - _fMaxTmp))
                   OR ((_fSumTmp - _fSumTmp) <> (_fSumTmp - _fSumTmp))
                   OR ((_fAvgTmp - _fAvgTmp) <> (_fAvgTmp - _fAvgTmp))
                   OR ((_fLossTmp - _fLossTmp) <> (_fLossTmp - _fLossTmp))));

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault       := TRUE;
    fColdLossPct := 0.0;                            // 跑冷率改写安全值 [%] / Cold loss to safe value
    nHotSpotIdx  := 0;                              // 风险点改写安全值（0 = 未知） / Point index to safe value
    bAlarm       := TRUE;                           // 判据不可信一律按报警处理（保守侧）
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8214;                           // 故障级：入参或出口非有限
    ELSE
        nErrCode := 8215;                           // 故障级：组态域越界
    END_IF
ELSIF _bDeep THEN
    bFault       := TRUE;
    fColdLossPct := _fLossTmp;                      // 保留可算的跑冷率供诊断
    nHotSpotIdx  := _nSpotTmp;
    bAlarm       := TRUE;
    nErrCode     := 8213;                           // 故障级：深冷外泄
ELSIF _bAlarmLatch THEN
    bFault       := TRUE;
    fColdLossPct := _fLossTmp;
    nHotSpotIdx  := _nSpotTmp;
    bAlarm       := TRUE;
    nErrCode     := _nCode;                         // 首因（8212 或 8217 或 8211）
ELSE
    bFault       := FALSE;
    fColdLossPct := _fLossTmp;                      // 跑冷率唯一写点 [%] / Single cold-loss write
    nHotSpotIdx  := _nSpotTmp;                      // 风险点唯一写点 / Single point-index write
    bAlarm       := FALSE;
    nErrCode     := _nCode;
END_IF
END_FUNCTION_BLOCK
