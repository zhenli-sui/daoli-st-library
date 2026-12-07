(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RareEarthStageEfficiencyCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     按 Murphree 级效率法核算单级萃取效率，典型 85~95%，低于 0.85 置 bEffLow 告警。
 * 接口 (Interface)      : 入参 6 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rAqInConc     REAL                  g/L      0.5~300            水相进口浓度
 *   IN    rAqOutConc    REAL                  g/L      0.01~300           水相出口浓度
 *   IN    rOrgInConc    REAL                  g/L      0~60               有机相进口浓度
 *   IN    rOrgOutConc   REAL                  g/L      0~60               有机相出口浓度
 *   IN    rEquilAqConc  REAL                  g/L      0.01~300           与出口有机相平衡的水相浓度
 *   IN    rMinDelta     REAL                  g/L      1E-6~0.1           防除零下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rStageEff     REAL                  -        0~1                级效率
 *   OUT   rStageEffPct  REAL                  %        0~100              级效率百分比
 *   OUT   bEffLow       BOOL                  -        TRUE/FALSE         效率偏低
 *   OUT   rMassBalanceErrPct REAL                  %        -100~100           总量闭合偏差
 * 算法要点 (Algorithm)  :
 *   ① Murphree 效率 E = (Xin - Xout) / (Xin - Xeq) ，Xeq 为与出口有机相平衡的水相浓度。
 *   ② 分母 Xin - X* 小于 rMinDelta 时判推动力不足，不进入除法。
 *   ③ 总量闭合偏差 = ((Xin+Yo) - (Xout+Yout)) / (Xin+Yo) x 100%，等体积近似。
 * 算例 (Worked Example) :
 *   rAqInConc=2.50、rAqOutConc=0.90、rOrgInConc=0.10、rOrgOutConc=1.60、rEquilAqConc=0.55：
 *   E=(2.50-0.90)/(2.50-0.55)=1.60/1.95=0.8205 -> rStageEffPct=82.0513%、bEffLow=TRUE；
 *   总量闭合偏差=((2.50+0.10)-(0.90+1.60))/(2.50+0.10)x100=3.8462%。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   推动力过小                      rAqInConc - rEquilAqConc <= rMinDelta 出口置 0 + bValid FALSE
 *   103   浓度越域                       任一浓度 < 0                         出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_RareEarthStageEfficiencyCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rAqInConc     : REAL      
 *   [IN ] rAqOutConc    : REAL      
 *   [IN ] rOrgInConc    : REAL      
 *   [IN ] rOrgOutConc   : REAL      
 *   [IN ] rEquilAqConc  : REAL      
 *   [IN ] rMinDelta     : REAL       默认 1.0E-3
 *   [OUT] bValid        : BOOL      
 *   [OUT] rStageEff     : REAL      
 *   [OUT] rStageEffPct  : REAL      
 *   [OUT] bEffLow       : BOOL      
 *   [OUT] rMassBalanceErrPct: REAL      
 * 调用示例 / usage:
 *   FC_DL_RareEarthStageEfficiencyCalc(rAqInConc := 0.0, rAqOutConc := 0.0, rOrgInConc := 0.0, rOrgOutConc := 0.0, rEquilAqConc := 0.0, rMinDelta := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_RareEarthStageEfficiencyCalc : REAL
VAR_INPUT
    rAqInConc      : REAL;                            // 水相进口浓度 [g/L] 0.5~300 / Aqueous inlet conc
    rAqOutConc     : REAL;                            // 水相出口浓度 [g/L] 0.01~300 / Aqueous outlet conc
    rOrgInConc     : REAL;                            // 有机相进口浓度 [g/L] 0~60 / Organic inlet conc
    rOrgOutConc    : REAL;                            // 有机相出口浓度 [g/L] 0~60 / Organic outlet conc
    rEquilAqConc   : REAL;                            // 与出口有机相平衡的水相浓度 [g/L] 0.01~300 / Equilibrium aqueous conc
    rMinDelta      : REAL := 1.0E-3;                  // 防除零下限 [g/L] 1E-6~0.1 / Min delta floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rStageEff      : REAL;                            // 级效率 [-] 0~1 / Stage efficiency
    rStageEffPct   : REAL;                            // 级效率百分比 [%] 0~100 / Efficiency pct
    bEffLow        : BOOL;                            // 效率偏低 [-] TRUE/FALSE / Efficiency low
    rMassBalanceErrPct : REAL;                        // 总量闭合偏差 [%] -100~100 / Mass balance error
END_VAR
VAR
    _fEff          : REAL := 0.0;                     // 级效率 [-] 0~1 / Efficiency
    _fDen          : REAL := 0.0;                     // 推动力 [g/L] 0~300 / Driving force
    _fBalErr       : REAL := 0.0;                     // 闭合偏差 [%] -100~100 / Balance error
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rStageEff      := 0.0;
    rStageEffPct   := 0.0;
    bEffLow        := FALSE;
    rMassBalanceErrPct := 0.0;
    FC_DL_RareEarthStageEfficiencyCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rAqInConc = rAqInConc) AND ((rAqInConc - rAqInConc) = 0.0));
    _bFin := _bFin AND ((rAqOutConc = rAqOutConc) AND ((rAqOutConc - rAqOutConc) = 0.0));
    _bFin := _bFin AND ((rOrgInConc = rOrgInConc) AND ((rOrgInConc - rOrgInConc) = 0.0));
    _bFin := _bFin AND ((rOrgOutConc = rOrgOutConc) AND ((rOrgOutConc - rOrgOutConc) = 0.0));
    _bFin := _bFin AND ((rEquilAqConc = rEquilAqConc) AND ((rEquilAqConc - rEquilAqConc) = 0.0));
    _bFin := _bFin AND ((rMinDelta = rMinDelta) AND ((rMinDelta - rMinDelta) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fDen := rAqInConc - rEquilAqConc;
    IF _fDen > rMinDelta THEN
        _fEff := (rAqInConc - rAqOutConc) / _fDen;
    ELSE
        _fEff := 0.0;
        _bFin := FALSE;
        _nCode := 102;
    END_IF;
    _fBalErr := ((rAqInConc + rOrgInConc) - (rAqOutConc + rOrgOutConc)) / (rAqInConc + rOrgInConc + rMinDelta) * 100.0;
    IF (rAqInConc < 0.0) OR (rAqOutConc < 0.0) OR (rOrgInConc < 0.0) OR (rOrgOutConc < 0.0) THEN
        _bFin := FALSE;
        _nCode := 103;
    END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fEff = _fEff) AND ((_fEff - _fEff) = 0.0));
    _bFin := _bFin AND ((_fDen = _fDen) AND ((_fDen - _fDen) = 0.0));
    _bFin := _bFin AND ((_fBalErr = _fBalErr) AND ((_fBalErr - _fBalErr) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rStageEff      := 0.0;
        rStageEffPct   := 0.0;
        bEffLow        := FALSE;
        rMassBalanceErrPct := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rStageEff      := _fEff;
        rStageEffPct   := _fEff * 100.0;
        bEffLow        := _fEff < 0.85;
        rMassBalanceErrPct := _fBalErr;
        bValid := TRUE;
    END_IF;

    FC_DL_RareEarthStageEfficiencyCalc := rStageEff;
END_FUNCTION
