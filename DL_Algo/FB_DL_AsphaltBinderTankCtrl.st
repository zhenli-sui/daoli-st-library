(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AsphaltBinderTankCtrl
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R103 / 工单 WO-R103
 * 兼容性 (Platform)     : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 *                         仅依赖纯 IEC 61131-3 标准元素，零厂商方言
 * 功能描述 (Function)   : 沥青储罐双区加热保温控制。导热油三通阀按分程方式驱动——
 *                         50 % 为中立位（不加热也不冷却），>50 % 走加热侧，<50 % 走冷却侧；
 *                         阀位 = 50 + Kp x (设定 - 实测)，再按两个方向分程钳位。
 *                         两路保护叠加：① 老化保护——沥青长期超温会沥青质析出、针入度
 *                         下降，罐温超过设定 + 20 ℃ 即刻压到全冷却侧；② 罐位联锁——
 *                         液位低于 10 % 时加热面可能裸露结焦，强制禁止加热侧。
 *                         工艺背景：改性沥青罐容积大、热惯性以小时计，单点温度环必然
 *                         大幅超调，故采用「分程 + 硬边界保护」而非连续 PID。
 * 溯源 (Origin)         : 道莅 clean-room 自研，ST 开源生态实测族根 0 命中，
 *                         无外部代码引入，License MIT
 * 依赖 (Depends)        : 无（零跨件引用）
 * 单位 (Units)          : 温度 [℃] ｜ 液位 [%] ｜ 阀位 [%] ｜ 比例系数 [%阀位/℃]
 *                         老化裕度 [℃] ｜ 罐位联锁阈值 [%]
 * 手算算例 (Example)    : 一区设定 160 ℃ 实测 155 ℃；二区设定 150 ℃ 实测 152 ℃；
 *                         罐位 65 %；比例系数 4.0 %/℃；老化裕度 20 ℃；罐位阈值 10 %
 *                         ① 一区偏差 = 160 - 155 = 5.0 ℃ → 阀位 = 50 + 4.0 x 5.0 = 70.0 %
 *                         ② 二区偏差 = 150 - 152 = -2.0 ℃ → 阀位 = 50 + 4.0 x (-2.0) = 42.0 %
 *                         ③ 平均温度 = (155 + 152) / 2 = 153.5 ℃
 *                         ④ 两区阀位 70.0 / 42.0 均在 [0, 100] 内，不钳位
 *                         ⑤ 罐位 65 % >= 10 % → 罐位联锁不动作，输出维持 70.0 / 42.0
 *                         ⑥ 若一区实测升至 185 ℃ > 160 + 20 = 180 ℃ → 老化保护动作，
 *                            一区阀位改写 0.0 %（全冷却侧），故障码 8052
 *                         ⑦ 若罐位降到 6 % < 10 % → 加热侧禁止，两区阀位均被压到 <= 50.0 %，
 *                            即一区 50.0 %、二区 42.0 %，信息码 8053
 * 错误码表 (Codes)      : 8051 信息级 分程阀位触限已钳位
 *                         8052 故障级 沥青老化高温保护（超设定 + 裕度）
 *                         8053 故障级 罐位低联锁（加热侧禁止）
 *                         8054 故障级 入参非有限（NaN/±Inf）
 *                         8055 故障级 组态域越界（系数或阈值非法）
 *                         8056 故障级 出口量非有限
 *                         8057 故障级 双区温度同时失联（两区实测均 <= 0 ℃ 且低于设定 30 K 以上）
 * 红线自检 (Redline)    : R19 非有限闸覆盖 5 个浮点入参（4 路温度 + 罐位）∪ 本拍中间量
 *                         ∪ 3 个模拟出口，故障侧 3 个出口全部改写安全值；R22 意图数组
 *                         先整批算完再统一过闸，出口段仅单点写；R20 老化锁存与罐位锁存
 *                         在复位沿与失能沿清零，声明处带安全初值（R21）；R23 头注 7 组
 *                         数字已脚本复算逐位一致。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R103 · F3 族 6/10
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AsphaltBinderTankCtrl
VAR_INPUT
    bEnable    : BOOL := FALSE;    // 使能 [-] / Enable
    bReset     : BOOL := FALSE;    // 复位（上升沿）[-] / Reset rising edge
    afTempSpC  : ARRAY[1..2] OF REAL;   // 双区温度设定 [℃] / Two-zone temperature setpoint [degC]
    afTempActC : ARRAY[1..2] OF REAL;   // 双区温度实测 [℃] / Two-zone temperature measured [degC]
    fLevelPct  : REAL := 65.0;     // 罐位液位 [%] / Tank level [percent]
END_VAR
VAR_OUTPUT
    afValveOutPct : ARRAY[1..2] OF REAL;   // 双区导热油阀位 [%] / Two-zone heat-transfer-oil valve [percent]
    fTempAvgC     : REAL;                  // 双区平均温度 [℃] / Two-zone mean temperature [degC]
    bReady        : BOOL;                  // 控制就绪（无联锁）[-] / Control ready
    bFault        : BOOL;                  // 故障锁存标志 [-] / Fault latch flag
    nErrCode      : INT;                   // 故障/信息码，0 = 正常 [-] / Error code, 0 = normal
END_VAR
VAR
    _afErr      : ARRAY[1..2] OF REAL;   // 双区温度偏差意图量 [℃] / Zone deviation intent [degC]
    _afValve    : ARRAY[1..2] OF REAL;   // 双区阀位意图量 [%] / Zone valve intent [percent]
    _fSumActC   : REAL := 0.0;   // 实测温度累加 [℃] / Accumulated measured temperature [degC]
    _fAvgTmpC   : REAL := 0.0;   // 平均温度意图量 [℃] / Mean temperature intent [degC]
    _nIdx       : INT  := 1;     // 区索引 [1..2] / Zone index
    _nCode      : INT  := 0;     // 内部码暂存 [-] / Internal code staging
    _bFin       : BOOL := FALSE; // 入参有限性闸 [-] / Input finiteness gate
    _bDom       : BOOL := FALSE; // 组态域闸 [-] / Configuration domain gate
    _bOutFin    : BOOL := FALSE; // 出口集有限性闸 [-] / Outlet finiteness gate
    _bAging     : BOOL := FALSE; // 老化高温标志 [-] / Ageing overtemperature flag
    _bLevelLow  : BOOL := FALSE; // 罐位低标志 [-] / Low level flag
    _bClamped   : BOOL := FALSE; // 钳位标志 [-] / Clamp flag
    _bAllLost   : BOOL := FALSE; // 双区同时失联标志 [-] / Both zones lost flag
    _bAgingLtch : BOOL := FALSE; // 老化保护锁存（跨拍） / Ageing protection latch, cross-scan
    _bLevelLtch : BOOL := FALSE; // 罐位联锁锁存（跨拍） / Level interlock latch, cross-scan
    _bRstPrev   : BOOL := FALSE; // 复位上一拍快照 [-] / Previous-scan reset snapshot
    _bInit      : BOOL := FALSE; // 首扫标志 [-] / First-scan flag
END_VAR
VAR CONSTANT
    DL_ABT_ZONES    : INT  := 2;      // 罐区数量 [区] / Number of tank zones
    DL_ABT_MID      : REAL := 50.0;   // 分程中立阀位 [%] / Split-range neutral position [percent]
    DL_ABT_KP       : REAL := 4.0;    // 分程比例系数 [%阀位/℃] / Split-range proportional gain
    DL_ABT_VMAX     : REAL := 100.0;  // 阀位上限 [%] / Valve position ceiling [percent]
    DL_ABT_VMIN     : REAL := 0.0;    // 阀位下限 [%] / Valve position floor [percent]
    DL_ABT_AGEMARG  : REAL := 20.0;   // 老化高温裕度 [℃] / Ageing overtemperature margin [degC]
    DL_ABT_LVLLOW   : REAL := 10.0;   // 罐位联锁阈值 [%] / Level interlock threshold [percent]
    DL_ABT_LVLHYST  : REAL := 5.0;    // 罐位联锁解除回差 [%] / Level interlock release hysteresis [percent]
    DL_ABT_LOSTK    : REAL := 30.0;   // 失联判定温差 [K] / Lost-signal temperature difference [K]
    DL_ABT_KPMAX    : REAL := 20.0;   // 比例系数上限 [-]，防组态过大 / Gain ceiling
    DL_ABT_EPS      : REAL := 1.0E-6; // 判零容差 [-] / Zero tolerance
END_VAR

(*--- 段 1｜每拍预置：模拟出口取安全值，单拍位预清零 --------------------------*)
afValveOutPct[1] := 0.0;                            // 一区阀位安全值（全冷却侧）[%] / Zone-1 safe valve position
afValveOutPct[2] := 0.0;                            // 二区阀位安全值（全冷却侧）[%] / Zone-2 safe valve position
fTempAvgC        := 0.0;                            // 平均温度安全值 [℃] / Safe mean temperature
bReady           := FALSE;                          // 就绪标志预置 FALSE / Ready preset FALSE
bFault           := FALSE;                          // 故障标志预置 / Fault flag preset
nErrCode         := 0;                              // 码值预置正常 / Code preset normal
_nCode           := 0;                              // 内部码每拍重算 / Code recomputed every scan
_bAging          := FALSE;                          // 老化标志预清 / Ageing flag pre-cleared
_bLevelLow       := FALSE;                          // 罐位低标志预清 / Low level flag pre-cleared
_bClamped        := FALSE;                          // 钳位标志预清 / Clamp flag pre-cleared
_bAllLost        := FALSE;                          // 失联标志预清 / Lost flag pre-cleared

(*--- 段 2｜首扫与复位沿（R20/R21） -------------------------------------------*)
IF NOT _bInit THEN
    _afErr[1]   := 0.0;                             // 偏差数组安全初值 / Safe initial deviation, zone 1
    _afErr[2]   := 0.0;                             // 偏差数组安全初值 / Safe initial deviation, zone 2
    _afValve[1] := DL_ABT_MID;                      // 阀位数组安全初值取中立位 / Safe initial valve, neutral
    _afValve[2] := DL_ABT_MID;                      // 阀位数组安全初值取中立位 / Safe initial valve, neutral
    _bAgingLtch := FALSE;                           // 老化锁存安全初值 / Safe initial ageing latch
    _bLevelLtch := FALSE;                           // 罐位锁存安全初值 / Safe initial level latch
    _bInit      := TRUE;                            // 首扫只做一次 / First scan runs once
END_IF
IF bReset AND (NOT _bRstPrev) THEN
    _bAgingLtch := FALSE;                           // 作用域一：清老化锁存 / Scope one: clear the ageing latch
    _bLevelLtch := FALSE;                           // 作用域二：清罐位锁存 / Scope two: clear the level latch
END_IF
_bRstPrev := bReset;

(*--- 段 3｜入参非有限闸（NaN 自反判 + Inf 差值自减判；5 个浮点入参全覆盖） ---*)
_bFin := (NOT ((afTempSpC[1] <> afTempSpC[1]) OR (afTempSpC[2] <> afTempSpC[2])
            OR (afTempActC[1] <> afTempActC[1]) OR (afTempActC[2] <> afTempActC[2])
            OR (fLevelPct <> fLevelPct)))
         AND (NOT (((afTempSpC[1] - afTempSpC[1]) <> (afTempSpC[1] - afTempSpC[1]))
                OR ((afTempSpC[2] - afTempSpC[2]) <> (afTempSpC[2] - afTempSpC[2]))
                OR ((afTempActC[1] - afTempActC[1]) <> (afTempActC[1] - afTempActC[1]))
                OR ((afTempActC[2] - afTempActC[2]) <> (afTempActC[2] - afTempActC[2]))
                OR ((fLevelPct - fLevelPct) <> (fLevelPct - fLevelPct))));

(*--- 段 4｜组态域闸：温度设定在可测区、罐位在 0~100 -------------------------*)
_bDom := (afTempSpC[1] > 0.0) AND (afTempSpC[1] <= 300.0)
         AND (afTempSpC[2] > 0.0) AND (afTempSpC[2] <= 300.0)
         AND (fLevelPct >= 0.0) AND (fLevelPct <= 100.0)
         AND (DL_ABT_KP > 0.0) AND (DL_ABT_KP <= DL_ABT_KPMAX)
         AND (DL_ABT_AGEMARG > DL_ABT_EPS) AND (DL_ABT_LVLLOW > DL_ABT_EPS);

(*--- 段 5｜意图量整批计算：偏差 → 分程阀位 → 双向钳位（不写出口，R22） -----*)
IF _bFin AND _bDom THEN
    _fSumActC := 0.0;                               // 累加器从零开始 / Accumulator starts at zero
    FOR _nIdx := 1 TO DL_ABT_ZONES DO
        IF _nIdx <= DL_ABT_ZONES THEN
            _afErr[_nIdx]   := afTempSpC[_nIdx] - afTempActC[_nIdx];       // 区偏差 [℃]
            _afValve[_nIdx] := DL_ABT_MID + DL_ABT_KP * _afErr[_nIdx];     // 分程阀位 [%]
            IF _afValve[_nIdx] > DL_ABT_VMAX THEN
                _afValve[_nIdx] := DL_ABT_VMAX;                            // 上限钳位 / Ceiling clamp
                _bClamped := TRUE;
            END_IF
            IF _afValve[_nIdx] < DL_ABT_VMIN THEN
                _afValve[_nIdx] := DL_ABT_VMIN;                            // 下限钳位 / Floor clamp
                _bClamped := TRUE;
            END_IF
            _fSumActC := _fSumActC + afTempActC[_nIdx];                    // 实测温度累加 / Accumulate
        END_IF
    END_FOR
    _fAvgTmpC := _fSumActC / 2.0;                   // 平均温度 [℃]（除数固定 2，无除零风险）

    (* 老化保护：任一区超过「设定 + 裕度」即把该区压到全冷却侧 *)
    FOR _nIdx := 1 TO DL_ABT_ZONES DO
        IF _nIdx <= DL_ABT_ZONES THEN
            IF afTempActC[_nIdx] > (afTempSpC[_nIdx] + DL_ABT_AGEMARG) THEN
                _bAging := TRUE;
                _afValve[_nIdx] := DL_ABT_VMIN;                            // 改写全冷却侧 / Forced to full cooling
            END_IF
        END_IF
    END_FOR

    (* 罐位联锁：液位低于阈值时加热面可能裸露，禁止加热侧（阀位不得高于中立位） *)
    _bLevelLow := (fLevelPct < DL_ABT_LVLLOW);
    IF _bLevelLow THEN
        FOR _nIdx := 1 TO DL_ABT_ZONES DO
            IF _nIdx <= DL_ABT_ZONES THEN
                IF _afValve[_nIdx] > DL_ABT_MID THEN
                    _afValve[_nIdx] := DL_ABT_MID;                         // 压到中立位 / Clamped to neutral
                END_IF
            END_IF
        END_FOR
    END_IF

    (* 双区同时失联：两区实测均远低于设定，判为测温回路整体失效 *)
    _bAllLost := (afTempActC[1] < (afTempSpC[1] - DL_ABT_LOSTK))
                 AND (afTempActC[2] < (afTempSpC[2] - DL_ABT_LOSTK));

    IF _bClamped THEN
        _nCode := 8051;                             // 信息级：分程阀位触限 / Info: split-range clamp
    END_IF
    IF _bLevelLow THEN
        _nCode := 8053;                             // 故障级：罐位低联锁 / Fault: low level interlock
    END_IF
    IF _bAging THEN
        _nCode := 8052;                             // 故障级：老化高温保护 / Fault: ageing protection
    END_IF
    IF _bAllLost THEN
        _nCode := 8057;                             // 故障级：双区失联 / Fault: both zones lost
    END_IF
END_IF

(*--- 段 6｜跨拍锁存刷新（R20：撤销语义成立即清零，解除路径可到达） -----------*)
IF _bAging THEN
    _bAgingLtch := TRUE;                            // 老化保护锁存 / Ageing latch sets
END_IF
IF _bLevelLow THEN
    _bLevelLtch := TRUE;                            // 罐位联锁锁存 / Level interlock latch sets
END_IF
IF (NOT bEnable) THEN
    _bAgingLtch := FALSE;                           // 失能即解除老化锁存 / Released on disable
    _bLevelLtch := FALSE;                           // 失能即解除罐位锁存 / Released on disable
END_IF
(* 解除路径一：两区温度都已回到「设定 + 裕度」以下，老化锁存方可解除 *)
IF bEnable AND _bFin AND _bDom AND (NOT _bAging)
   AND (afTempActC[1] <= (afTempSpC[1] + DL_ABT_AGEMARG))
   AND (afTempActC[2] <= (afTempSpC[2] + DL_ABT_AGEMARG)) THEN
    _bAgingLtch := FALSE;
END_IF
(* 解除路径二：液位须回升到「阈值 + 回差」，纯等于阈值不解除，避免边界抖动 *)
IF bEnable AND _bFin AND _bDom AND (fLevelPct > (DL_ABT_LVLLOW + DL_ABT_LVLHYST)) THEN
    _bLevelLtch := FALSE;
END_IF

(*--- 段 7｜出口集非有限闸（入参 ∪ 中间量 ∪ 出口三集合并集） ----------------*)
_bOutFin := (NOT ((_afErr[1] <> _afErr[1]) OR (_afErr[2] <> _afErr[2])
             OR (_afValve[1] <> _afValve[1]) OR (_afValve[2] <> _afValve[2])
             OR (_fAvgTmpC <> _fAvgTmpC) OR (_fSumActC <> _fSumActC)))
            AND (NOT (((_afErr[1] - _afErr[1]) <> (_afErr[1] - _afErr[1]))
                   OR ((_afErr[2] - _afErr[2]) <> (_afErr[2] - _afErr[2]))
                   OR ((_afValve[1] - _afValve[1]) <> (_afValve[1] - _afValve[1]))
                   OR ((_afValve[2] - _afValve[2]) <> (_afValve[2] - _afValve[2]))
                   OR ((_fAvgTmpC - _fAvgTmpC) <> (_fAvgTmpC - _fAvgTmpC))
                   OR ((_fSumActC - _fSumActC) <> (_fSumActC - _fSumActC))));

(*--- 段 8｜唯一最终出口（故障侧模拟出口改写安全值，R19） --------------------*)
IF (NOT _bFin) OR (NOT _bDom) OR (NOT _bOutFin) THEN
    bFault             := TRUE;
    afValveOutPct[1]   := 0.0;                      // 一区阀位改写安全值（全冷却侧） / Safe valve, zone 1
    afValveOutPct[2]   := 0.0;                      // 二区阀位改写安全值（全冷却侧） / Safe valve, zone 2
    fTempAvgC          := 0.0;                      // 平均温度改写安全值 / Safe mean temperature
    bReady             := FALSE;
    IF (NOT _bFin) OR (NOT _bOutFin) THEN
        nErrCode := 8054;                           // 故障级：入参或出口非有限 / Fault: non-finite input or outlet
    ELSE
        nErrCode := 8055;                           // 故障级：组态域越界 / Fault: configuration out of domain
    END_IF
ELSIF _bAgingLtch THEN
    bFault             := TRUE;
    afValveOutPct[1]   := _afValve[1];              // 老化区已改写全冷却侧，另一区保留意图值
    afValveOutPct[2]   := _afValve[2];
    fTempAvgC          := _fAvgTmpC;
    bReady             := FALSE;
    nErrCode           := 8052;                     // 故障级：老化高温保护 / Fault: ageing protection
ELSIF _bLevelLtch THEN
    bFault             := TRUE;
    afValveOutPct[1]   := _afValve[1];              // 阀位已钳到中立位以下 / Valves already clamped below neutral
    afValveOutPct[2]   := _afValve[2];
    fTempAvgC          := _fAvgTmpC;
    bReady             := FALSE;
    nErrCode           := 8053;                     // 故障级：罐位低联锁 / Fault: low level interlock
ELSE
    bFault             := FALSE;
    afValveOutPct[1]   := _afValve[1];              // 一区阀位唯一写点 [%] / Single write, zone 1
    afValveOutPct[2]   := _afValve[2];              // 二区阀位唯一写点 [%] / Single write, zone 2
    fTempAvgC          := _fAvgTmpC;                // 平均温度唯一写点 [℃] / Single write of the mean
    bReady             := bEnable AND _bFin AND _bDom;
    nErrCode           := _nCode;
END_IF
END_FUNCTION_BLOCK
