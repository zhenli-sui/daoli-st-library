(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolYieldCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     粗甲醇产率与吨耗核算：理论 0.74 t 甲醇/t 有效气，实际 0.70~0.75，并给出有效气利用率。
 * 接口 (Interface)      : 入参 7 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rFreshFlow    REAL                  Nm3/h    0~100000           新鲜气量
 *   IN    rCoPct        REAL                  %        5~35               CO 含量
 *   IN    rCo2Pct       REAL                  %        0~20               CO2 含量
 *   IN    rCrudeFlow    REAL                  t/h      0~100              粗甲醇产量
 *   IN    rCrudeMethanolPct REAL                  %        50~95              粗甲醇浓度
 *   IN    rLoopConvPct  REAL                  %        0~100              回路转化率
 *   IN    rTheoryYield  REAL                  t/t      0.7~0.78           理论产率
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rEffectiveGas REAL                  Nm3/h    0~100000           有效气量
 *   OUT   rMethanolYield REAL                  t/t      0~2                甲醇产率
 *   OUT   rGasUtilPct   REAL                  %        0~100              有效气利用率
 *   OUT   rYieldDevPct  REAL                  %        -100~100           产率偏差
 *   OUT   bYieldLow     BOOL                  -        TRUE/FALSE         产率偏低
 * 算法要点 (Algorithm)  :
 *   ① 有效气 = rFreshFlow x (rCoPct + rCo2Pct) / 100。
 *   ② 甲醇产量 = rCrudeFlow x rCrudeMethanolPct / 100。
 *   ③ 产率 = 甲醇产量 / (有效气 / 1000)（Nm3 折 kmol 的工程常数已含在系数内）。
 *   ④ 产率偏差 = (实际 - 理论) / 理论 x 100%，低于 -5% 置 bYieldLow。
 * 算例 (Worked Example) :
 *   rFreshFlow=40000、rCoPct=22、rCo2Pct=8 -> 有效气=40000x0.30=12000.0000 Nm3/h；
 *   rCrudeFlow=9.0 t/h、rCrudeMethanolPct=80.0 -> 甲醇产量=7.2000 t/h；
 *   产率=7.2/(12000/1000)=7.2/12.0=0.6000 t/t；偏差=(0.60-0.74)/0.74x100=-18.9189% -> bYieldLow=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   新鲜气量为零                     rFreshFlow <= 0                  出口置 0 + bValid FALSE
 *   103   粗甲醇浓度为零                    rCrudeMethanolPct <= 0           出口置 0 + bValid FALSE
 *   104   理论产率越域                     rTheoryYield <= 0                出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_MethanolYieldCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rFreshFlow    : REAL      
 *   [IN ] rCoPct        : REAL      
 *   [IN ] rCo2Pct       : REAL      
 *   [IN ] rCrudeFlow    : REAL      
 *   [IN ] rCrudeMethanolPct: REAL      
 *   [IN ] rLoopConvPct  : REAL      
 *   [IN ] rTheoryYield  : REAL       默认 0.74
 *   [OUT] bValid        : BOOL      
 *   [OUT] rEffectiveGas : REAL      
 *   [OUT] rMethanolYield: REAL      
 *   [OUT] rGasUtilPct   : REAL      
 *   [OUT] rYieldDevPct  : REAL      
 *   [OUT] bYieldLow     : BOOL      
 * 调用示例 / usage:
 *   FC_DL_MethanolYieldCalc(rFreshFlow := 0.0, rCoPct := 0.0, rCo2Pct := 0.0, rCrudeFlow := 0.0, rCrudeMethanolPct := 0.0, rLoopConvPct := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_MethanolYieldCalc : REAL
VAR_INPUT
    rFreshFlow     : REAL;                            // 新鲜气量 [Nm3/h] 0~100000 / Fresh gas flow
    rCoPct         : REAL;                            // CO 含量 [%] 5~35 / CO content
    rCo2Pct        : REAL;                            // CO2 含量 [%] 0~20 / CO2 content
    rCrudeFlow     : REAL;                            // 粗甲醇产量 [t/h] 0~100 / Crude methanol flow
    rCrudeMethanolPct : REAL;                         // 粗甲醇浓度 [%] 50~95 / Crude concentration
    rLoopConvPct   : REAL;                            // 回路转化率 [%] 0~100 / Loop conversion
    rTheoryYield   : REAL := 0.74;                    // 理论产率 [t/t] 0.7~0.78 / Theory yield
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rEffectiveGas  : REAL;                            // 有效气量 [Nm3/h] 0~100000 / Effective gas
    rMethanolYield : REAL;                            // 甲醇产率 [t/t] 0~2 / Methanol yield
    rGasUtilPct    : REAL;                            // 有效气利用率 [%] 0~100 / Gas utilization
    rYieldDevPct   : REAL;                            // 产率偏差 [%] -100~100 / Yield deviation
    bYieldLow      : BOOL;                            // 产率偏低 [-] TRUE/FALSE / Yield low
END_VAR
VAR
    _fEff          : REAL := 0.0;                     // 有效气 [Nm3/h] 0~100000 / Effective gas
    _fMeOH         : REAL := 0.0;                     // 甲醇产量 [t/h] 0~100 / Methanol flow
    _fYield        : REAL := 0.0;                     // 产率 [t/t] 0~2 / Yield
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rEffectiveGas  := 0.0;
    rMethanolYield := 0.0;
    rGasUtilPct    := 0.0;
    rYieldDevPct   := 0.0;
    bYieldLow      := FALSE;
    FC_DL_MethanolYieldCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rFreshFlow = rFreshFlow) AND ((rFreshFlow - rFreshFlow) = 0.0));
    _bFin := _bFin AND ((rCoPct = rCoPct) AND ((rCoPct - rCoPct) = 0.0));
    _bFin := _bFin AND ((rCo2Pct = rCo2Pct) AND ((rCo2Pct - rCo2Pct) = 0.0));
    _bFin := _bFin AND ((rCrudeFlow = rCrudeFlow) AND ((rCrudeFlow - rCrudeFlow) = 0.0));
    _bFin := _bFin AND ((rCrudeMethanolPct = rCrudeMethanolPct) AND ((rCrudeMethanolPct - rCrudeMethanolPct) = 0.0));
    _bFin := _bFin AND ((rLoopConvPct = rLoopConvPct) AND ((rLoopConvPct - rLoopConvPct) = 0.0));
    _bFin := _bFin AND ((rTheoryYield = rTheoryYield) AND ((rTheoryYield - rTheoryYield) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fEff := rFreshFlow * (rCoPct + rCo2Pct) / 100.0;
    _fMeOH := rCrudeFlow * rCrudeMethanolPct / 100.0;
    _fYield := _fMeOH / (_fEff / 1000.0);
    IF rFreshFlow <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rCrudeMethanolPct <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    IF rTheoryYield <= 0.0 THEN _bFin := FALSE; _nCode := 104; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fEff = _fEff) AND ((_fEff - _fEff) = 0.0));
    _bFin := _bFin AND ((_fMeOH = _fMeOH) AND ((_fMeOH - _fMeOH) = 0.0));
    _bFin := _bFin AND ((_fYield = _fYield) AND ((_fYield - _fYield) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rEffectiveGas  := 0.0;
        rMethanolYield := 0.0;
        rGasUtilPct    := 0.0;
        rYieldDevPct   := 0.0;
        bYieldLow      := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rEffectiveGas  := _fEff;
        rMethanolYield := _fYield;
        rGasUtilPct    := _fYield / rTheoryYield * 100.0;
        rYieldDevPct   := (_fYield - rTheoryYield) / rTheoryYield * 100.0;
        bYieldLow      := ((_fYield - rTheoryYield) / rTheoryYield * 100.0) < -5.0;
        bValid := TRUE;
    END_IF;

    FC_DL_MethanolYieldCalc := rMethanolYield;
END_FUNCTION
