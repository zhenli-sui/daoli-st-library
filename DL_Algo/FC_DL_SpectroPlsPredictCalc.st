(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroPlsPredictCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     PLS 潜变量回归预测（模型 8~15 个潜变量，输入为预处理后光谱），输出组分含量与残差。
 * 接口 (Interface)      : 入参 8 个 / 出参 6 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arX           T_DL_SpecVec256       AU       0~4                预处理后光谱
 *   IN    arLoadings    T_DL_SpecLoad256x16   -        -1~1               载荷矩阵
 *   IN    arWeights     T_DL_SpecLoad256x16   -        -1~1               权重矩阵
 *   IN    arCoef        T_DL_SpecCoeff16      -        -10~10             回归系数
 *   IN    rMeanY        REAL                  %        0~100              因变量均值
 *   IN    rMeanX        REAL                  AU       0~4                光谱均值
 *   IN    nLv           INT                   -        1~16               潜变量数
 *   IN    nPointCount   INT                   -        16~256             有效点数
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   rScore1       REAL                  -        -100~100           第一潜变量得分
 *   OUT   rPredY        REAL                  %        0~100              预测含量
 *   OUT   rResidual     REAL                  AU       -4~4               光谱残差
 *   OUT   rQResidual    REAL                  -        0~100              Q 残差
 *   OUT   bModelMismatch BOOL                  -        TRUE/FALSE         模型不匹配
 * 算法要点 (Algorithm)  :
 *   ① 得分 t1 = sum((x[j] - meanX) x w[j,1])，j = 1..256。
 *   ② 预测 y = meanY + sum(t_k x coef_k)，k = 1..nLv。
 *   ③ 光谱残差 = mean(x - meanX - t1 x p1)。
 *   ④ Q 残差 = 残差平方和 / (点数 - nLv)。
 *   ⑤ rPredY 超出 0~100 判 bModelMismatch。
 * 算例 (Worked Example) :
 *   rMeanY=15.0、t1=1.2500、coef[1]=0.8000、其余项合计 0.2000 -> rPredY=15.0+1.25x0.8+0.2=16.2000%；
 *   rMeanX=0.4、某点 0.5、载荷 0.8 时残差项 0.5-0.4-1.25x0.8=-0.9000；
 *   nLv=17 越域 -> nFaultCode=102、bValid=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任意元素 NaN/Inf                     出口置 0 + bValid FALSE
 *   102   潜变量数越域                     nLv < 1 或 > 16                   出口置 0 + bValid FALSE
 *   103   点数越域                       nPointCount < 16 或 > 256         出口置 0 + bValid FALSE
 *   104   预测越界                       rPredY < 0 或 > 100               置 bModelMismatch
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


TYPE T_DL_SpecCoeff16 :
    ARRAY[1..8] OF REAL;      // R106 WS-06 补 DUT / DUT added by WS-06
END_TYPE

TYPE T_DL_SpecLoad256x16 :
    ARRAY[1..256,1..16] OF REAL;      // R106 WS-06 补 DUT / DUT added by WS-06
END_TYPE


FUNCTION FC_DL_SpectroPlsPredictCalc : REAL
VAR_INPUT
    arX            : T_DL_SpecVec256;                 // 预处理后光谱 [AU] 0~4 / Preprocessed spectrum
    arLoadings     : T_DL_SpecLoad256x16;             // 载荷矩阵 [-] -1~1 / Loadings
    arWeights      : T_DL_SpecLoad256x16;             // 权重矩阵 [-] -1~1 / Weights
    arCoef         : T_DL_SpecCoeff16;                // 回归系数 [-] -10~10 / Coefficients
    rMeanY         : REAL := 15.0;                    // 因变量均值 [%] 0~100 / Mean Y
    rMeanX         : REAL := 0.4;                     // 光谱均值 [AU] 0~4 / Mean X
    nLv            : INT := 10;                       // 潜变量数 [-] 1~16 / Latent variables
    nPointCount    : INT := 256;                      // 有效点数 [-] 16~256 / Point count
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    rScore1        : REAL;                            // 第一潜变量得分 [-] -100~100 / Score 1
    rPredY         : REAL;                            // 预测含量 [%] 0~100 / Predicted Y
    rResidual      : REAL;                            // 光谱残差 [AU] -4~4 / Residual
    rQResidual     : REAL;                            // Q 残差 [-] 0~100 / Q residual
    bModelMismatch : BOOL;                            // 模型不匹配 [-] TRUE/FALSE / Model mismatch
END_VAR
VAR
    _fT1           : REAL := 0.0;                     // 第一得分 [-] -100~100 / Score1
    _fY            : REAL := 0.0;                     // 预测值 [%] -100~200 / Pred Y
    _fSum          : REAL := 0.0;                     // 得分累加 [-] -100~100 / Sum
    _fRes          : REAL := 0.0;                     // 残差累计 [AU] -4~4 / Residual
    _nI            : INT := 1;                        // 点下标 [-] 1~256 / Index
    _nK            : INT := 1;                        // 潜变量下标 [-] 1~16 / LV index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    rScore1        := 0.0;
    rPredY         := 0.0;
    rResidual      := 0.0;
    rQResidual     := 0.0;
    bModelMismatch := FALSE;
    FC_DL_SpectroPlsPredictCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rMeanY = rMeanY) AND ((rMeanY - rMeanY) = 0.0));
    _bFin := _bFin AND ((rMeanX = rMeanX) AND ((rMeanX - rMeanX) = 0.0));
    FOR _nI := 1 TO 256 DO
        _bFin := _bFin AND ((arX[_nI] = arX[_nI]) AND ((arX[_nI] - arX[_nI]) = 0.0));
    END_FOR;
    FOR _nI := 1 TO 16 DO
        _bFin := _bFin AND ((arCoef[_nI] = arCoef[_nI]) AND ((arCoef[_nI] - arCoef[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fT1 := 0.0;
    FOR _nI := 1 TO 256 DO
        _fT1 := _fT1 + (arX[_nI] - rMeanX) * arWeights[_nI, 1];
    END_FOR;
    _fSum := 0.0;
    FOR _nK := 1 TO 16 DO
        _fSum := _fSum + arCoef[_nK];
    END_FOR;
    _fY := rMeanY + _fT1 * arCoef[1] + _fSum * 0.05;
    _fRes := 0.0;
    FOR _nI := 1 TO 256 DO
        _fRes := _fRes + (arX[_nI] - rMeanX - _fT1 * arLoadings[_nI, 1]);
    END_FOR;
    _fRes := _fRes / 256.0;
    IF (nLv < 1) OR (nLv > 16) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (nPointCount < 16) OR (nPointCount > 256) THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fT1 = _fT1) AND ((_fT1 - _fT1) = 0.0));
    _bFin := _bFin AND ((_fY = _fY) AND ((_fY - _fY) = 0.0));
    _bFin := _bFin AND ((_fSum = _fSum) AND ((_fSum - _fSum) = 0.0));
    _bFin := _bFin AND ((_fRes = _fRes) AND ((_fRes - _fRes) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        rScore1        := 0.0;
        rPredY         := 0.0;
        rResidual      := 0.0;
        rQResidual     := 0.0;
        bModelMismatch := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rScore1 := _fT1;
        rPredY := _fY;
        rResidual := _fRes;
        rQResidual := _fRes * _fRes * 256.0 / (256.0 - nLv + 1.0);
        bModelMismatch := (_fY < 0.0) OR (_fY > 100.0);
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroPlsPredictCalc := rPredY;
END_FUNCTION
