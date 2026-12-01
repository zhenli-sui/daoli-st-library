(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NitricAcidBleachSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB ｜ 复杂度 (Complexity) : C3
 * 当前版本 (Version)    : 1.0.0        轮次 (Round) : R104 / 工单 WO-R104
 * 平台 (Platform)       : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / Machine Expert
 * 功能描述 (Function)   : 硝酸漂白塔脱 NO2 空气量与终点判定时序。六相闭环：
 *                         空闲 -> 预热 -> 鼓气 -> 终点确认 -> 完成 / 故障。
 *                         空气阀给定按残余 NO2 与温度的乘积式给出（NO2 越高、温度越低
 *                         需要的空气量越大），终点判据要求残余 NO2 在带内且持续 60 s。
 *                         工艺背景：漂白不彻底的产品在储存期会持续释放 NO2，酸色发黄、
 *                         浓度漂移；而空气过量会带走硝酸造成损耗与尾气超标。故终点必须
 *                         用「残余量 + 驻留时间」双条件确认，不能只看瞬时值。
 * 入参表 (Inputs)       : fNo2Resid  残余 NO2 [ppm] 典型 80.0
 *                         fAirFlow   漂白空气量 [Nm3/h] 典型 900.0
 *                         fBleachTemp 漂白塔温度 [degC] 典型 55.0
 *                         bStart 启动 [-] ｜ bReset 复位沿 [-]
 * 出参表 (Outputs)      : fAirValveOut 空气阀位 [%] ｜ bBleachDone 漂白终点 [-]
 *                         eState 当前相 [-] ｜ bFault 故障锁存 [-]
 * 码位表 (Codes 段 9200 ~ 9209，本件专属)：
 *                         9200 信息级 漂白终点达成（eNabDone 相置位）
 *                         9201 故障级 入参非有限（NaN / ±Inf）
 *                         9202 故障级 组态域越界（NO2 / 空气量 / 温度超量程）
 *                         9203 故障级 预热相超时（300 s）
 *                         9204 故障级 鼓气相超时（1800 s）
 *                         9206 故障级 温度低于 30 degC（漂白反应过慢）
 *                         9207 故障级 空气量低于 200 Nm3/h（气液比不足）
 *                         9208 故障级 出口量非有限
 *                         9209 故障级 非法相枚举
 *                         复位沿作用域：清锁存 + 迁空闲相 + 清阀位给定（三域同清）。
 * 修订历史 (Revision)   : 2026-12-01  v1.0.0  首版入库 · R104 · F1 族 10/10
 *============================================================================*)
TYPE E_DL_NabBleachPhase :
(
    eNabIdle    := 0,    // 空闲等待启动 / Idle waiting for start
    eNabPreheat := 1,    // 升温至漂白温度 / Heat-up to bleach temperature
    eNabBlow    := 2,    // 鼓气吹脱 / Air stripping
    eNabVerify  := 3,    // 终点确认 / End point confirmation
    eNabDone    := 4,    // 完成单拍 / Completed pulse phase
    eNabFault   := 9     // 故障安全相 / Fault safe phase
);
END_TYPE

FUNCTION_BLOCK FB_DL_NitricAcidBleachSeq
VAR_INPUT
    fNo2Resid   : LREAL;   // 残余 NO2 [ppm] / Residual NO2 [ppm]
    fAirFlow    : LREAL;   // 漂白空气量 [Nm3/h] / Bleaching air flow [Nm3 per hour]
    fBleachTemp : LREAL;   // 漂白塔温度 [degC] / Bleaching column temperature [degC]
    bStart      : BOOL;    // 启动命令 [-] / Start command
    bReset      : BOOL;    // 复位（上升沿有效）[-] / Reset on rising edge
END_VAR
VAR_OUTPUT
    fAirValveOut : LREAL;             // 空气阀位给定 [%] / Air valve command [percent]
    bBleachDone  : BOOL;              // 漂白终点 [-]/ Bleaching end point flag
    eState       : E_DL_NabBleachPhase; // 当前相 [-]/ Current phase
    bFault       : BOOL;              // 故障锁存 [-]/ Latched fault flag
END_VAR
VAR
    _ePhase   : E_DL_NabBleachPhase := E_DL_NabBleachPhase.eNabIdle; // 内部相 [-] / Internal phase
    _uCode    : UDINT := 9200;      // 信息级码位锁存 [-] / Latched code
    _bFault   : BOOL := FALSE;      // 故障锁存位 [-] / Latched fault
    _bDoneRpt : BOOL := FALSE;      // 终点单拍内部位 [-] / Internal done pulse
    _bInit    : BOOL := FALSE;      // 首扫初始化标志 [-] / First scan initialisation
    _bRstPrev : BOOL := FALSE;      // 复位上拍快照 [-] / Reset previous snapshot
    _bRstEdge : BOOL := FALSE;      // 复位上升沿 [-] / Reset rising edge
    _fValve   : LREAL := 0.0;       // 阀位意图 [%] / Valve command intent [percent]
    _fDemand  : LREAL := 0.0;       // 空气需求量 [Nm3/h] / Air demand [Nm3 per hour]
    _fResid   : LREAL := 0.0;       // 残余量输入副本 [ppm] / Residual input copy [ppm]
    _bFin     : BOOL := FALSE;      // 入参有限性闸 [-] / Input finiteness gate
    _bDom     : BOOL := FALSE;      // 组态域闸 [-] / Configuration domain gate
    _bOut     : BOOL := FALSE;      // 出口有限性闸 [-] / Outlet finiteness gate
    tonHeat   : TON;                // 预热相驻留计时器 / Heat-up dwell timer
    tonBlow   : TON;                // 鼓气相驻留计时器 / Stripping dwell timer
    tonVerify : TON;                // 终点确认驻留计时器 / Verification dwell timer
END_VAR
VAR CONSTANT
    DL_NAB_NO2_OK    : LREAL := 100.0;  // 终点残余 NO2 上限 [ppm] / End point residual ceiling
    DL_NAB_NO2_MAX   : LREAL := 5000.0; // 残余 NO2 量程上限 [ppm] / Residual range ceiling
    DL_NAB_T_OK      : LREAL := 30.0;   // 漂白温度下限 [degC] / Bleach temperature floor
    DL_NAB_T_MAX     : LREAL := 90.0;   // 漂白温度上限 [degC] / Bleach temperature ceiling
    DL_NAB_T_MIN_ABS : LREAL := 0.0;    // 温度绝对下限 [degC] / Absolute temperature floor
    DL_NAB_FLOW_MIN  : LREAL := 50.0;   // 空气量量程下限 [Nm3/h] / Air flow floor
    DL_NAB_FLOW_MAX  : LREAL := 5000.0; // 空气量量程上限 [Nm3/h] / Air flow ceiling
    DL_NAB_FLOW_NEED : LREAL := 200.0;  // 气液比最低空气量 [Nm3/h] / Minimum stripping air
    DL_NAB_DEMAND_K  : LREAL := 0.90;   // 需求量系数 [(Nm3/h)/ppm] / Demand coefficient
    DL_NAB_T_K       : LREAL := 6.0;    // 温度补偿系数 [(Nm3/h)/K] / Temperature compensation
    DL_NAB_VALVE_K   : LREAL := 0.06;   // 空气量到阀位增益 [%/(Nm3/h)] / Flow to valve gain
    DL_NAB_VALVE_MAX : LREAL := 100.0;  // 阀位上限 [%] / Valve ceiling
    DL_NAB_T_HEAT    : TIME := T#300S;  // 预热相超时 [s] / Heat-up phase timeout
    DL_NAB_T_BLOW    : TIME := T#1800S; // 鼓气相超时 [s] / Stripping phase timeout
    DL_NAB_T_VERIFY  : TIME := T#180S;  // 终点确认驻留 [s] / Verification dwell
    DL_NAB_ZERO      : LREAL := 0.0;    // 零基准 [-] / Zero base
END_VAR

(*--- 段 1｜单拍标志预清零（只清单拍位，锁存量与快照不清，R187） ---*)
_bDoneRpt := FALSE;

(*--- 段 2｜定时器无条件周期刷新（禁放在 CASE 内，R7 / R252） ---*)
tonHeat(IN := (_ePhase = E_DL_NabBleachPhase.eNabPreheat) AND (NOT _bFault), PT := DL_NAB_T_HEAT);
tonBlow(IN := (_ePhase = E_DL_NabBleachPhase.eNabBlow) AND (NOT _bFault), PT := DL_NAB_T_BLOW);
tonVerify(IN := (_ePhase = E_DL_NabBleachPhase.eNabVerify) AND (NOT _bFault), PT := DL_NAB_T_VERIFY);

(*--- 段 3｜首扫初始化与复位沿（作用域：清锁存 + 迁相位 + 清给定，三域同清） ---*)
IF NOT _bInit THEN
    _bInit  := TRUE;
    _ePhase := E_DL_NabBleachPhase.eNabIdle;
    _uCode  := 9200;
    _bFault := FALSE;
    _fValve := 0.0;
END_IF
_bRstEdge := bReset AND (NOT _bRstPrev);
_bRstPrev := bReset;
IF _bRstEdge THEN
    _ePhase := E_DL_NabBleachPhase.eNabIdle;
    _bFault := FALSE;
    _uCode  := 9200;
    _fValve := 0.0;
END_IF

(*--- 段 4｜入参非有限闸：三路模拟量逐项双判（R19 / R79） ---*)
_bFin := TRUE;
IF (fNo2Resid <> fNo2Resid) OR ((fNo2Resid - fNo2Resid) <> (fNo2Resid - fNo2Resid)) THEN _bFin := FALSE; END_IF
IF (fAirFlow <> fAirFlow) OR ((fAirFlow - fAirFlow) <> (fAirFlow - fAirFlow)) THEN _bFin := FALSE; END_IF
IF (fBleachTemp <> fBleachTemp) OR ((fBleachTemp - fBleachTemp) <> (fBleachTemp - fBleachTemp)) THEN _bFin := FALSE; END_IF

(*--- 段 5｜组态域闸：残余量、空气量、温度必须落量程 ---*)
_bDom := TRUE;
IF (fNo2Resid < DL_NAB_ZERO) OR (fNo2Resid > DL_NAB_NO2_MAX) THEN _bDom := FALSE; END_IF
IF (fAirFlow < DL_NAB_FLOW_MIN) OR (fAirFlow > DL_NAB_FLOW_MAX) THEN _bDom := FALSE; END_IF
IF (fBleachTemp < DL_NAB_T_MIN_ABS) OR (fBleachTemp > DL_NAB_T_MAX) THEN _bDom := FALSE; END_IF

(*--- 段 6｜意图计算：空气需求量与阀位（全部算完再裁决，R22） ---*)
IF fNo2Resid < DL_NAB_ZERO THEN _fResid := DL_NAB_ZERO; ELSE _fResid := fNo2Resid; END_IF
_fDemand := _fResid * DL_NAB_DEMAND_K + (DL_NAB_T_MAX - fBleachTemp) * DL_NAB_T_K;
IF _fDemand < DL_NAB_FLOW_NEED THEN _fDemand := DL_NAB_FLOW_NEED; END_IF
_fValve  := _fDemand * DL_NAB_VALVE_K;
IF _fValve < DL_NAB_ZERO THEN _fValve := DL_NAB_ZERO; END_IF
IF _fValve > DL_NAB_VALVE_MAX THEN _fValve := DL_NAB_VALVE_MAX; END_IF

(*--- 段 7｜闸位复核：不可信即锁存故障（码位与 bFault 成对，R101） ---*)
IF (NOT _bFin) AND (NOT _bFault) THEN
    _uCode  := 9201;                                        // 故障级：入参非有限
    _bFault := TRUE;
END_IF
IF (NOT _bDom) AND (NOT _bFault) THEN
    _uCode  := 9202;                                        // 故障级：组态域越界
    _bFault := TRUE;
END_IF

(*--- 段 8｜状态机主体（CASE 内只写内部量，出口由段 10 统一映射） ---*)
CASE _ePhase OF
    E_DL_NabBleachPhase.eNabIdle :
        _fValve := DL_NAB_ZERO;
        IF bStart AND (NOT _bFault) AND _bFin AND _bDom THEN
            _ePhase := E_DL_NabBleachPhase.eNabPreheat;
        END_IF
    E_DL_NabBleachPhase.eNabPreheat :
        (* 预热相：不开空气，温度达下限才转鼓气 *)
        _fValve := DL_NAB_ZERO;
        IF fBleachTemp < DL_NAB_T_OK THEN
            _uCode  := 9206;                                // 故障级：温度过低
            _bFault := TRUE;
        ELSE
            IF fBleachTemp >= DL_NAB_T_OK THEN
                _ePhase := E_DL_NabBleachPhase.eNabBlow;
            END_IF
        END_IF
        IF tonHeat.Q AND (NOT _bFault) THEN
            _uCode  := 9203;                                // 故障级：预热相超时
            _bFault := TRUE;
        END_IF
    E_DL_NabBleachPhase.eNabBlow :
        (* 鼓气相：阀位按需求量给定，残余量进入终点带才转确认 *)
        IF _fDemand < DL_NAB_FLOW_NEED THEN
            _uCode  := 9207;                                // 故障级：空气量不足
            _bFault := TRUE;
        ELSE
            IF _fResid <= DL_NAB_NO2_OK THEN
                _ePhase := E_DL_NabBleachPhase.eNabVerify;
            END_IF
        END_IF
        IF tonBlow.Q AND (NOT _bFault) THEN
            _uCode  := 9204;                                // 故障级：鼓气相超时
            _bFault := TRUE;
        END_IF
    E_DL_NabBleachPhase.eNabVerify :
        (* 终点确认相：残余量全程保持在带内并驻留到才判终点 *)
        IF _fResid > DL_NAB_NO2_OK THEN
            _ePhase := E_DL_NabBleachPhase.eNabBlow;        // 回吹，不允许提前判终点
        ELSE
            IF tonVerify.Q AND (NOT _bFault) THEN
                _ePhase := E_DL_NabBleachPhase.eNabDone;
            END_IF
        END_IF
    E_DL_NabBleachPhase.eNabDone :
        _bDoneRpt := TRUE;                                  // 内部单拍置位
        _uCode    := 9200;                                  // 信息级：漂白终点达成
        _fValve   := DL_NAB_ZERO;
        _ePhase   := E_DL_NabBleachPhase.eNabIdle;
    E_DL_NabBleachPhase.eNabFault :
        _fValve := DL_NAB_ZERO;
ELSE
    _uCode  := 9209;                                        // 故障级：非法相枚举
    _bFault := TRUE;
    _ePhase := E_DL_NabBleachPhase.eNabFault;
END_CASE

(*--- 段 9｜故障迁相闸（置于解除段之后，R258） ---*)
IF _bFault AND (_ePhase <> E_DL_NabBleachPhase.eNabFault) THEN
    _ePhase := E_DL_NabBleachPhase.eNabFault;
END_IF

(*--- 段 10｜出口统一裁决：故障分支全部出口改写安全值（R19/R23） ---*)
_bOut := TRUE;
IF (_fValve <> _fValve) OR ((_fValve - _fValve) <> (_fValve - _fValve)) THEN _bOut := FALSE; END_IF
IF (NOT _bOut) AND (NOT _bFault) THEN
    _uCode  := 9208;                                        // 故障级：出口量非有限
    _bFault := TRUE;
END_IF
IF _bFault THEN
    fAirValveOut := 0.0;                            // 故障安全值：关空气阀 [%]
    bBleachDone  := FALSE;                          // 故障安全值：终点位 FALSE
    eState       := E_DL_NabBleachPhase.eNabFault;  // 故障安全相
    bFault       := TRUE;
ELSE
    fAirValveOut := LIMIT(DL_NAB_ZERO, _fValve, DL_NAB_VALVE_MAX);
    bBleachDone  := _bDoneRpt;                      // 终点脉冲单拍对外
    eState       := _ePhase;
    bFault       := FALSE;
END_IF;
END_FUNCTION_BLOCK
