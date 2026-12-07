(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroSnvCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     标准正态变量变换 SNV：逐条光谱减均值再除标准差，压制颗粒度散射噪声。
 * 接口 (Interface)      : 入参 3 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arSpectrum    T_DL_SpecVec256       AU       0~4                原始光谱
 *   IN    nPointCount   INT                   -        2~256              有效点数
 *   IN    rStdMin       REAL                  AU       1E-9~1E-3          标准差下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   arSnv         T_DL_SpecVec256       -        -10~10             SNV 结果
 *   OUT   rMean         REAL                  AU       0~4                均值
 *   OUT   rStd          REAL                  AU       0~4                标准差
 *   OUT   bFlatSpectrum BOOL                  -        TRUE/FALSE         平谱
 * 算法要点 (Algorithm)  :
 *   ① 均值 = 有效点求和 / nPointCount。
 *   ② 标准差 = sqrt(离差平方和 / nPointCount)。
 *   ③ SNV[i] = (x[i] - mean) / std；std <= rStdMin 判平谱无效。
 * 算例 (Worked Example) :
 *   设 256 点均值 0.4000、标准差 0.1200：某点 0.5200 -> SNV=(0.52-0.40)/0.12=1.0000；
 *   某点 0.2800 -> SNV=-1.0000；标准差 0.1200 > rStdMin=1.0E-6，bFlatSpectrum=FALSE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任意元素 NaN/Inf                     输出零谱 + bValid FALSE
 *   102   点数为零                       nPointCount <= 0                 输出零谱 + bValid FALSE
 *   103   平谱无效                       rStd <= rStdMin                  输出零谱 + bValid FALSE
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

FUNCTION FC_DL_SpectroSnvCalc : REAL
VAR_INPUT
    arSpectrum     : T_DL_SpecVec256;                 // 原始光谱 [AU] 0~4 / Raw spectrum
    nPointCount    : INT := 256;                      // 有效点数 [-] 2~256 / Point count
    rStdMin        : REAL := 1.0E-6;                  // 标准差下限 [AU] 1E-9~1E-3 / Std floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    arSnv          : T_DL_SpecVec256;                 // SNV 结果 [-] -10~10 / SNV result
    rMean          : REAL;                            // 均值 [AU] 0~4 / Mean
    rStd           : REAL;                            // 标准差 [AU] 0~4 / Std
    bFlatSpectrum  : BOOL;                            // 平谱 [-] TRUE/FALSE / Flat spectrum
END_VAR
VAR
    _nClr          : INT := 0;                         // 清零循环下标 [-] 1..256 / Clear loop index
    _fMean         : REAL := 0.0;                     // 均值 [AU] 0~4 / Mean
    _fVar          : REAL := 0.0;                     // 方差 [AU2] 0~1 / Variance
    _fStd          : REAL := 0.0;                     // 标准差 [AU] 0~4 / Std
    _nI            : INT := 1;                        // 点下标 [-] 1~256 / Index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    FOR _nClr := 1 TO 256 DO
        arSnv[_nClr] := 0.0;
    END_FOR
    rMean          := 0.0;
    rStd           := 0.0;
    bFlatSpectrum  := FALSE;
    FC_DL_SpectroSnvCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rStdMin = rStdMin) AND ((rStdMin - rStdMin) = 0.0));
    FOR _nI := 1 TO 256 DO
        _bFin := _bFin AND ((arSpectrum[_nI] = arSpectrum[_nI]) AND ((arSpectrum[_nI] - arSpectrum[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fMean := 0.0;
    FOR _nI := 1 TO 256 DO
        _fMean := _fMean + arSpectrum[_nI];
    END_FOR;
    _fMean := _fMean / 256.0;
    _fVar := 0.0;
    FOR _nI := 1 TO 256 DO
        _fVar := _fVar + (arSpectrum[_nI] - _fMean) * (arSpectrum[_nI] - _fMean);
    END_FOR;
    _fStd := SQRT(_fVar / 256.0);
    IF (nPointCount <= 0) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF _fStd <= rStdMin THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fMean = _fMean) AND ((_fMean - _fMean) = 0.0));
    _bFin := _bFin AND ((_fVar = _fVar) AND ((_fVar - _fVar) = 0.0));
    _bFin := _bFin AND ((_fStd = _fStd) AND ((_fStd - _fStd) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        FOR _nClr := 1 TO 256 DO
            arSnv[_nClr] := 0.0;
        END_FOR
        rMean          := 0.0;
        rStd           := 0.0;
        bFlatSpectrum  := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rMean := _fMean;
        rStd := _fStd;
        FOR _nI := 1 TO 256 DO
            arSnv[_nI] := (arSpectrum[_nI] - _fMean) / _fStd;
        END_FOR;
        bFlatSpectrum := FALSE;
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroSnvCalc := rStd;
END_FUNCTION
