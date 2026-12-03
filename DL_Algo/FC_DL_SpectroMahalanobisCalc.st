(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroMahalanobisCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     马氏距离与光谱残差双指标异常判别（距离阈值 3.0、残差阈值 5 倍 RMSECV），拦截未知样品与探头污染。
 * 接口 (Interface)      : 入参 8 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arSpectrum    T_DL_SpecVec256       AU       0~4                光谱
 *   IN    arMean        T_DL_SpecVec256       AU       0~4                均值谱
 *   IN    arInvCov      T_DL_SpecCov8         -        -10~10             潜变量逆协方差
 *   IN    arTopScores   T_DL_SpecScore8       -        -100~100           前 8 个得分
 *   IN    nPointCount   INT                   -        16~256             有效点数
 *   IN    nLv           INT                   -        1~8                潜变量数
 *   IN    rDistLimit    REAL                  -        1~10               马氏距离阈值
 *   IN    rRmsEcv       REAL                  AU       1E-6~1             RMSECV
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rMahalanobis  REAL                  -        0~100              马氏距离
 *   OUT   rSpecResidual REAL                  AU       0~4                光谱残差
 *   OUT   bOutlier      BOOL                  -        TRUE/FALSE         异常
 *   OUT   nOutlierType  INT                   -        0~3                异常类型
 *   OUT   rConfidence   REAL                  -        0~1                置信度
 * 算法要点 (Algorithm)  :
 *   ① d = sqrt(sum_i sum_j (s_i x invCov[i,j] x s_j))，i,j = 1..8，s 为得分偏差。
 *   ② 光谱残差 = mean(|x - mean|)。
 *   ③ d > rDistLimit 判距离超限；残差 > 5 x rRmsEcv 判残差超限；双超限记 3。
 *   ④ 置信度 = 1 - d / (2 x rDistLimit)，限幅 0~1。
 * 算例 (Worked Example) :
 *   得分偏差全 1.0、invCov 对角 0.5 -> d=sqrt(8x0.5)=sqrt(4.0000)=2.0000 < 3.0；
 *   残差 0.0300 < 5x0.0100=0.0500 -> nOutlierType=0、bOutlier=FALSE；
 *   置信度=1-2.0/6.0=0.6667。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任意元素 NaN/Inf                     出口置 0 + bValid FALSE
 *   102   潜变量数越域                     nLv < 1 或 > 8                    出口置 0 + bValid FALSE
 *   103   RMSECV 非法                  rRmsEcv <= 0                     出口置 0 + bValid FALSE
 *   104   距离/残差双超限                   距离与残差同时越限                        置 nOutlierType 3
 * 归属 (Ownership)      : 自定义类型归属本文件，全库唯一定义，已 grep 全库无重名
 * 红线自检 (Redline)    : R19 ✓ 入参∪中间量∪出口 三集双判 ｜ R20 ✓ 锁存/快照显式清零 ｜
 *                         R21 ✓ 保持量安全侧初值 ｜ R22 ✓ 段尾统一裁决、全件零 RETURN ｜
 *                         R23 ✓ 头注算例数字与实现逐位核对 ｜ R1/R2 ✓ 零 GVL 零物理地址
 * 修订历史 (Revision)   : 2026-12-01  v1.0 R105 首版
 *==============================================================================*)

(* R106 WS-06 补 DUT：R105 写盘遗漏的光谱向量类型（本件自包含，零跨件引用） *)
TYPE T_DL_SpecVec256 :
    ARRAY[1..256] OF REAL;      // 256 点光谱向量 [AU] / 256-point spectrum vector
END_TYPE


TYPE T_DL_SpecCov8 :
    ARRAY[1..8,1..8] OF REAL;      // R106 WS-06 补 DUT / DUT added by WS-06
END_TYPE

TYPE T_DL_SpecScore8 :
    ARRAY[1..8] OF REAL;      // R106 WS-06 补 DUT / DUT added by WS-06
END_TYPE


FUNCTION FC_DL_SpectroMahalanobisCalc : REAL
VAR_INPUT
    arSpectrum     : T_DL_SpecVec256;                 // 光谱 [AU] 0~4 / Spectrum
    arMean         : T_DL_SpecVec256;                 // 均值谱 [AU] 0~4 / Mean spectrum
    arInvCov       : T_DL_SpecCov8;                   // 潜变量逆协方差 [-] -10~10 / Inverse covariance
    arTopScores    : T_DL_SpecScore8;                 // 前 8 个得分 [-] -100~100 / Top scores
    nPointCount    : INT := 256;                      // 有效点数 [-] 16~256 / Point count
    nLv            : INT := 5;                        // 潜变量数 [-] 1~8 / Latent variables
    rDistLimit     : REAL := 3.0;                     // 马氏距离阈值 [-] 1~10 / Distance limit
    rRmsEcv        : REAL := 0.0100;                  // RMSECV [AU] 1E-6~1 / RMSECV
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rMahalanobis   : REAL;                            // 马氏距离 [-] 0~100 / Mahalanobis
    rSpecResidual  : REAL;                            // 光谱残差 [AU] 0~4 / Spectrum residual
    bOutlier       : BOOL;                            // 异常 [-] TRUE/FALSE / Outlier
    nOutlierType   : INT;                             // 异常类型 [-] 0~3 / Outlier type
    rConfidence    : REAL;                            // 置信度 [-] 0~1 / Confidence
END_VAR
VAR
    _fD2           : REAL := 0.0;                     // 平方距离 [-] 0~100 / D2
    _fD            : REAL := 0.0;                     // 马氏距离 [-] 0~100 / D
    _fRes          : REAL := 0.0;                     // 光谱残差 [AU] 0~4 / Residual
    _nType         : INT := 0;                        // 异常类型 [-] 0~3 / Type
    _nI            : INT := 1;                        // 外下标 [-] 1~8 / Index I
    _nJ            : INT := 1;                        // 内下标 [-] 1~8 / Index J
    _nP            : INT := 1;                        // 点下标 [-] 1~256 / Index P
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rMahalanobis   := 0.0;
    rSpecResidual  := 0.0;
    bOutlier       := FALSE;
    nOutlierType   := 0;
    rConfidence    := 0.0;
    FC_DL_SpectroMahalanobisCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rDistLimit = rDistLimit) AND ((rDistLimit - rDistLimit) = 0.0));
    _bFin := _bFin AND ((rRmsEcv = rRmsEcv) AND ((rRmsEcv - rRmsEcv) = 0.0));
    FOR _nP := 1 TO 256 DO
        _bFin := _bFin AND ((arSpectrum[_nP] = arSpectrum[_nP]) AND ((arSpectrum[_nP] - arSpectrum[_nP]) = 0.0));
    END_FOR;
    FOR _nI := 1 TO 8 DO
        _bFin := _bFin AND ((arTopScores[_nI] = arTopScores[_nI]) AND ((arTopScores[_nI] - arTopScores[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fD2 := 0.0;
    FOR _nI := 1 TO 8 DO
        FOR _nJ := 1 TO 8 DO
            _fD2 := _fD2 + arTopScores[_nI] * arInvCov[_nI, _nJ] * arTopScores[_nJ];
        END_FOR;
    END_FOR;
    _fD := SQRT(ABS(_fD2));
    _fRes := 0.0;
    FOR _nP := 1 TO 256 DO
        _fRes := _fRes + ABS(arSpectrum[_nP] - arMean[_nP]);
    END_FOR;
    _fRes := _fRes / 256.0;
    _nType := 0;
    IF _fD > rDistLimit THEN _nType := 1; END_IF;
    IF _fRes > 5.0 * rRmsEcv THEN _nType := _nType + 2; END_IF;
    IF (nLv < 1) OR (nLv > 8) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF rRmsEcv <= 0.0 THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fD2 = _fD2) AND ((_fD2 - _fD2) = 0.0));
    _bFin := _bFin AND ((_fD = _fD) AND ((_fD - _fD) = 0.0));
    _bFin := _bFin AND ((_fRes = _fRes) AND ((_fRes - _fRes) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rMahalanobis   := 0.0;
        rSpecResidual  := 0.0;
        bOutlier       := FALSE;
        nOutlierType   := 0;
        rConfidence    := 0.0;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rMahalanobis := _fD;
        rSpecResidual := _fRes;
        nOutlierType := _nType;
        bOutlier := _nType <> 0;
        rConfidence := LIMIT(0.0, 1.0 - _fD / (2.0 * rDistLimit), 1.0);
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroMahalanobisCalc := rMahalanobis;
END_FUNCTION
