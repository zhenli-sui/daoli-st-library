(*
  FB_DL_CableSheathCrossheadTempCtrl — 护套挤出机十字机头温区单环 PID，含超温降载
  分类：DL_Algo | 复杂度：C2 | 轮次：R101 | 族：电线电缆·绞线/绕包/铠装/护套
  开源溯源：clean-room 自研（无外部代码引入）
  工程量纲校验：设定 175.0 ℃，实测 172.0 ℃，Kp=1.5 %/℃，Ki=0.02 %/(℃*s)，Dt=0.5 s，积分稳态 1000 ℃*s
                → 偏差 +3.0 ℃ → 比例 4.5 %
                → 积分项 = 0.02*1000 = 20.0 % → 未降载输出 24.5 %
                → 未超温（172 < fTempMax 190）→ 降载系数 1.0 → 出口 24.5 %
  超温降载说明：罐温超过 fTempMax 后按线性降载系数 (1 - kd*(T-fTempMax)) 乘在出口上并锁存超温位；
                降载系数下限钳至 0.2，防螺杆剪切热与加热同时失控
  输出语义声明（R191）：bEnable=FALSE 或故障时 fOut 降级为 0.0 %（加热全关，安全侧）
*)
TYPE E_DL_CrossheadTempState :
(
    eIdle    := 0,                           (* 未使能：加热全关、积分清零 / Disabled *)
    eRun     := 10,                          (* 温区闭环运行 / Zone loop running *)
    eOverTemp := 20,                         (* 超温降载相 / Over-temperature derate *)
    eFault   := 90                           (* 故障锁存相：冻结保持末值 / Fault latched *)
);
END_TYPE

TYPE E_DL_CrossheadTempCause :
(
    eNone      := 0,                         (* 无故障成因 / No cause *)
    eCfgIllegal := 1,                        (* 组态非法：量程/周期/增益/阈值越域 / Illegal configuration *)
    eNonFinite := 2,                         (* 入参或中间量非有限 / Non-finite value *)
    eOverTemp  := 3,                         (* 超温事件 / Over-temperature event *)
    eOutBad    := 4,                         (* 出口量非有限或越量程 / Bad outlet *)
    ePhaseBad  := 5                          (* 非法相位兜底 / Illegal phase fallback *)
);
END_TYPE

FUNCTION_BLOCK FB_DL_CableSheathCrossheadTempCtrl
VAR_INPUT
    fTempMeas  : REAL := 0.0;                (* 机头温区实测 [℃] / Crosshead zone temperature *)
    fTempSp    : REAL := 175.0;              (* 机头温区设定 [℃] / Zone setpoint *)
    fKp        : REAL := 1.5;                (* 比例增益 [% per ℃] / Proportional gain *)
    fKi        : REAL := 0.02;               (* 积分增益 [%/(℃*s)] / Integral gain *)
    fOutMin    : REAL := 0.0;                (* 加热输出下限 [%] / Output lower limit *)
    fOutMax    : REAL := 80.0;               (* 加热输出上限 [%] / Output upper limit *)
    fTempMax   : REAL := 190.0;              (* 超温降载起限 [℃] / Over-temperature threshold *)
    fDerateK   : REAL := 0.05;               (* 每 ℃ 降载系数 [1/℃] / Derate slope *)
    fDerateMin : REAL := 0.2;                (* 降载系数下限 [-] / Derate floor *)
    fDtSec     : REAL := 0.5;                (* 任务采样周期 [s] / Task sampling period *)
    bEnable    : BOOL := TRUE;               (* 闭环使能 [-] / Loop enable *)
    bReset     : BOOL := FALSE;              (* 复位命令，上升沿生效 [-] / Reset on rising edge *)
END_VAR
VAR_OUTPUT
    fOut       : REAL;                       (* 加热输出指令（已降载）[%] / Derated heating command *)
    fErr       : REAL;                       (* 温度偏差（设定减实测）[℃] / Temperature error *)
    fIntAcc    : REAL;                       (* 积分累计量 [℃*s] / Integral accumulator *)
    fDeratePct : REAL;                       (* 当前降载系数 [-] / Active derate factor *)
    bOverTemp  : BOOL;                       (* 超温锁存（复位沿或撤使能清除）[-] / Over-temperature latch *)
    bSat       : BOOL;                       (* 输出已达限幅边界 [-] / Output at limit *)
    bValid     : BOOL;                       (* 输出有效 [-] / Output valid *)
    eState     : E_DL_CrossheadTempState;    (* 状态出口 [-] / State outlet *)
    eCause     : E_DL_CrossheadTempCause;    (* 故障成因出口 [-] / Fault cause outlet *)
    bError     : BOOL;                       (* 故障锁存标志 [-] / Fault latch flag *)
END_VAR
VAR
    _eState   : E_DL_CrossheadTempState := E_DL_CrossheadTempState.eIdle;   (* 内部相位 / Internal phase *)
    _eCause   : E_DL_CrossheadTempCause := E_DL_CrossheadTempCause.eNone;   (* 成因锁存量 / Latched cause *)
    _bFault   : BOOL;                        (* 故障锁存位 / Latched fault *)
    _bOver    : BOOL;                        (* 超温锁存量 / Over-temperature latch internal *)
    _bCfgBad  : BOOL;                        (* 组态非法当拍量 / Illegal config this scan *)
    _bFin     : BOOL;                        (* 入参有限性当拍量 / Input finiteness *)
    rtReset   : R_TRIG;                      (* 复位沿实例，段 0 无条件刷新 / Reset edge *)
    _fIntAcc  : REAL;                        (* 积分内部量 [℃*s] / Integral internal *)
    _fErr     : REAL;                        (* 偏差内部量 [℃] / Error internal *)
    _fDerate  : REAL;                        (* 降载系数内部量 [-] / Derate internal *)
    _fP       : REAL;                        (* 比例项 [%] / Proportional term *)
    _fI       : REAL;                        (* 积分项 [%] / Integral term *)
    _fRaw     : REAL;                        (* 未限幅输出 [%] / Unclamped output *)
    _fDer     : REAL;                        (* 降载后输出 [%] / Derated output *)
    _fOut     : REAL;                        (* 限幅后候选 [%] / Clamped candidate *)
END_VAR
VAR CONSTANT
    CXT_EPS   : REAL := 1.0E-6;              (* 实数容差 [-] / Epsilon *)
    CXT_TEMP_MAX : REAL := 500.0;            (* 温度可表上限 [℃] / Temperature ceiling *)
END_VAR

(* 段 0：当拍判据派生 + 边沿实例无条件刷新（R7） *)
rtReset(CLK := bReset);                                                          (* 复位沿每拍必调 / Reset edge *)
_bFin := TRUE;                                                                   (* 有限性初判 / Finiteness initial *)
IF (fTempMeas <> fTempMeas) OR ((fTempMeas - fTempMeas) <> (fTempMeas - fTempMeas)) THEN
    _bFin := FALSE;                                                              (* 实测温度非有限 / Non-finite measurement *)
END_IF
IF (fTempSp <> fTempSp) OR ((fTempSp - fTempSp) <> (fTempSp - fTempSp)) THEN
    _bFin := FALSE;                                                              (* 设定温度非有限 / Non-finite setpoint *)
END_IF
IF (fKp <> fKp) OR ((fKp - fKp) <> (fKp - fKp)) THEN
    _bFin := FALSE;                                                              (* 比例增益非有限 / Non-finite Kp *)
END_IF
IF (fKi <> fKi) OR ((fKi - fKi) <> (fKi - fKi)) THEN
    _bFin := FALSE;                                                              (* 积分增益非有限 / Non-finite Ki *)
END_IF
IF (fOutMin <> fOutMin) OR ((fOutMin - fOutMin) <> (fOutMin - fOutMin)) THEN
    _bFin := FALSE;                                                              (* 下限非有限 / Non-finite lower limit *)
END_IF
IF (fOutMax <> fOutMax) OR ((fOutMax - fOutMax) <> (fOutMax - fOutMax)) THEN
    _bFin := FALSE;                                                              (* 上限非有限 / Non-finite upper limit *)
END_IF
IF (fTempMax <> fTempMax) OR ((fTempMax - fTempMax) <> (fTempMax - fTempMax)) THEN
    _bFin := FALSE;                                                              (* 超温阈值非有限 / Non-finite threshold *)
END_IF
IF (fDerateK <> fDerateK) OR ((fDerateK - fDerateK) <> (fDerateK - fDerateK)) THEN
    _bFin := FALSE;                                                              (* 降载斜率非有限 / Non-finite derate slope *)
END_IF
IF (fDerateMin <> fDerateMin) OR ((fDerateMin - fDerateMin) <> (fDerateMin - fDerateMin)) THEN
    _bFin := FALSE;                                                              (* 降载下限非有限 / Non-finite derate floor *)
END_IF
IF (fDtSec <> fDtSec) OR ((fDtSec - fDtSec) <> (fDtSec - fDtSec)) THEN
    _bFin := FALSE;                                                              (* 采样周期非有限 / Non-finite period *)
END_IF
_bCfgBad := ((fOutMax - fOutMin) <= CXT_EPS)                                     (* 量程颠倒 / Range inversion *)
            OR (fDtSec <= CXT_EPS)                                               (* 周期非正 / Non-positive period *)
            OR (fKp < 0.0) OR (fKi < 0.0)                                        (* 增益负域闸 / Negative gain *)
            OR (fTempMax <= fTempSp)                                             (* 降载起限须高于设定 / Threshold above setpoint *)
            OR (fTempMax > CXT_TEMP_MAX)                                         (* 阈值可表性 / Threshold ceiling *)
            OR (fDerateK <= CXT_EPS)                                             (* 降载斜率须为正 / Positive derate slope *)
            OR (fDerateMin <= CXT_EPS) OR (fDerateMin > 1.0);                    (* 降载下限区间 / Derate floor range *)

(* 段 1：单拍量预清零（R107：超温锁存属锁存量，不入本段） *)
bSat := FALSE;                                                                   (* 饱和指示预清 / Preset saturation *)

(* 段 2：复位沿处理（作用域：清积分 + 清超温锁存 + 清故障 + 迁 eIdle） *)
IF rtReset.Q THEN
    _fIntAcc := 0.0;                                                             (* 清积分累计 [℃*s] / Clear integral *)
    _bOver := FALSE;                                                             (* 清超温锁存 / Clear over-temp latch *)
    _fErr := 0.0;                                                                (* 清偏差 [℃] / Clear error *)
    _fDer := 0.0;                                                                (* 清降载后输出 [%] / Clear derated output *)
    _fOut := 0.0;                                                                (* 清输出候选 [%] / Clear candidate *)
    _bFault := FALSE;                                                            (* 清故障锁存 / Clear fault *)
    _eCause := E_DL_CrossheadTempCause.eNone;                                    (* 清成因 / Clear cause *)
    _eState := E_DL_CrossheadTempState.eIdle;                                    (* 迁未使能相 / Back to idle *)
END_IF

(* 段 3：故障锁存（组态非法或非有限入参） *)
IF (_bCfgBad OR NOT _bFin) AND NOT _bFault THEN
    _bFault := TRUE;                                                             (* 锁存故障位 / Latch fault *)
    IF _bCfgBad THEN
        _eCause := E_DL_CrossheadTempCause.eCfgIllegal;                          (* 归因：组态非法 / Bad config *)
    ELSE
        _eCause := E_DL_CrossheadTempCause.eNonFinite;                           (* 归因：非有限 / Non-finite *)
    END_IF
    _eState := E_DL_CrossheadTempState.eFault;                                   (* 同步迁故障相 / To fault *)
END_IF

(* 段 4：主状态机（ELSE 兜底，红线 R6） *)
CASE _eState OF
    E_DL_CrossheadTempState.eIdle:                                               (* 未使能：加热全关、积分清零（R20） *)
        _fIntAcc := 0.0;                                                         (* 清积分累计 [℃*s] / Clear integral *)
        _bOver := FALSE;                                                         (* 撤使能清超温锁存 / Clear over-temp on disable *)
        _fErr := 0.0;                                                            (* 偏差归零 [℃] / Zero error *)
        _fDer := 0.0;                                                            (* 降载输出归零 [%] / Zero derated output *)
        _fOut := 0.0;                                                            (* 输出候选归零 [%] / Zero candidate *)
        IF bEnable AND NOT _bFault THEN
            _eState := E_DL_CrossheadTempState.eRun;                             (* 进入闭环（带闸位复检） / Enter run *)
        END_IF
    E_DL_CrossheadTempState.eRun:                                                (* 温区闭环 PI + 抗积分饱和 *)
        IF NOT bEnable THEN
            _eState := E_DL_CrossheadTempState.eIdle;                            (* 撤使能回空闲 / Back to idle *)
        ELSIF fTempMeas > fTempMax THEN
            _bOver := TRUE;                                                      (* 置超温锁存 / Set over-temp latch *)
            _eCause := E_DL_CrossheadTempCause.eOverTemp;                        (* 归因：超温 / Cause: over-temp *)
            _eState := E_DL_CrossheadTempState.eOverTemp;                        (* 迁降载相 / To derate *)
        ELSE
            _fErr := fTempSp - fTempMeas;                                        (* 温度偏差 [℃] / Temperature error *)
            _fP := fKp * _fErr;                                                  (* 比例项 [%] / P term *)
            _fI := fKi * _fIntAcc;                                               (* 积分项（更新前累计）[%] / I term *)
            _fRaw := _fP + _fI;                                                  (* 未限幅输出 [%] / Raw output *)
            IF (_fRaw > fOutMin) AND (_fRaw < fOutMax) THEN
                _fIntAcc := _fIntAcc + _fErr * fDtSec;                           (* 未饱和才积分（抗饱和） / Conditional integration *)
            END_IF
            _fI := fKi * _fIntAcc;                                               (* 重算积分项 [%] / Recompute I *)
            _fRaw := _fP + _fI;                                                  (* 重算未限幅输出 [%] / Recompute raw *)
            _fDerate := 1.0;                                                     (* 未超温降载系数为 1 / No derate *)
            _fDer := _fRaw * _fDerate;                                           (* 降载后输出 [%] / Derated output *)
            IF _fDer < fOutMin THEN
                _fOut := fOutMin;                                                (* 下限饱和 [%] / Lower saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSIF _fDer > fOutMax THEN
                _fOut := fOutMax;                                                (* 上限饱和 [%] / Upper saturation *)
                bSat := TRUE;                                                    (* 置饱和指示 / At limit *)
            ELSE
                _fOut := _fDer;                                                  (* 区间内直通 [%] / Pass through *)
            END_IF
        END_IF
    E_DL_CrossheadTempState.eOverTemp:                                           (* 超温降载：按超温幅度线性降载 *)
        _fErr := fTempSp - fTempMeas;                                            (* 偏差继续刷新供诊断 [℃] / Keep error fresh *)
        _fIntAcc := 0.0;                                                         (* 降载期间清积分（防恢复时爆冲） / Clear integral *)
        _fDerate := 1.0 - fDerateK * (fTempMeas - fTempMax);                     (* 线性降载系数 [-] / Linear derate *)
        IF _fDerate < fDerateMin THEN
            _fDerate := fDerateMin;                                              (* 降载下限钳位 / Floor clamp *)
        END_IF
        _fOut := fOutMax * _fDerate;                                             (* 降载后输出 = 上限*系数 [%] / Derated output *)
        IF NOT bEnable THEN
            _eState := E_DL_CrossheadTempState.eIdle;                            (* 撤使能回空闲（锁存在 eIdle 清） / Back to idle *)
        ELSIF fTempMeas < (fTempMax - 1.0) THEN
            _eState := E_DL_CrossheadTempState.eRun;                             (* 温度回落 1 ℃ 迟滞复归（解除路径可达） / Recover with hysteresis *)
        END_IF
    E_DL_CrossheadTempState.eFault:                                              (* 故障相：冻结保持末值 / Fault *)
        ;                                                                        (* 锁存回放（R28） / Replay from latch *)
    ELSE                                                                         (* 非法相位兜底 / Illegal phase *)
        _eState := E_DL_CrossheadTempState.eFault;                               (* 迁故障相 / To fault *)
        _bFault := TRUE;                                                         (* 同步锁存 / Latch *)
        _eCause := E_DL_CrossheadTempCause.ePhaseBad;                            (* 归因：非法相位 / Bad phase *)
END_CASE

(* 段 5：中间量与出口非有限复检（R19 三集合） *)
IF (_fErr <> _fErr) OR ((_fErr - _fErr) <> (_fErr - _fErr)) THEN
    _bFault := TRUE;                                                             (* 偏差非有限 / Non-finite error *)
    _eCause := E_DL_CrossheadTempCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fIntAcc <> _fIntAcc) OR ((_fIntAcc - _fIntAcc) <> (_fIntAcc - _fIntAcc)) THEN
    _bFault := TRUE;                                                             (* 积分非有限 / Non-finite integral *)
    _eCause := E_DL_CrossheadTempCause.eNonFinite;                               (* 归因 / Cause *)
END_IF
IF (_fOut <> _fOut) OR ((_fOut - _fOut) <> (_fOut - _fOut)) THEN
    _bFault := TRUE;                                                             (* 出口候选非有限 / Non-finite candidate *)
    _eCause := E_DL_CrossheadTempCause.eOutBad;                                  (* 归因：出口非有限 / Bad outlet *)
END_IF
IF (NOT _bFault) AND ((_fOut < fOutMin) OR (_fOut > fOutMax)) THEN
    _bFault := TRUE;                                                             (* 出口越量程 / Outlet out of range *)
    _eCause := E_DL_CrossheadTempCause.eOutBad;                                  (* 归因：出口越界 / Bad outlet *)
END_IF

(* 段 6：统一出口闸（唯一裁决点；故障时实值出口改写字面量，R19/R22） *)
IF _bFault THEN
    fOut := 0.0;                                                                 (* 安全侧：加热全关字面量 / Safe close literal *)
    fErr := 0.0;                                                                 (* 安全侧：偏差出口写字面量 / Safe literal *)
    fDeratePct := 1.0;                                                           (* 安全侧：降载系数回中性 / Neutral literal *)
    bValid := FALSE;                                                             (* 输出无效 / Invalid *)
ELSE
    fOut := _fOut;                                                               (* 加热输出指令 [%] / Heating command *)
    fErr := _fErr;                                                               (* 温度偏差 [℃] / Temperature error *)
    fDeratePct := _fDerate;                                                      (* 降载系数 [-] / Derate factor *)
    bValid := TRUE;                                                              (* 输出有效 / Valid *)
END_IF
fIntAcc := _fIntAcc;                                                             (* 积分诊断出口 [℃*s] / Integral outlet *)
bOverTemp := _bOver;                                                             (* 超温锁存出口 / Over-temp latch outlet *)

(* 段 7：段尾固定迁相闸（FB50-1④） *)
IF _bFault AND (_eState <> E_DL_CrossheadTempState.eFault) THEN
    _eState := E_DL_CrossheadTempState.eFault;                                   (* 补迁故障相 / Force fault *)
END_IF

(* 段 8：出口映射（R191） *)
eState := _eState;                                                               (* 状态出口 / State outlet *)
eCause := _eCause;                                                               (* 成因出口 / Cause outlet *)
bError := _bFault;                                                               (* 故障标志镜像 / Fault mirror *)
END_FUNCTION_BLOCK
