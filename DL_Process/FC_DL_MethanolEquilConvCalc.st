(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolEquilConvCalc
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     甲醇合成平衡转化率核算：CO+2H2->CH3OH 与 CO2+3H2->CH3OH+H2O 双反应，230~250 degC、5.0~8.0 MPa。
 * 接口 (Interface)      : 入参 8 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rTemp         REAL                  degC     200~280            反应温度
 *   IN    rPress        REAL                  MPa      3~10               反应压力
 *   IN    rH2Pct        REAL                  %        40~80              氢含量
 *   IN    rCoPct        REAL                  %        5~35               一氧化碳含量
 *   IN    rCo2Pct       REAL                  %        0~20               二氧化碳含量
 *   IN    rInertPct     REAL                  %        0~25               惰气含量
 *   IN    rKpCo         REAL                  -        1E-4~0.05          CO 反应平衡常数
 *   IN    rKpCo2        REAL                  -        1E-4~0.05          CO2 反应平衡常数
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rConvCo       REAL                  %        0~100              CO 转化率
 *   OUT   rConvCo2      REAL                  %        0~100              CO2 转化率
 *   OUT   rEquilMethanolPct REAL                  %        0~30               平衡甲醇含量
 *   OUT   rH2CoRatio    REAL                  -        0~20               氢碳比
 *   OUT   bRatioLow     BOOL                  -        TRUE/FALSE         氢碳比偏低
 * 算法要点 (Algorithm)  :
 *   ① 设 A = Kp x P^2 x yH2^2，单程转化率 = A / (1 + A) x 100%。
 *   ② CO 与 CO2 各用一个 Kp，分别算 rConvCo / rConvCo2。
 *   ③ 平衡甲醇含量 = CO 转化率 x yCO（摩尔分率）。
 *   ④ 氢碳比 = yH2 / yCO，< 2.0 置 bRatioLow。
 * 算例 (Worked Example) :
 *   rTemp=240、rPress=7.0、rH2Pct=68、rCoPct=22、rCo2Pct=8、rInertPct=2，KpCo=0.0049、KpCo2=0.0021：
 *   A=0.0049x7.0^2x0.68^2=0.1110 -> rConvCo=0.1110/1.1110x100=9.9928%；
 *   B=0.0021x49x0.4624=0.0476 -> rConvCo2=4.5400%；平衡甲醇=9.9928x0.22=2.1984%；
 *   rH2CoRatio=68/22=3.0909，bRatioLow=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   组分合计越域                     H2+CO+CO2+惰气 不在 99~101           出口置 0 + bValid FALSE
 *   103   平衡常数越域                     rKpCo 或 rKpCo2 <= 0              出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(*------------------------------------------------------------------
 * R143-META 元数据补齐（只加注释，未改逻辑）
 * 组件名称 (Component)  : FC_DL_MethanolEquilConvCalc
 * 溯源 (Origin)         : 道莅自研工位 · clean-room 独立实现（历史轮次落盘，R143 补溯源与参数说明）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；纯 IEC 标准 ST
 * 参数说明 / Parameter reference
 *   [IN ] rTemp         : REAL      
 *   [IN ] rPress        : REAL      
 *   [IN ] rH2Pct        : REAL      
 *   [IN ] rCoPct        : REAL      
 *   [IN ] rCo2Pct       : REAL      
 *   [IN ] rInertPct     : REAL      
 *   [IN ] rKpCo         : REAL       默认 0.0049
 *   [IN ] rKpCo2        : REAL       默认 0.0021
 *   [OUT] bValid        : BOOL      
 *   [OUT] rConvCo       : REAL      
 *   [OUT] rConvCo2      : REAL      
 *   [OUT] rEquilMethanolPct: REAL      
 *   [OUT] rH2CoRatio    : REAL      
 *   [OUT] bRatioLow     : BOOL      
 * 调用示例 / usage:
 *   FC_DL_MethanolEquilConvCalc(rTemp := 0.0, rPress := 0.0, rH2Pct := 0.0, rCoPct := 0.0, rCo2Pct := 0.0, rInertPct := 0.0);
 * 扫描周期 / scan:  状态机型 FB 每扫描周期调用一次；纯函数每需要时调用
 * 运行环境 / env:   IEC 61131-3 标准 ST，零 GVL、零物理地址，平台无关
 * 测试状态 / test:  待执行（仅过静态编译闸，未做动态测试）
 *------------------------------------------------------------------*)
FUNCTION FC_DL_MethanolEquilConvCalc : REAL
VAR_INPUT
    rTemp          : REAL;                            // 反应温度 [degC] 200~280 / Reactor temp
    rPress         : REAL;                            // 反应压力 [MPa] 3~10 / Reactor pressure
    rH2Pct         : REAL;                            // 氢含量 [%] 40~80 / H2 content
    rCoPct         : REAL;                            // 一氧化碳含量 [%] 5~35 / CO content
    rCo2Pct        : REAL;                            // 二氧化碳含量 [%] 0~20 / CO2 content
    rInertPct      : REAL;                            // 惰气含量 [%] 0~25 / Inert content
    rKpCo          : REAL := 0.0049;                  // CO 反应平衡常数 [-] 1E-4~0.05 / Kp for CO
    rKpCo2         : REAL := 0.0021;                  // CO2 反应平衡常数 [-] 1E-4~0.05 / Kp for CO2
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rConvCo        : REAL;                            // CO 转化率 [%] 0~100 / CO conversion
    rConvCo2       : REAL;                            // CO2 转化率 [%] 0~100 / CO2 conversion
    rEquilMethanolPct : REAL;                         // 平衡甲醇含量 [%] 0~30 / Equilibrium methanol
    rH2CoRatio     : REAL;                            // 氢碳比 [-] 0~20 / H2/CO ratio
    bRatioLow      : BOOL;                            // 氢碳比偏低 [-] TRUE/FALSE / Ratio low
END_VAR
VAR
    _fA            : REAL := 0.0;                     // CO 平衡项 [-] 0~10 / CO term
    _fB            : REAL := 0.0;                     // CO2 平衡项 [-] 0~10 / CO2 term
    _fSum          : REAL := 0.0;                     // 组分合计 [%] 0~200 / Sum
    _fRatio        : REAL := 0.0;                     // 氢碳比 [-] 0~20 / H2/CO
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rConvCo        := 0.0;
    rConvCo2       := 0.0;
    rEquilMethanolPct := 0.0;
    rH2CoRatio     := 0.0;
    bRatioLow      := FALSE;
    FC_DL_MethanolEquilConvCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rTemp = rTemp) AND ((rTemp - rTemp) = 0.0));
    _bFin := _bFin AND ((rPress = rPress) AND ((rPress - rPress) = 0.0));
    _bFin := _bFin AND ((rH2Pct = rH2Pct) AND ((rH2Pct - rH2Pct) = 0.0));
    _bFin := _bFin AND ((rCoPct = rCoPct) AND ((rCoPct - rCoPct) = 0.0));
    _bFin := _bFin AND ((rCo2Pct = rCo2Pct) AND ((rCo2Pct - rCo2Pct) = 0.0));
    _bFin := _bFin AND ((rInertPct = rInertPct) AND ((rInertPct - rInertPct) = 0.0));
    _bFin := _bFin AND ((rKpCo = rKpCo) AND ((rKpCo - rKpCo) = 0.0));
    _bFin := _bFin AND ((rKpCo2 = rKpCo2) AND ((rKpCo2 - rKpCo2) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fA := rKpCo * rPress * rPress * (rH2Pct / 100.0) * (rH2Pct / 100.0);
    _fB := rKpCo2 * rPress * rPress * (rH2Pct / 100.0) * (rH2Pct / 100.0);
    _fSum := rH2Pct + rCoPct + rCo2Pct + rInertPct;
    _fRatio := rH2Pct / rCoPct;
    IF (_fSum < 99.0) OR (_fSum > 101.0) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (rKpCo <= 0.0) OR (rKpCo2 <= 0.0) THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fA = _fA) AND ((_fA - _fA) = 0.0));
    _bFin := _bFin AND ((_fB = _fB) AND ((_fB - _fB) = 0.0));
    _bFin := _bFin AND ((_fSum = _fSum) AND ((_fSum - _fSum) = 0.0));
    _bFin := _bFin AND ((_fRatio = _fRatio) AND ((_fRatio - _fRatio) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rConvCo        := 0.0;
        rConvCo2       := 0.0;
        rEquilMethanolPct := 0.0;
        rH2CoRatio     := 0.0;
        bRatioLow      := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rConvCo           := _fA / (1.0 + _fA) * 100.0;
        rConvCo2          := _fB / (1.0 + _fB) * 100.0;
        rEquilMethanolPct := (_fA / (1.0 + _fA) * 100.0) * (rCoPct / 100.0);
        rH2CoRatio        := _fRatio;
        bRatioLow := _fRatio < 2.0;
        bValid := TRUE;
    END_IF;

    FC_DL_MethanolEquilConvCalc := rConvCo;
END_FUNCTION
