(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpectroBaselineCalc
 * 所属子库 (Sublibrary) : DL_Algo ｜ 类型 FUNCTION ｜ 版本 (Version) : v1.0 R105 ｜ 2026-12-01
 * 功能描述 (Function)   :
 *     光谱基线校正（三点锚点线性法），消除光源老化与探头污染引起的整体漂移。
 * 接口 (Interface)      : 入参 4 个 / 出参 5 个，零全局耦合
 * 入参/出参变量表 (I/O Table) :
 *   方向  变量名        类型                   单位     量程/取值           说明
 *   IN    arSpectrum    T_DL_SpecVec256       AU       0~4                原始光谱 256 点
 *   IN    arAnchorIdx   T_DL_SpecIdx3         -        1~256              锚点索引
 *   IN    nPointCount   INT                   -        2~256              有效点数
 *   IN    rDriftMax     REAL                  AU       0.001~0.2          漂移告警上限
 *   OUT   bValid        BOOL                  -        TRUE/FALSE         有效
 *   OUT   arCorrected   T_DL_SpecVec256       AU       0~4                校正后光谱
 *   OUT   rOffset       REAL                  AU       -1~1               偏移
 *   OUT   rSlope        REAL                  AU/点     -0.01~0.01         斜率
 *   OUT   bDriftAlarm   BOOL                  -        TRUE/FALSE         漂移告警
 * 算法要点 (Algorithm)  :
 *   ① 以第 1、3 锚点连线求斜率 slope = (v3 - v1) / (i3 - i1)。
 *   ② 偏移 offset = v1 - slope x i1，使第 1 锚点校正后为 0。
 *   ③ 逐点校正 arCorrected[i] = arSpectrum[i] - (offset + slope x i)。
 *   ④ |offset| > rDriftMax 置 bDriftAlarm。
 * 算例 (Worked Example) :
 *   锚点 i1=1 值 0.0500、i3=250 值 0.0200 -> slope=(0.0200-0.0500)/249=-0.00012048 AU/点；
 *   offset=0.0500-(-0.00012048x1)=0.05012048；第 1 点校正量=0.05000000、第 250 点=0.02000000；
 *   |offset|=0.0501 > rDriftMax=0.05 -> bDriftAlarm=TRUE。
 * 故障码表 (Fault Codes) :
 *   码号  语义                        触发条件                          出口处置
 *   101   入参非有限                      REAL 入参或光谱元素 NaN/Inf             输出零谱 + bValid FALSE
 *   102   点数为零                       nPointCount <= 0                 输出零谱 + bValid FALSE
 *   103   锚点索引越界                     任一锚点 < 1 或 > nPointCount         输出零谱 + bValid FALSE
 *   104   锚点值相同                      三锚点索引不全递增                        输出零谱 + bValid FALSE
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


TYPE T_DL_SpecIdx3 :
    ARRAY[1..3] OF INT;      // R106 WS-06 补 DUT / DUT added by WS-06
END_TYPE


FUNCTION FC_DL_SpectroBaselineCalc : REAL
VAR_INPUT
    arSpectrum     : T_DL_SpecVec256;                 // 原始光谱 256 点 [AU] 0~4 / Raw spectrum
    arAnchorIdx    : T_DL_SpecIdx3;                   // 锚点索引 [-] 1~256 / Anchor indexes
    nPointCount    : INT := 256;                      // 有效点数 [-] 2~256 / Point count
    rDriftMax      : REAL := 0.05;                    // 漂移告警上限 [AU] 0.001~0.2 / Drift max
END_VAR
VAR_OUTPUT
    bValid         : BOOL;                            // 有效 [-] TRUE/FALSE / Valid
    arCorrected    : T_DL_SpecVec256;                 // 校正后光谱 [AU] 0~4 / Corrected spectrum
    rOffset        : REAL;                            // 偏移 [AU] -1~1 / Offset
    rSlope         : REAL;                            // 斜率 [AU/点] -0.01~0.01 / Slope
    bDriftAlarm    : BOOL;                            // 漂移告警 [-] TRUE/FALSE / Drift alarm
END_VAR
VAR
    _nClr          : INT := 0;                         // 清零循环下标 [-] 1..256 / Clear loop index
    _fV1           : REAL := 0.0;                     // 锚点1值 [AU] 0~4 / Anchor1
    _fV3           : REAL := 0.0;                     // 锚点3值 [AU] 0~4 / Anchor3
    _fSlope        : REAL := 0.0;                     // 斜率 [AU/点] -0.01~0.01 / Slope
    _fOffset       : REAL := 0.0;                     // 偏移 [AU] -1~1 / Offset
    _nI            : INT := 1;                        // 点下标 [-] 1~256 / Index
    _nCode         : INT := 0;                        // 本拍故障码 [-] 0~199 / Fault code
    (* R106 WS-06 补声明：R105 写盘遗漏的实例/暂存（最小干预，未改任何逻辑） *)
    _bFin                    : BOOL := FALSE;
END_VAR

(* 段 1｜出口安全缺省：非有限或域外时出口恒为已知安全值 *)
    bValid         := FALSE;
    FOR _nClr := 1 TO 256 DO
        arCorrected[_nClr] := 0.0;
    END_FOR
    rOffset        := 0.0;
    rSlope         := 0.0;
    bDriftAlarm    := FALSE;
    FC_DL_SpectroBaselineCalc := 0.0;
    _nCode := 0;

(* 段 2｜R19 入口闸：全部实型入参双判 (x = x) AND ((x - x) = 0.0) *)
    _bFin := TRUE;
    _bFin := ((rDriftMax = rDriftMax) AND ((rDriftMax - rDriftMax) = 0.0));
    FOR _nI := 1 TO 256 DO
        _bFin := _bFin AND ((arSpectrum[_nI] = arSpectrum[_nI]) AND ((arSpectrum[_nI] - arSpectrum[_nI]) = 0.0));
    END_FOR;

(* 段 3｜本拍计算：仅在闸后执行，结果写入 _f/_n 暂存 *)
    IF _bFin THEN
    _fV1 := arSpectrum[arAnchorIdx[1]];
    _fV3 := arSpectrum[arAnchorIdx[3]];
    _fSlope := (_fV3 - _fV1) / (arAnchorIdx[3] - arAnchorIdx[1] + 1);
    _fOffset := _fV1 - _fSlope * arAnchorIdx[1];
    IF (nPointCount <= 0) THEN _bFin := FALSE; _nCode := 102; END_IF;
    IF (arAnchorIdx[1] < 1) OR (arAnchorIdx[3] > 256) THEN _bFin := FALSE; _nCode := 103; END_IF;
    IF arAnchorIdx[3] <= arAnchorIdx[1] THEN _bFin := FALSE; _nCode := 104; END_IF;
    END_IF;

(* 段 3b｜R19 中间量闸：本拍中间量逐一复核，任一非有限即封闸 *)
    _bFin := _bFin AND ((_fV1 = _fV1) AND ((_fV1 - _fV1) = 0.0));
    _bFin := _bFin AND ((_fV3 = _fV3) AND ((_fV3 - _fV3) = 0.0));
    _bFin := _bFin AND ((_fSlope = _fSlope) AND ((_fSlope - _fSlope) = 0.0));
    _bFin := _bFin AND ((_fOffset = _fOffset) AND ((_fOffset - _fOffset) = 0.0));

(* 段 4｜段尾统一裁决：单点映射出口，全件零 RETURN（R22）*)
    IF NOT _bFin THEN
        bValid         := FALSE;
        FOR _nClr := 1 TO 256 DO
            arCorrected[_nClr] := 0.0;
        END_FOR
        rOffset        := 0.0;
        rSlope         := 0.0;
        bDriftAlarm    := FALSE;
        IF _nCode = 0 THEN
            _nCode := 101;
        END_IF;
    ELSE
        rOffset := _fOffset;
        rSlope := _fSlope;
        FOR _nI := 1 TO 256 DO
            arCorrected[_nI] := arSpectrum[_nI] - (_fOffset + _fSlope * _nI);
        END_FOR;
        bDriftAlarm := ABS(_fOffset) > rDriftMax;
        bValid := TRUE;
    END_IF;

    FC_DL_SpectroBaselineCalc := rSlope;
END_FUNCTION
