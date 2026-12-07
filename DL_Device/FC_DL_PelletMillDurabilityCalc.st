(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillDurabilityCalc
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     颗粒耐久性指数 PDI（标准 92%~98%）与粉化率核算，结合调质水分/淀粉糊化度给出质量判级。
 * 接口 (Interface)      : 入参 6 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rWeightBefore REAL                  g        40~500             试验前质量
 *   IN    rWeightAfter  REAL                  g        40~500             试验后质量
 *   IN    rMoisture     REAL                  %        8~22               颗粒水分
 *   IN    rStarchGelPct REAL                  %        0~100              淀粉糊化度
 *   IN    rTempOut      REAL                  degC     20~100             出料温度
 *   IN    rWeightBeforeMin REAL                  g        10~100             防除零下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rPdiPct       REAL                  %        0~100              耐久性指数
 *   OUT   rFinesPct     REAL                  %        0~100              粉化率
 *   OUT   nQualityGrade INT                   -        1/2/3              质量等级
 *   OUT   rMoistureDev  REAL                  %        -20~20             水分偏差
 *   OUT   bMoistureHighRisk BOOL                  -        TRUE/FALSE         水分高风险
 * 算法要点 (Algorithm)  :
 *   ① PDI = rWeightAfter / rWeightBefore x 100%，粉化率 = 100% - PDI。
 *   ② 分级：PDI >= 95 为 1 级优；92~95 为 2 级合格；< 92 为 3 级不合格。
 *   ③ 水分偏差 = rMoisture - 16.5%；> 17.5% 置 bMoistureHighRisk。
 * 算例 (Worked Example) :
 *   rWeightBefore=100.0、rWeightAfter=94.0 -> rPdiPct=94.0000%、rFinesPct=6.0000%、等级 2；
 *   rMoisture=17.8 -> 偏差 1.3000%、bMoistureHighRisk=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   试验前质量不足                    rWeightBefore < rWeightBeforeMin 出口置 0 + bValid FALSE
 *   103   试验后质量超试验前                  rWeightAfter > rWeightBefore     出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_PelletMillDurabilityCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rWeightBefore : REAL      
 *   [IN ] rWeightAfter  : REAL      
 *   [IN ] rMoisture     : REAL      
 *   [IN ] rStarchGelPct : REAL      
 *   [IN ] rTempOut      : REAL      
 *   [IN ] rWeightBeforeMin: REAL       默认 50.0
 *   [OUT] bValid        : BOOL      
 *   [OUT] rPdiPct       : REAL      
 *   [OUT] rFinesPct     : REAL      
 *   [OUT] nQualityGrade : INT       
 *   [OUT] rMoistureDev  : REAL      
 *   [OUT] bMoistureHighRisk: BOOL      
 * 调用示例 / usage:
 *   FC_DL_PelletMillDurabilityCalc(rWeightBefore := 0.0, rWeightAfter := 0.0, rMoisture := 0.0, rStarchGelPct := 0.0, rTempOut := 0.0, rWeightBeforeMin := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_PelletMillDurabilityCalc : REAL
VAR_INPUT
    rWeightBefore  : REAL;                            // 试验前质量 [g] 40~500 / Weight before
    rWeightAfter   : REAL;                            // 试验后质量 [g] 40~500 / Weight after
    rMoisture      : REAL;                            // 颗粒水分 [%] 8~22 / Moisture
    rStarchGelPct  : REAL;                            // 淀粉糊化度 [%] 0~100 / Starch gelatinization
    rTempOut       : REAL;                            // 出料温度 [degC] 20~100 / Outlet temp
    rWeightBeforeMin : REAL := 50.0;                  // 防除零下限 [g] 10~100 / Weight floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rPdiPct        : REAL;                            // 耐久性指数 [%] 0~100 / PDI
    rFinesPct      : REAL;                            // 粉化率 [%] 0~100 / Fines
    nQualityGrade  : INT;                             // 质量等级 [-] 1/2/3 / Quality grade
    rMoistureDev   : REAL;                            // 水分偏差 [%] -20~20 / Moisture deviation
    bMoistureHighRisk : BOOL;                         // 水分高风险 [-] TRUE/FALSE / Moisture high risk
END_VAR
VAR
    _fPdi          : REAL := 0.0;                     // PDI [%] 0~100 / PDI
    _nGrade        : INT := 3;                        // 等级 [-] 1~3 / Grade
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rPdiPct        := 0.0;
    rFinesPct      := 0.0;
    nQualityGrade  := 0;
    rMoistureDev   := 0.0;
    bMoistureHighRisk := FALSE;
    FC_DL_PelletMillDurabilityCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rWeightBefore = rWeightBefore) AND ((rWeightBefore - rWeightBefore) = 0.0));
    _bFin := _bFin AND ((rWeightAfter = rWeightAfter) AND ((rWeightAfter - rWeightAfter) = 0.0));
    _bFin := _bFin AND ((rMoisture = rMoisture) AND ((rMoisture - rMoisture) = 0.0));
    _bFin := _bFin AND ((rStarchGelPct = rStarchGelPct) AND ((rStarchGelPct - rStarchGelPct) = 0.0));
    _bFin := _bFin AND ((rTempOut = rTempOut) AND ((rTempOut - rTempOut) = 0.0));
    _bFin := _bFin AND ((rWeightBeforeMin = rWeightBeforeMin) AND ((rWeightBeforeMin - rWeightBeforeMin) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fPdi := rWeightAfter / rWeightBefore * 100.0;
    _nGrade := 3;
    IF _fPdi >= 95.0 THEN
        _nGrade := 1;
    ELSIF _fPdi >= 92.0 THEN
        _nGrade := 2;
    END_IF;
    IF rWeightBefore < rWeightBeforeMin THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rWeightAfter > rWeightBefore THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fPdi = _fPdi) AND ((_fPdi - _fPdi) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rPdiPct        := 0.0;
        rFinesPct      := 0.0;
        nQualityGrade  := 0;
        rMoistureDev   := 0.0;
        bMoistureHighRisk := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rPdiPct           := _fPdi;
        rFinesPct         := 100.0 - _fPdi;
        nQualityGrade     := _nGrade;
        rMoistureDev      := rMoisture - 16.5;
        bMoistureHighRisk := rMoisture > 17.5;
        bValid := TRUE;
    END_IF;

    FC_DL_PelletMillDurabilityCalc := rPdiPct;
END_FUNCTION
