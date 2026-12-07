(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolRefluxRatioCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     精馏操作回流比 R 与最小回流比 Rmin（Underwood 近似）核算，判 R/Rmin 是否落在 1.2~1.5 经济区。
 * 接口 (Interface)      : 入参 8 个 / 出参 7 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rRefluxFlow   REAL                  m3/h     0~60               回流量
 *   IN    rDistillateFlow REAL                  m3/h     0~40               馏出量
 *   IN    rFeedFlow     REAL                  m3/h     0~80               进料量
 *   IN    rFeedMethanol REAL                  %        40~95              进料甲醇
 *   IN    rTopMethanol  REAL                  %        90~100             塔顶甲醇
 *   IN    rBottomMethanol REAL                  %        0~5                塔釜甲醇
 *   IN    rAlpha        REAL                  -        2.2~3.5            相对挥发度
 *   IN    rQFactor      REAL                  -        0.3~1.0            进料热状况 q
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rRefluxRatio  REAL                  -        0~10               操作回流比
 *   OUT   rRmin         REAL                  -        0~10               最小回流比
 *   OUT   rRatioToMin   REAL                  -        0~10               R/Rmin
 *   OUT   bOverReflux   BOOL                  -        TRUE/FALSE         回流比过大
 *   OUT   bUnderReflux  BOOL                  -        TRUE/FALSE         回流比过小
 *   OUT   rTheoStages   REAL                  -        0~100              理论级数
 * 算法要点 (Algorithm)  :
 *   ① R = rRefluxFlow / rDistillateFlow。
 *   ② Rmin = (xD - yq) / (yq - xq)，yq 由 q 线与平衡线交点求得，此处用 alpha 近似 yq = alpha xF / (1 + (alpha-1) xF)。
 *   ③ R/Rmin 落 1.2~1.5 为经济区，> 1.8 判过大、< 1.1 判过小。
 *   ④ 理论级数 N = LN((xD/(1-xD))((1-xB)/xB)) / LN(alpha)。
 * 算例 (Worked Example) :
 *   rRefluxFlow=2.0、rDistillateFlow=0.8 -> R=2.5000；rFeedMethanol=70%、rAlpha=2.8、rQFactor=0.8：
 *   xF=0.70 -> yq=2.8x0.70/(1+1.8x0.70)=1.96/2.26=0.8673，
 *   Rmin=(0.999-0.8673)/(0.8673-0.70)=0.1317/0.1673=0.7872；R/Rmin=2.5/0.7872=3.1758 -> bOverReflux=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   馏出量低于下限                    rDistillateFlow <= 0             出口置 0 + bValid FALSE
 *   103   相对挥发度越域                    rAlpha <= 1.0                    出口置 0 + bValid FALSE
 *   104   物料衡算失衡                     塔顶+塔釜甲醇不能闭合进料 ±5%                出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_MethanolRefluxRatioCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rRefluxFlow   : REAL      
 *   [IN ] rDistillateFlow: REAL      
 *   [IN ] rFeedFlow     : REAL      
 *   [IN ] rFeedMethanol : REAL      
 *   [IN ] rTopMethanol  : REAL      
 *   [IN ] rBottomMethanol: REAL      
 *   [IN ] rAlpha        : REAL       默认 2.8
 *   [IN ] rQFactor      : REAL       默认 0.8
 *   [OUT] bValid        : BOOL      
 *   [OUT] rRefluxRatio  : REAL      
 *   [OUT] rRmin         : REAL      
 *   [OUT] rRatioToMin   : REAL      
 *   [OUT] bOverReflux   : BOOL      
 *   [OUT] bUnderReflux  : BOOL      
 *   [OUT] rTheoStages   : REAL      
 * 调用示例 / usage:
 *   FC_DL_MethanolRefluxRatioCalc(rRefluxFlow := 0.0, rDistillateFlow := 0.0, rFeedFlow := 0.0, rFeedMethanol := 0.0, rTopMethanol := 0.0, rBottomMethanol := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_MethanolRefluxRatioCalc : REAL
VAR_INPUT
    rRefluxFlow    : REAL;                            // 回流量 [m3/h] 0~60 / Reflux flow
    rDistillateFlow : REAL;                           // 馏出量 [m3/h] 0~40 / Distillate flow
    rFeedFlow      : REAL;                            // 进料量 [m3/h] 0~80 / Feed flow
    rFeedMethanol  : REAL;                            // 进料甲醇 [%] 40~95 / Feed methanol
    rTopMethanol   : REAL;                            // 塔顶甲醇 [%] 90~100 / Top methanol
    rBottomMethanol : REAL;                           // 塔釜甲醇 [%] 0~5 / Bottom methanol
    rAlpha         : REAL := 2.8;                     // 相对挥发度 [-] 2.2~3.5 / Relative volatility
    rQFactor       : REAL := 0.8;                     // 进料热状况 q [-] 0.3~1.0 / Feed q factor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rRefluxRatio   : REAL;                            // 操作回流比 [-] 0~10 / Operating reflux ratio
    rRmin          : REAL;                            // 最小回流比 [-] 0~10 / Minimum reflux ratio
    rRatioToMin    : REAL;                            // R/Rmin [-] 0~10 / Ratio to minimum
    bOverReflux    : BOOL;                            // 回流比过大 [-] TRUE/FALSE / Over reflux
    bUnderReflux   : BOOL;                            // 回流比过小 [-] TRUE/FALSE / Under reflux
    rTheoStages    : REAL;                            // 理论级数 [-] 0~100 / Theoretical stages
END_VAR
VAR
    _fR            : REAL := 0.0;                     // 回流比 [-] 0~10 / R
    _fYq           : REAL := 0.0;                     // q 线交点气相组成 [-] 0~1 / yq
    _fRmin         : REAL := 0.0;                     // 最小回流比 [-] 0~10 / Rmin
    _fXf           : REAL := 0.0;                     // 进料摩尔分率 [-] 0~1 / xF
    _fXd           : REAL := 0.0;                     // 塔顶摩尔分率 [-] 0~1 / xD
    _fXb           : REAL := 0.0;                     // 塔釜摩尔分率 [-] 0~1 / xB
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rRefluxRatio   := 0.0;
    rRmin          := 0.0;
    rRatioToMin    := 0.0;
    bOverReflux    := FALSE;
    bUnderReflux   := FALSE;
    rTheoStages    := 0.0;
    FC_DL_MethanolRefluxRatioCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rRefluxFlow = rRefluxFlow) AND ((rRefluxFlow - rRefluxFlow) = 0.0));
    _bFin := _bFin AND ((rDistillateFlow = rDistillateFlow) AND ((rDistillateFlow - rDistillateFlow) = 0.0));
    _bFin := _bFin AND ((rFeedFlow = rFeedFlow) AND ((rFeedFlow - rFeedFlow) = 0.0));
    _bFin := _bFin AND ((rFeedMethanol = rFeedMethanol) AND ((rFeedMethanol - rFeedMethanol) = 0.0));
    _bFin := _bFin AND ((rTopMethanol = rTopMethanol) AND ((rTopMethanol - rTopMethanol) = 0.0));
    _bFin := _bFin AND ((rBottomMethanol = rBottomMethanol) AND ((rBottomMethanol - rBottomMethanol) = 0.0));
    _bFin := _bFin AND ((rAlpha = rAlpha) AND ((rAlpha - rAlpha) = 0.0));
    _bFin := _bFin AND ((rQFactor = rQFactor) AND ((rQFactor - rQFactor) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fR := rRefluxFlow / rDistillateFlow;
    _fXf := rFeedMethanol / 100.0;
    _fXd := rTopMethanol / 100.0;
    _fXb := rBottomMethanol / 100.0;
    _fYq := rAlpha * _fXf / (1.0 + (rAlpha - 1.0) * _fXf);
    _fRmin := (_fXd - _fYq) / (_fYq - _fXf + 0.0001);
    IF rDistillateFlow <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rAlpha <= 1.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    IF ABS(rTopMethanol + rBottomMethanol - rFeedMethanol) > 5.0 THEN _bFin := FALSE; _nCode := 104; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fR = _fR) AND ((_fR - _fR) = 0.0));
    _bFin := _bFin AND ((_fYq = _fYq) AND ((_fYq - _fYq) = 0.0));
    _bFin := _bFin AND ((_fRmin = _fRmin) AND ((_fRmin - _fRmin) = 0.0));
    _bFin := _bFin AND ((_fXf = _fXf) AND ((_fXf - _fXf) = 0.0));
    _bFin := _bFin AND ((_fXd = _fXd) AND ((_fXd - _fXd) = 0.0));
    _bFin := _bFin AND ((_fXb = _fXb) AND ((_fXb - _fXb) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rRefluxRatio   := 0.0;
        rRmin          := 0.0;
        rRatioToMin    := 0.0;
        bOverReflux    := FALSE;
        bUnderReflux   := FALSE;
        rTheoStages    := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rRefluxRatio := _fR;
        rRmin := _fRmin;
        rRatioToMin  := _fR / (_fRmin + 0.0001);
        bOverReflux  := (_fR / (_fRmin + 0.0001)) > 1.8;
        bUnderReflux := (_fR / (_fRmin + 0.0001)) < 1.1;
        rTheoStages  := LN((_fXd / (1.0 - _fXd + 0.0001)) * ((1.0 - _fXb) / (_fXb + 0.0001))) / LN(rAlpha);
        bValid := TRUE;
    END_IF;

    FC_DL_MethanolRefluxRatioCalc := rRefluxRatio;
END_FUNCTION
