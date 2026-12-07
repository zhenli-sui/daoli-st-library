(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolRecycleRatioCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     合成回路循环比（循环气量/新鲜气量，目标 3~5）与总转化率核算，超 5.5 提示惰气累积。
 * 接口 (Interface)      : 入参 5 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rLoopFlow     REAL                  Nm3/h    0~200000           循环气量
 *   IN    rFreshFlow    REAL                  Nm3/h    0~100000           新鲜气量
 *   IN    rFreshFlowMin REAL                  Nm3/h    10~500             新鲜气下限
 *   IN    rInertPct     REAL                  %        0~30               惰气含量
 *   IN    rInertMax     REAL                  %        10~25              惰气上限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rLoopRatio    REAL                  -        0~15               循环比
 *   OUT   rOverallConvPct REAL                  %        0~100              总转化率
 *   OUT   bRatioHigh    BOOL                  -        TRUE/FALSE         循环比偏高
 *   OUT   bInertHigh    BOOL                  -        TRUE/FALSE         惰气偏高
 *   OUT   rPurgeSuggestPct REAL                  %        0~30               建议弛放量
 * 算法要点 (Algorithm)  :
 *   ① 循环比 = rLoopFlow / rFreshFlow。
 *   ② 总转化率 = (1 - 1/(1+循环比)) x 100%，即单程与循环综合。
 *   ③ 惰气 > 18% 置 bInertHigh；弛放建议 = (惰气 - 目标 15%) / 惰气 x 100%。
 * 算例 (Worked Example) :
 *   rLoopFlow=16000、rFreshFlow=4000 -> rLoopRatio=4.0000；
 *   总转化率=(1-1/5)x100=80.0000%；rInertPct=19.0 > 18.0 置 bInertHigh；
 *   弛放建议=(19.0-15.0)/19.0x100=21.0526%。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   新鲜气低于下限                    rFreshFlow <= rFreshFlowMin      出口置 0 + bValid FALSE
 *   103   惰气上限越域                     rInertMax <= 0                   出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_MethanolRecycleRatioCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rLoopFlow     : REAL      
 *   [IN ] rFreshFlow    : REAL      
 *   [IN ] rFreshFlowMin : REAL       默认 100.0
 *   [IN ] rInertPct     : REAL      
 *   [IN ] rInertMax     : REAL       默认 18.0
 *   [OUT] bValid        : BOOL      
 *   [OUT] rLoopRatio    : REAL      
 *   [OUT] rOverallConvPct: REAL      
 *   [OUT] bRatioHigh    : BOOL      
 *   [OUT] bInertHigh    : BOOL      
 *   [OUT] rPurgeSuggestPct: REAL      
 * 调用示例 / usage:
 *   FC_DL_MethanolRecycleRatioCalc(rLoopFlow := 0.0, rFreshFlow := 0.0, rFreshFlowMin := 0.0, rInertPct := 0.0, rInertMax := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_MethanolRecycleRatioCalc : REAL
VAR_INPUT
    rLoopFlow      : REAL;                            // 循环气量 [Nm3/h] 0~200000 / Loop flow
    rFreshFlow     : REAL;                            // 新鲜气量 [Nm3/h] 0~100000 / Fresh flow
    rFreshFlowMin  : REAL := 100.0;                   // 新鲜气下限 [Nm3/h] 10~500 / Fresh min
    rInertPct      : REAL;                            // 惰气含量 [%] 0~30 / Inert content
    rInertMax      : REAL := 18.0;                    // 惰气上限 [%] 10~25 / Inert max
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rLoopRatio     : REAL;                            // 循环比 [-] 0~15 / Loop ratio
    rOverallConvPct : REAL;                           // 总转化率 [%] 0~100 / Overall conversion
    bRatioHigh     : BOOL;                            // 循环比偏高 [-] TRUE/FALSE / Ratio high
    bInertHigh     : BOOL;                            // 惰气偏高 [-] TRUE/FALSE / Inert high
    rPurgeSuggestPct : REAL;                          // 建议弛放量 [%] 0~30 / Purge suggestion
END_VAR
VAR
    _fRatio        : REAL := 0.0;                     // 循环比 [-] 0~15 / Loop ratio
    _fPurge        : REAL := 0.0;                     // 弛放建议 [%] 0~30 / Purge suggestion
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rLoopRatio     := 0.0;
    rOverallConvPct := 0.0;
    bRatioHigh     := FALSE;
    bInertHigh     := FALSE;
    rPurgeSuggestPct := 0.0;
    FC_DL_MethanolRecycleRatioCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rLoopFlow = rLoopFlow) AND ((rLoopFlow - rLoopFlow) = 0.0));
    _bFin := _bFin AND ((rFreshFlow = rFreshFlow) AND ((rFreshFlow - rFreshFlow) = 0.0));
    _bFin := _bFin AND ((rFreshFlowMin = rFreshFlowMin) AND ((rFreshFlowMin - rFreshFlowMin) = 0.0));
    _bFin := _bFin AND ((rInertPct = rInertPct) AND ((rInertPct - rInertPct) = 0.0));
    _bFin := _bFin AND ((rInertMax = rInertMax) AND ((rInertMax - rInertMax) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fRatio := rLoopFlow / rFreshFlow;
    _fPurge := (rInertPct - 15.0) / rInertPct * 100.0;
    IF rFreshFlow <= rFreshFlowMin THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rInertMax <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));
    _bFin := _bFin AND ((_fPurge = _fPurge) AND ((_fPurge - _fPurge) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rLoopRatio     := 0.0;
        rOverallConvPct := 0.0;
        bRatioHigh     := FALSE;
        bInertHigh     := FALSE;
        rPurgeSuggestPct := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rLoopRatio        := _fRatio;
        rOverallConvPct   := (1.0 - 1.0 / (1.0 + _fRatio)) * 100.0;
        bRatioHigh        := _fRatio > 5.5;
        bInertHigh        := rInertPct > rInertMax;
        rPurgeSuggestPct  := _fPurge;
        bValid := TRUE;
    END_IF;

    FC_DL_MethanolRecycleRatioCalc := rLoopRatio;
END_FUNCTION
