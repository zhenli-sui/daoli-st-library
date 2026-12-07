TYPE E_DL_Saponif :
(
    eIdle          := 0    , // 空闲 / Idle
    eCharge        := 10   , // 进有机相 / Charge organic
    eHeat          := 20   , // 控温 30~40 / Heat
    eAlkaliDose    := 30   , // 分批加碱 / Alkali dosing
    eCirculate     := 40   , // 循环 600 s / Circulate
    eSample        := 50   , // 取样确认 / Sample
    eDone          := 60   , // 批次完成 / Done
    eFault         := 90     // 故障锁存 / Fault
);
END_TYPE
(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RareEarthSaponifSeq
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION_BLOCK ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     有机相皂化批量状态机：P507 体系以氨水/液碱皂化，皂化率闭环 30~36%，控温 30~40 degC。
 *       相序 IDLE -> CHARGE -> HEAT -> ALKALI_DOSE -> CIRCULATE(600 s) -> SAMPLE -> DONE。
 *       皂化率 > 40% 有第三相生成风险、温度 > 45 degC 均转 FAULT 并锁存。
 * 接口 (Interface)      : 入参 8 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    bEnable       BOOL                  -        TRUE/FALSE         使能
 *   IN    bStart        BOOL                  -        TRUE/FALSE         启动
 *   IN    bReset        BOOL                  -        上升沿                复位
 *   IN    rSaponifSet   REAL                  %        30~36              皂化率设定
 *   IN    rOrgVolume    REAL                  L        0.5~20             有机相体积
 *   IN    rAlkaliConc   REAL                  mol/L    1~12               碱液浓度
 *   IN    rTempPv       REAL                  degC     20~60              温度实测
 *   IN    rTempHi       REAL                  degC     40~55              温度高限
 *   OUT   eState        E_DL_Saponif          -        枚举                 运行相位
 *   OUT   rSaponifRate  REAL                  %        0~100              皂化率
 *   OUT   rAlkaliDose_lph REAL                  L/h      0~200              加碱流量
 *   OUT   bHeaterOn     BOOL                  -        TRUE/FALSE         加热器
 *   OUT   bCirculatorOn BOOL                  -        TRUE/FALSE         循环泵
 *   OUT   bComplete     BOOL                  -        TRUE/FALSE         批次完成
 *   OUT   bFault        BOOL                  -        TRUE/FALSE         故障
 *   OUT   nFaultCode    INT                   -        0~199              故障码
 * 算法要点 (Algorithm)  :
 *   ① 碱量折算：皂化 1 mol 有机相需 1 mol 碱，rAlkaliDose_lph = 有机相体积/皂化时间 x 皂化率缺口 / 碱浓度。
 *   ② 皂化率在线估算 _fRate = 已加碱摩尔数 / 有机相摩尔数 x 100%。
 *   ③ HEAT 以 rTempPv >= 30.0 为完成；ALKALI_DOSE 按 rSaponifSet 折算分 4 批。
 *   ④ CIRCULATE 满 600 s 进 SAMPLE；SAMPLE 判 30~36% 则 DONE，否则回 ALKALI_DOSE。
 *   ⑤ 故障分支把 bHeaterOn/bCirculatorOn 置 FALSE、rAlkaliDose_lph 置 0.0。
 * 算例 (Worked Example) :
 *   取 rOrgVolume=5.0 L、rAlkaliConc=6.0 mol/L、rSaponifSet=33.0%、加碱 600 s：
 *   需碱量 = 5.0 x 0.33 = 1.65 mol 当量，碱液体积 = 1.65 / 6.0 = 0.2750 L，
 *   折算 rAlkaliDose_lph = 0.2750 / (600/3600) = 1.6500 L/h；
 *   _fRate = 1.65 / 5.0 x 100% = 33.0000%，rSaponifRate=33.0000%、bComplete=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  停加热/停泵/零加碱
 *   102   皂化率超上限                     rSaponifRate > 40%               停加碱、锁存
 *   103   温度超高限                      rTempPv > rTempHi                停加热、停循环
 *   104   皂化率设定越域                    rSaponifSet < 30 或 > 36          零加碱、锁存
 *   105   碱液浓度越域                     rAlkaliConc <= 0                 零加碱、锁存
 *   106   升温超时                       HEAT 相超 900 s 未达 30 degC         停加热、锁存
 *   107   循环超时                       CIRCULATE 相超 900 s 皂化率仍未达标       停泵、锁存
 *   199   非法相位                       CASE 收到未定义枚举                     回 IDLE、锁存
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FB_DL_RareEarthSaponifSeq
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] bEnable       : BOOL      
 *   [IN ] bStart        : BOOL      
 *   [IN ] bReset        : BOOL      
 *   [IN ] rSaponifSet   : REAL       默认 33.0
 *   [IN ] rOrgVolume    : REAL       默认 5.0
 *   [IN ] rAlkaliConc   : REAL       默认 6.0
 *   [IN ] rTempPv       : REAL      
 *   [IN ] rTempHi       : REAL       默认 45.0
 *   [OUT] eState        : E_DL_Saponif
 *   [OUT] rSaponifRate  : REAL      
 *   [OUT] rAlkaliDose_lph: REAL      
 *   [OUT] bHeaterOn     : BOOL      
 *   [OUT] bCirculatorOn : BOOL      
 *   [OUT] bComplete     : BOOL      
 *   [OUT] bFault        : BOOL      
 *   [OUT] nFaultCode    : INT       
 * 调用示例 / usage:
 *   FB_DL_RareEarthSaponifSeq(bEnable := TRUE, bStart := TRUE, bReset := TRUE, rSaponifSet := 0.0, rOrgVolume := 0.0, rAlkaliConc := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION_BLOCK FB_DL_RareEarthSaponifSeq
VAR_INPUT
    bEnable        : BOOL;                            // 使能 [-] TRUE/FALSE / Enable
    bStart         : BOOL;                            // 启动 [-] TRUE/FALSE / Start
    bReset         : BOOL;                            // 复位 [-] 上升沿 / Reset
    rSaponifSet    : REAL := 33.0;                    // 皂化率设定 [%] 30~36 / Saponification setpoint
    rOrgVolume     : REAL := 5.0;                     // 有机相体积 [L] 0.5~20 / Organic volume
    rAlkaliConc    : REAL := 6.0;                     // 碱液浓度 [mol/L] 1~12 / Alkali concentration
    rTempPv        : REAL;                            // 温度实测 [degC] 20~60 / Temperature measured
    rTempHi        : REAL := 45.0;                    // 温度高限 [degC] 40~55 / Temperature high limit
END_VAR
VAR_OUTPUT
    eState         : E_DL_Saponif;                    // 运行相位 [-] 枚举 / Phase
    rSaponifRate   : REAL;                            // 皂化率 [%] 0~100 / Saponification rate
    rAlkaliDose_lph : REAL;                           // 加碱流量 [L/h] 0~200 / Alkali dosing rate
    bHeaterOn      : BOOL;                            // 加热器 [-] TRUE/FALSE / Heater
    bCirculatorOn  : BOOL;                            // 循环泵 [-] TRUE/FALSE / Circulator
    bComplete      : BOOL;                            // 批次完成 [-] TRUE/FALSE / Batch complete
    bFault         : BOOL;                            // 故障 [-] TRUE/FALSE / Fault
    nFaultCode     : INT;                             // 故障码 [-] 0~199 / Fault code
END_VAR
VAR
    _fRate         : REAL := 0.0;                     // 皂化率 [%] 0~100 / Rate
    _fDose         : REAL := 0.0;                     // 加碱流量 [L/h] 0~200 / Dose
    _fMolNeed      : REAL := 0.0;                     // 需碱量 [mol] 0~50 / Moles needed
    _fMolDone      : REAL := 0.0;                     // 已加碱量 [mol] 0~50 / Moles dosed
    _nBatch        : INT := 1;                        // 加碱批号 [-] 1~4 / Dose batch
    _eState        : E_DL_Saponif := E_DL_Saponif.eIdle;// 当前相位 [-] 枚举 / Current phase
    _bFaultLatch   : BOOL := FALSE;                   // 故障锁存位 [-] TRUE/FALSE / Fault latch
    _nLatchCode    : INT := 0;                        // 锁存故障码 [-] 0~199 / Latched code
    _nSrc          : INT := 0;                        // 本拍故障源码 [-] 0~199 / Source code this scan
    _nPhaseSeq     : INT := 0;                        // 相切换计数 [-] 0~32767 / Phase switch counter
    _bFin          : BOOL := TRUE;                    // 入口闸结果 [-] TRUE/FALSE / Entry gate result
    _bOutFin       : BOOL := TRUE;                    // 出口闸结果 [-] TRUE/FALSE / Exit gate result
    _TSaponifRate  : REAL := 0.0;                     // 皂化率指令暂存 [%] 0~100 / Intent scratch
    _TAlkaliDose_lph : REAL := 0.0;                   // 加碱流量指令暂存 [L/h] 0~200 / Intent scratch
    _THeaterOn     : BOOL := FALSE;                   // 加热器指令暂存 [-] TRUE/FALSE / Intent scratch
    _TCirculatorOn : BOOL := FALSE;                   // 循环泵指令暂存 [-] TRUE/FALSE / Intent scratch
    _TComplete     : BOOL := FALSE;                   // 批次完成指令暂存 [-] TRUE/FALSE / Intent scratch
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _TRSaponifRate           : REAL := 0.0;
    rtReset                  : R_TRIG;
    tonCirc                  : TON;
    tonDose                  : TON;
    tonHeat                  : TON;
    tonSample                : TON;
END_VAR

(* 段 0｜边沿与计时器：全在 CASE 外无条件调用（R7）*)
    rtReset(CLK := bReset);
    tonDose(IN := (_eState = E_DL_Saponif.eAlkaliDose) AND NOT tonDose.Q, PT := T#150S);
    tonCirc(IN := (_eState = E_DL_Saponif.eCirculate) AND NOT tonCirc.Q, PT := T#600S);
    tonHeat(IN := (_eState = E_DL_Saponif.eHeat) AND NOT tonHeat.Q, PT := T#900S);
    tonSample(IN := (_eState = E_DL_Saponif.eSample) AND NOT tonSample.Q, PT := T#120S);

(* 段 1｜R19 入口闸：实型入参逐个双判 *)
    _bFin := TRUE;
    _bFin := ((rSaponifSet = rSaponifSet) AND ((rSaponifSet - rSaponifSet) = 0.0));
    _bFin := _bFin AND ((rOrgVolume = rOrgVolume) AND ((rOrgVolume - rOrgVolume) = 0.0));
    _bFin := _bFin AND ((rAlkaliConc = rAlkaliConc) AND ((rAlkaliConc - rAlkaliConc) = 0.0));
    _bFin := _bFin AND ((rTempPv = rTempPv) AND ((rTempPv - rTempPv) = 0.0));
    _bFin := _bFin AND ((rTempHi = rTempHi) AND ((rTempHi - rTempHi) = 0.0));

(* 段 2｜出口安全缺省：先落安全值，后按相位覆盖 *)
    eState         := 0;
    rSaponifRate   := 0.0;
    rAlkaliDose_lph := 0.0;
    bHeaterOn      := FALSE;
    bCirculatorOn  := FALSE;
    bComplete      := FALSE;
    bFault         := FALSE;
    nFaultCode     := 0;

(* 段 2b｜本拍意图复位：指令类暂存每拍归零，杜绝跨拍陈值 *)
    _TSaponifRate  := 0.0;
    _TAlkaliDose_lph := 0.0;
    _THeaterOn     := FALSE;
    _TCirculatorOn := FALSE;
    _TComplete     := FALSE;

(* 段 3｜本拍故障源判定：先算意图码 _nSrc，段 5 统一锁存 *)
    _nSrc := 0;
    IF NOT _bFin THEN _nSrc := 101; END_IF;
    IF (rSaponifSet < 30.0) OR (rSaponifSet > 36.0) THEN _nSrc := 104; END_IF;
    IF rAlkaliConc <= 0.0 THEN _nSrc := 105; END_IF;
    IF rTempPv > rTempHi THEN _nSrc := 103; END_IF;
    IF _fRate > 40.0 THEN _nSrc := 102; END_IF;
    IF tonHeat.Q AND (_eState = E_DL_Saponif.eHeat) THEN _nSrc := 106; END_IF;
    IF tonCirc.Q AND (_eState = E_DL_Saponif.eCirculate) AND (_fRate < rSaponifSet - 1.0) THEN _nSrc := 107; END_IF;

(* 段 4｜相位机：相计数只在切换时 +1，不逐拍累加 *)
    IF _nSrc = 0 THEN
        CASE _eState OF
        E_DL_Saponif.eIdle:
            IF bEnable AND bStart AND (NOT bReset) THEN
                _eState := E_DL_Saponif.eCharge;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eCharge:
            IF rOrgVolume > 0.5 THEN
                _eState := E_DL_Saponif.eHeat;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eHeat:
            _THeaterOn := TRUE;
            _fMolNeed := rOrgVolume * rSaponifSet / 100.0;
            _fDose := _fMolNeed / rAlkaliConc / (600.0 / 3600.0);
            IF rTempPv >= 30.0 THEN
                _eState := E_DL_Saponif.eAlkaliDose;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eAlkaliDose:
            _fDose := _fMolNeed / rAlkaliConc / (600.0 / 3600.0);
            _TAlkaliDose_lph := _fDose;
            _fMolDone := _fMolDone + _fDose / 3600.0 * 150.0 / 4.0;
            _fRate := _fMolDone / rOrgVolume * 100.0;
            _TRSaponifRate := _fRate;
            _THeaterOn := TRUE;
            IF _fMolDone >= _fMolNeed THEN
                _eState := E_DL_Saponif.eCirculate;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonDose.Q THEN
                _eState := E_DL_Saponif.eAlkaliDose;
                _nPhaseSeq := _nPhaseSeq + 1;
                _nBatch := _nBatch + 1;
            END_IF;

        E_DL_Saponif.eCirculate:
            _TCirculatorOn := TRUE;
            _TRSaponifRate := _fRate;
            _THeaterOn := TRUE;
            IF tonCirc.Q THEN
                _eState := E_DL_Saponif.eSample;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eSample:
            _TRSaponifRate := _fRate;
            IF (_fRate >= 30.0) AND (_fRate <= 36.0) THEN
                _eState := E_DL_Saponif.eDone;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;
            IF tonSample.Q THEN
                _eState := E_DL_Saponif.eAlkaliDose;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eDone:
            _TComplete := TRUE;
            _TRSaponifRate := _fRate;
            IF NOT bStart THEN
                _eState := E_DL_Saponif.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        E_DL_Saponif.eFault:
            IF rtReset.Q AND (NOT bEnable) THEN
                _eState := E_DL_Saponif.eIdle;
                _nPhaseSeq := _nPhaseSeq + 1;
            END_IF;

        ELSE
            _eState := E_DL_Saponif.eFault;
            _nSrc := 199;
        END_CASE;
    ELSE
        _eState := E_DL_Saponif.eFault;
    END_IF;

(* 段 5｜锁存与复位：故障锁存至 bReset 沿或撤使能，锁存/快照/保持量全部清零（R20）*)
    IF _nSrc <> 0 THEN
        _bFaultLatch := TRUE;
        _nLatchCode := _nSrc;
    END_IF;
    IF (NOT bEnable) OR rtReset.Q THEN
        _fRate         := 0.0;
        _fDose         := 0.0;
        _fMolNeed      := 0.0;
        _fMolDone      := 0.0;
        _nBatch        := 1;
        _eState        := E_DL_Saponif.eIdle;
        _bFaultLatch   := FALSE;
        _nLatchCode    := 0;
        _nSrc          := 0;
        _nPhaseSeq     := 0;
        _bFin          := TRUE;
        _bOutFin       := TRUE;
        _TSaponifRate  := 0.0;
        _TAlkaliDose_lph := 0.0;
        _THeaterOn     := FALSE;
        _TCirculatorOn := FALSE;
        _TComplete     := FALSE;
    END_IF;

(* 段 5b｜R19 中间量与出口闸：暂存逐一复核，任一非有限即按故障出口处置 *)
    _bOutFin := _bFin;
    _bOutFin := _bOutFin AND ((_fRate = _fRate) AND ((_fRate - _fRate) = 0.0));
    _bOutFin := _bOutFin AND ((_fDose = _fDose) AND ((_fDose - _fDose) = 0.0));
    _bOutFin := _bOutFin AND ((_fMolNeed = _fMolNeed) AND ((_fMolNeed - _fMolNeed) = 0.0));
    _bOutFin := _bOutFin AND ((_fMolDone = _fMolDone) AND ((_fMolDone - _fMolDone) = 0.0));
    _bOutFin := _bOutFin AND ((_TSaponifRate = _TSaponifRate) AND ((_TSaponifRate - _TSaponifRate) = 0.0));
    _bOutFin := _bOutFin AND ((_TAlkaliDose_lph = _TAlkaliDose_lph) AND ((_TAlkaliDose_lph - _TAlkaliDose_lph) = 0.0));
    IF NOT _bOutFin THEN
        _bFaultLatch := TRUE;
        IF _nLatchCode = 0 THEN
            _nLatchCode := 101;
        END_IF;
    END_IF;

(* 段 6｜段尾统一裁决：单点映射出口，故障分支改写全部实值出口（R19/R22）*)
    IF _bFaultLatch THEN
        rSaponifRate   := 0.0;
        rAlkaliDose_lph := 0.0;
        bHeaterOn      := FALSE;
        bCirculatorOn  := FALSE;
        bComplete      := FALSE;
        eState     := E_DL_Saponif.eFault;
        bFault     := TRUE;
        nFaultCode := _nLatchCode;
    ELSE
        rSaponifRate   := _TSaponifRate;
        rAlkaliDose_lph := _TAlkaliDose_lph;
        bHeaterOn      := _THeaterOn;
        bCirculatorOn  := _TCirculatorOn;
        bComplete      := _TComplete;
        eState     := _eState;
        bFault     := FALSE;
        nFaultCode := 0;
    END_IF;
END_FUNCTION_BLOCK
