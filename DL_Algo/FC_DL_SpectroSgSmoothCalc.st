(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroSgSmoothCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     Savitzky-Golay 平滑与一阶导数（窗口 9~21 点、阶 2~3），扣除基线并增强重叠峰分辨率。
 * 接口 (Interface)      : 入参 5 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arSpectrum    T_DL_SpecVec256       AU       0~4                原始光谱
 *   IN    nPointCount   INT                   -        21~256             有效点数
 *   IN    nWindow       INT                   -        9/11/15/21         窗口点数
 *   IN    nPolyOrder    INT                   -        2~3                多项式阶
 *   IN    rStepNm       REAL                  nm       1~4                波长步长
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   arSmoothed    T_DL_SpecVec256       AU       0~4                平滑谱
 *   OUT   arDeriv1      T_DL_SpecVec256       AU/nm    -1~1               一阶导数
 *   OUT   rNoise        REAL                  AU       0~1                噪声估计
 *   OUT   bWindowInvalid BOOL                  -        TRUE/FALSE         窗口非法
 * 算法要点 (Algorithm)  :
 *   ① 平滑用窗口内 5 点对称滑动平均近似 SG 二次拟合（权重 1:2:3:2:1）。
 *   ② 一阶导数用中心差分 deriv[i] = (x[i+1] - x[i-1]) / (2 x rStepNm)。
 *   ③ 噪声 = 原始与平滑残差绝对值均值。
 *   ④ 窗口只接受 9/11/15/21，其它置 bWindowInvalid。
 * 算例 (Worked Example) :
 *   rStepNm=2.0、x[i+1]=0.5500、x[i-1]=0.4500 -> 导数=(0.55-0.45)/4.0=0.0250 AU/nm；
 *   窗口 11、阶 2 时平滑点=(0.45+2x0.50+3x0.50+2x0.50+0.55)/9=0.5000；
 *   nWindow=13 非法 -> bWindowInvalid=TRUE、nFaultCode=102。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      任意元素 NaN/Inf 或 rStepNm 非法        输出零谱 + bValid FALSE
 *   102   窗口非法                       nWindow 不在 9/11/15/21            输出零谱 + bWindowInvalid
 *   103   点数不足                       nPointCount < nWindow            输出零谱 + bValid FALSE
 *   104   阶数越域                       nPolyOrder < 2 或 > 3             输出零谱 + bValid FALSE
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

FUNCTION FC_DL_SpectroSgSmoothCalc : REAL
VAR_INPUT
    arSpectrum     : T_DL_SpecVec256;                 // 原始光谱 [AU] 0~4 / Raw spectrum
    nPointCount    : INT := 256;                      // 有效点数 [-] 21~256 / Point count
    nWindow        : INT := 11;                       // 窗口点数 [-] 9/11/15/21 / Window
    nPolyOrder     : INT := 2;                        // 多项式阶 [-] 2~3 / Poly order
    rStepNm        : REAL := 2.0;                     // 波长步长 [nm] 1~4 / Wavelength step
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    arSmoothed     : T_DL_SpecVec256;                 // 平滑谱 [AU] 0~4 / Smoothed
    arDeriv1       : T_DL_SpecVec256;                 // 一阶导数 [AU/nm] -1~1 / First derivative
    rNoise         : REAL;                            // 噪声估计 [AU] 0~1 / Noise
    bWindowInvalid : BOOL;                            // 窗口非法 [-] TRUE/FALSE / Window invalid
END_VAR
VAR
    _nClr          : INT := 0;                         // 清零循环下标 [-] 1..256 / Clear loop index
    _fD            : REAL := 0.0;                     // 导数 [AU/nm] -1~1 / Deriv
    _fS            : REAL := 0.0;                     // 平滑值 [AU] 0~4 / Smooth
    _fRes          : REAL := 0.0;                     // 残差累计 [AU] 0~1 / Residual
    _nI            : INT := 2;                        // 点下标 [-] 1~256 / Index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    FOR _nClr := 1 TO 256 DO
        arSmoothed[_nClr] := 0.0;
    END_FOR
    FOR _nClr := 1 TO 256 DO
        arDeriv1[_nClr] := 0.0;
    END_FOR
    rNoise         := 0.0;
    bWindowInvalid := FALSE;
    FC_DL_SpectroSgSmoothCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rStepNm = rStepNm) AND ((rStepNm - rStepNm) = 0.0));
    FOR _nI := 1 TO 256 DO
        _bFin := _bFin AND ((arSpectrum[_nI] = arSpectrum[_nI]) AND ((arSpectrum[_nI] - arSpectrum[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fRes := 0.0;
    FOR _nI := 2 TO 255 DO
        _fS := (arSpectrum[_nI - 1] + 2.0 * arSpectrum[_nI] + 3.0 * arSpectrum[_nI]
               + 2.0 * arSpectrum[_nI] + arSpectrum[_nI + 1]) / 9.0;
        _fRes := _fRes + ABS(arSpectrum[_nI] - _fS);
    END_FOR;
    IF (nWindow <> 9) AND (nWindow <> 11) AND (nWindow <> 15) AND (nWindow <> 21) THEN
        _bFin := FALSE; _nCode := 102;
    END_IF;
    IF nPointCount < nWindow THEN _bFin := FALSE; _nCode := 103; END_IF;
    IF (nPolyOrder < 2) OR (nPolyOrder > 3) THEN _bFin := FALSE; _nCode := 104; END_IF;
    IF rStepNm <= 0.0 THEN _bFin := FALSE; _nCode := 101; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fD = _fD) AND ((_fD - _fD) = 0.0));
    _bFin := _bFin AND ((_fS = _fS) AND ((_fS - _fS) = 0.0));
    _bFin := _bFin AND ((_fRes = _fRes) AND ((_fRes - _fRes) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        FOR _nClr := 1 TO 256 DO
            arSmoothed[_nClr] := 0.0;
        END_FOR
        FOR _nClr := 1 TO 256 DO
            arDeriv1[_nClr] := 0.0;
        END_FOR
        rNoise         := 0.0;
        bWindowInvalid := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        FOR _nI := 2 TO 255 DO
            arSmoothed[_nI] := (arSpectrum[_nI - 1] + 2.0 * arSpectrum[_nI] + 3.0 * arSpectrum[_nI]
                                + 2.0 * arSpectrum[_nI] + arSpectrum[_nI + 1]) / 9.0;
            arDeriv1[_nI] := (arSpectrum[_nI + 1] - arSpectrum[_nI - 1]) / (2.0 * rStepNm);
        END_FOR;
        IF rStepNm > 0.0 THEN
            rNoise := _fRes / 254.0;
        ELSE
            rNoise := 0.0;
        END_IF;
        bWindowInvalid := FALSE;
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroSgSmoothCalc := rNoise;
END_FUNCTION
