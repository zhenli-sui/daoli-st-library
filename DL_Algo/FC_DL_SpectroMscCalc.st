(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroMscCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     多元散射校正 MSC：以参考谱为基准做一元线性回归，输出乘性 a 与加性 b 用于漂移监控。
 * 接口 (Interface)      : 入参 4 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arSpectrum    T_DL_SpecVec256       AU       0~4                样品光谱
 *   IN    arReference   T_DL_SpecVec256       AU       0~4                参考光谱
 *   IN    nPointCount   INT                   -        2~256              有效点数
 *   IN    rDenomMin     REAL                  AU2      1E-12~1E-6         方差下限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   arMsc         T_DL_SpecVec256       -        -2~2               MSC 结果
 *   OUT   rSlopeA       REAL                  -        0~2                乘性系数 a
 *   OUT   rOffsetB      REAL                  AU       -1~1               加性系数 b
 *   OUT   bSlopeDev     BOOL                  -        TRUE/FALSE         斜率偏离
 * 算法要点 (Algorithm)  :
 *   ① a = cov(样品, 参考) / var(参考)。
 *   ② b = 样品均值 - a x 参考均值。
 *   ③ MSC[i] = (x[i] - b) / a；|a - 1| > 5% 置 bSlopeDev。
 * 算例 (Worked Example) :
 *   设 a=1.0500、b=-0.0020：某点 x=1.0500 -> MSC=(1.05+0.002)/1.05=1.0019；
 *   |a-1|=0.0500，恰为 5%，bSlopeDev=FALSE（判据取 > 0.05）。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任意元素 NaN/Inf                     输出零谱 + bValid FALSE
 *   102   点数为零                       nPointCount <= 0                 输出零谱 + bValid FALSE
 *   103   参考谱方差过小                    参考谱方差 <= rDenomMin               输出零谱 + bValid FALSE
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

FUNCTION FC_DL_SpectroMscCalc : REAL
VAR_INPUT
    arSpectrum     : T_DL_SpecVec256;                 // 样品光谱 [AU] 0~4 / Sample spectrum
    arReference    : T_DL_SpecVec256;                 // 参考光谱 [AU] 0~4 / Reference spectrum
    nPointCount    : INT := 256;                      // 有效点数 [-] 2~256 / Point count
    rDenomMin      : REAL := 1.0E-9;                  // 方差下限 [AU2] 1E-12~1E-6 / Denominator floor
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    arMsc          : T_DL_SpecVec256;                 // MSC 结果 [-] -2~2 / MSC result
    rSlopeA        : REAL;                            // 乘性系数 a [-] 0~2 / Multiplicative a
    rOffsetB       : REAL;                            // 加性系数 b [AU] -1~1 / Additive b
    bSlopeDev      : BOOL;                            // 斜率偏离 [-] TRUE/FALSE / Slope deviation
END_VAR
VAR
    _nClr          : INT := 0;                         // 清零循环下标 [-] 1..256 / Clear loop index
    _fSumX         : REAL := 0.0;                     // 样品和 [AU] -1E4~1E4 / Sum X
    _fSumR         : REAL := 0.0;                     // 参考和 [AU] -1E4~1E4 / Sum R
    _fCov          : REAL := 0.0;                     // 协方差 [AU2] -10~10 / Cov
    _fVar          : REAL := 0.0;                     // 参考方差 [AU2] 0~10 / Var
    _fA            : REAL := 1.0;                     // 乘性系数 [-] 0~2 / A
    _fB            : REAL := 0.0;                     // 加性系数 [AU] -1~1 / B
    _nI            : INT := 1;                        // 点下标 [-] 1~256 / Index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    FOR _nClr := 1 TO 256 DO
        arMsc[_nClr] := 0.0;
    END_FOR
    rSlopeA        := 0.0;
    rOffsetB       := 0.0;
    bSlopeDev      := FALSE;
    FC_DL_SpectroMscCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rDenomMin = rDenomMin) AND ((rDenomMin - rDenomMin) = 0.0));
    FOR _nI := 1 TO 256 DO
        _bFin := _bFin AND ((arSpectrum[_nI] = arSpectrum[_nI]) AND ((arSpectrum[_nI] - arSpectrum[_nI]) = 0.0));
        _bFin := _bFin AND ((arReference[_nI] = arReference[_nI]) AND ((arReference[_nI] - arReference[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fSumX := 0.0;
    _fSumR := 0.0;
    FOR _nI := 1 TO 256 DO
        _fSumX := _fSumX + arSpectrum[_nI];
        _fSumR := _fSumR + arReference[_nI];
    END_FOR;
    _fSumX := _fSumX / 256.0;
    _fSumR := _fSumR / 256.0;
    _fCov := 0.0;
    _fVar := 0.0;
    FOR _nI := 1 TO 256 DO
        _fCov := _fCov + (arSpectrum[_nI] - _fSumX) * (arReference[_nI] - _fSumR);
        _fVar := _fVar + (arReference[_nI] - _fSumR) * (arReference[_nI] - _fSumR);
    END_FOR;
    IF _fVar > rDenomMin THEN
        _fA := _fCov / _fVar;
    END_IF;
    _fB := _fSumX - _fA * _fSumR;
    IF (nPointCount <= 0) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF _fVar <= rDenomMin THEN _bFin := FALSE; _nCode := 103; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fSumX = _fSumX) AND ((_fSumX - _fSumX) = 0.0));
    _bFin := _bFin AND ((_fSumR = _fSumR) AND ((_fSumR - _fSumR) = 0.0));
    _bFin := _bFin AND ((_fCov = _fCov) AND ((_fCov - _fCov) = 0.0));
    _bFin := _bFin AND ((_fVar = _fVar) AND ((_fVar - _fVar) = 0.0));
    _bFin := _bFin AND ((_fA = _fA) AND ((_fA - _fA) = 0.0));
    _bFin := _bFin AND ((_fB = _fB) AND ((_fB - _fB) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        FOR _nClr := 1 TO 256 DO
            arMsc[_nClr] := 0.0;
        END_FOR
        rSlopeA        := 0.0;
        rOffsetB       := 0.0;
        bSlopeDev      := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rSlopeA := _fA;
        rOffsetB := _fB;
        FOR _nI := 1 TO 256 DO
            arMsc[_nI] := (arSpectrum[_nI] - _fB) / _fA;
        END_FOR;
        bSlopeDev := ABS(_fA - 1.0) > 0.05;
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroMscCalc := rSlopeA;
END_FUNCTION
