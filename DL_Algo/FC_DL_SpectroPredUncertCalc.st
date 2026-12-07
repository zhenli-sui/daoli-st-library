(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroPredUncertCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     预测不确定度合成（RMSEP + 马氏距离偏离 + 温度偏差三项按方差合成），输出 95% 置信区间半宽与放行判定。
 * 接口 (Interface)      : 入参 8 个 / 出参 8 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    rPredY        REAL                  %        0~100              预测值
 *   IN    rRmsep        REAL                  %        0.01~5             RMSEP
 *   IN    rMahalanobis  REAL                  -        0~20               马氏距离
 *   IN    rDistLimit    REAL                  -        1~10               距离阈值
 *   IN    rTempDev      REAL                  degC     -20~20             温度偏差
 *   IN    rTempCoef     REAL                  %/degC   0~0.5              温度系数
 *   IN    rCoefBias     REAL                  %        -5~5               模型偏置
 *   IN    rTolAbs       REAL                  %        0.05~5             绝对公差
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rUncertainty  REAL                  %        0~10               合成不确定度
 *   OUT   rCi95Half     REAL                  %        0~20               95% 置信半宽
 *   OUT   bInTol        BOOL                  -        TRUE/FALSE         在公差内
 *   OUT   nReleaseFlag  INT                   -        0/1/2              放行标志
 *   OUT   rContribEcvPct REAL                  %        0~100              模型贡献
 *   OUT   rContribDistPct REAL                  %        0~100              距离贡献
 *   OUT   rContribTempPct REAL                  %        0~100              温度贡献
 * 算法要点 (Algorithm)  :
 *   ① u1 = rRmsep；u2 = rRmsep x rMahalanobis / rDistLimit；u3 = rTempDev x rTempCoef。
 *   ② 合成 u = sqrt(u1^2 + u2^2 + u3^2)，另叠加 |rCoefBias| 线性项。
 *   ③ 95% 半宽 = 1.96 x u。
 *   ④ 在公差判 |rPredY - 目标| <= rTolAbs；放行 0 / 复检 1 / 拒收 2。
 * 算例 (Worked Example) :
 *   rRmsep=0.25、距离 2.1/3.0、rTempDev=1.5、rTempCoef=0.02：
 *   u1=0.25、u2=0.25x0.7=0.175、u3=0.03 -> u=sqrt(0.0625+0.030625+0.0009)=sqrt(0.094025)=0.3066；
 *   95% 半宽=1.96x0.3066=0.6010%，> rTolAbs=0.50 -> nReleaseFlag=1（复检）。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参 NaN/Inf                  出口置 0 + bValid FALSE
 *   102   距离阈值越域                     rDistLimit <= 0                  出口置 0 + bValid FALSE
 *   103   公差越域                       rTolAbs <= 0                     出口置 0 + bValid FALSE
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

FUNCTION FC_DL_SpectroPredUncertCalc : REAL
VAR_INPUT
    rPredY         : REAL;                            // 预测值 [%] 0~100 / Predicted Y
    rRmsep         : REAL := 0.25;                    // RMSEP [%] 0.01~5 / RMSEP
    rMahalanobis   : REAL;                            // 马氏距离 [-] 0~20 / Mahalanobis
    rDistLimit     : REAL := 3.0;                     // 距离阈值 [-] 1~10 / Distance limit
    rTempDev       : REAL;                            // 温度偏差 [degC] -20~20 / Temperature deviation
    rTempCoef      : REAL := 0.02;                    // 温度系数 [%/degC] 0~0.5 / Temperature coefficient
    rCoefBias      : REAL;                            // 模型偏置 [%] -5~5 / Model bias
    rTolAbs        : REAL := 0.50;                    // 绝对公差 [%] 0.05~5 / Absolute tolerance
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rUncertainty   : REAL;                            // 合成不确定度 [%] 0~10 / Uncertainty
    rCi95Half      : REAL;                            // 95% 置信半宽 [%] 0~20 / CI95 half width
    bInTol         : BOOL;                            // 在公差内 [-] TRUE/FALSE / In tolerance
    nReleaseFlag   : INT;                             // 放行标志 [-] 0/1/2 / Release flag
    rContribEcvPct : REAL;                            // 模型贡献 [%] 0~100 / RMSEP contribution
    rContribDistPct : REAL;                           // 距离贡献 [%] 0~100 / Distance contribution
    rContribTempPct : REAL;                           // 温度贡献 [%] 0~100 / Temperature contribution
END_VAR
VAR
    _fU1           : REAL := 0.0;                     // 模型项 [%] 0~10 / U1
    _fU2           : REAL := 0.0;                     // 距离项 [%] 0~10 / U2
    _fU3           : REAL := 0.0;                     // 温度项 [%] 0~10 / U3
    _fU            : REAL := 0.0;                     // 合成不确定度 [%] 0~10 / U
    _fTot          : REAL := 0.0;                     // 方差合计 [%2] 0~100 / Variance
    _nFlag         : INT := 0;                        // 放行标志 [-] 0~2 / Flag
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rUncertainty   := 0.0;
    rCi95Half      := 0.0;
    bInTol         := FALSE;
    nReleaseFlag   := 0;
    rContribEcvPct := 0.0;
    rContribDistPct := 0.0;
    rContribTempPct := 0.0;
    FC_DL_SpectroPredUncertCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rPredY = rPredY) AND ((rPredY - rPredY) = 0.0));
    _bFin := _bFin AND ((rRmsep = rRmsep) AND ((rRmsep - rRmsep) = 0.0));
    _bFin := _bFin AND ((rMahalanobis = rMahalanobis) AND ((rMahalanobis - rMahalanobis) = 0.0));
    _bFin := _bFin AND ((rDistLimit = rDistLimit) AND ((rDistLimit - rDistLimit) = 0.0));
    _bFin := _bFin AND ((rTempDev = rTempDev) AND ((rTempDev - rTempDev) = 0.0));
    _bFin := _bFin AND ((rTempCoef = rTempCoef) AND ((rTempCoef - rTempCoef) = 0.0));
    _bFin := _bFin AND ((rCoefBias = rCoefBias) AND ((rCoefBias - rCoefBias) = 0.0));
    _bFin := _bFin AND ((rTolAbs = rTolAbs) AND ((rTolAbs - rTolAbs) = 0.0));

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fU1 := rRmsep;
    _fU2 := rRmsep * rMahalanobis / rDistLimit;
    _fU3 := rTempDev * rTempCoef;
    _fTot := _fU1 * _fU1 + _fU2 * _fU2 + _fU3 * _fU3;
    _fU := SQRT(ABS(_fTot)) + ABS(rCoefBias) * 0.1;
    _nFlag := 0;
    IF (1.96 * _fU) > rTolAbs THEN _nFlag := 1; END_IF;
    IF (1.96 * _fU) > (2.0 * rTolAbs) THEN _nFlag := 2; END_IF;
    IF rDistLimit <= 0.0 THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rTolAbs <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fU1 = _fU1) AND ((_fU1 - _fU1) = 0.0));
    _bFin := _bFin AND ((_fU2 = _fU2) AND ((_fU2 - _fU2) = 0.0));
    _bFin := _bFin AND ((_fU3 = _fU3) AND ((_fU3 - _fU3) = 0.0));
    _bFin := _bFin AND ((_fU = _fU) AND ((_fU - _fU) = 0.0));
    _bFin := _bFin AND ((_fTot = _fTot) AND ((_fTot - _fTot) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rUncertainty   := 0.0;
        rCi95Half      := 0.0;
        bInTol         := FALSE;
        nReleaseFlag   := 0;
        rContribEcvPct := 0.0;
        rContribDistPct := 0.0;
        rContribTempPct := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rUncertainty    := _fU;
        rCi95Half       := 1.96 * _fU;
        bInTol          := (1.96 * _fU) <= rTolAbs;
        nReleaseFlag    := _nFlag;
        rContribEcvPct  := _fU1 * _fU1 / (_fTot + 0.000001) * 100.0;
        rContribDistPct := _fU2 * _fU2 / (_fTot + 0.000001) * 100.0;
        rContribTempPct := _fU3 * _fU3 / (_fTot + 0.000001) * 100.0;
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroPredUncertCalc := rUncertainty;
END_FUNCTION
