(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ParcelDimWeightCalc
 * 类型 (Type)           : FB（体积重计算 + 取大计费）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 包裹体积重（dimensional weight）与计费重计算：体积按计费除数
 *                         折算成「等效重量」，与实重取大者计费。轻抛货（泡沫箱、纸箱空腔）
 *                         按实重计费会亏运费，按体积重计费客户又不认；规则必须与合同里的
 *                         除数、进位方式完全一致，且要能算出三个数供对账：实重、体积重、
 *                         计费重。差 1 kg 就是每月几万块的争议。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IATA 航空货运体积重惯例（6000
 *                         cm³/kg）与国内快递通行除数 5000/6000/8000 的计费规则，以及
 *                         GB/T 27917 快递服务术语；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；实数运算，
 *                         除数与尺寸已做零/负保护。
 * 接口约定 (Contract)   : 尺寸单位统一 cm；nDivisor ≤0 时退化为按实重计费并置 bConfigErr；
 *                         体积重按 nRoundStep（kg）向上进位，nRoundStep=0 表示不进位；
 *                         任一尺寸 ≤0 视为未测量，体积重置 0 且 bDimMissing=TRUE。
 * 轮次 (Round)          : AUTHOR-R123 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn        : BOOL ｜ 使能
// [IN   ] rLengthCm  : REAL ｜ 长（cm）
// [IN   ] rWidthCm   : REAL ｜ 宽（cm）
// [IN   ] rHeightCm  : REAL ｜ 高（cm）
// [IN   ] rActualKg  : REAL ｜ 实重（kg）
// [IN   ] nDivisor   : INT ｜ 体积重除数（5000 / 6000 / 8000）
// [IN   ] nRoundStep : INT ｜ 进位步长 kg（0 = 不进位，1 = 进到整公斤）
// [OUT  ] rVolKg     : REAL ｜ 体积重
// [OUT  ] rChargeKg  : REAL ｜ 计费重（实重与体积重取大）
// [OUT  ] aRatio     : REAL ｜ 体积重/实重 比值（>1 为轻抛货）
// [OUT  ] bByVol     : BOOL ｜ 按体积重计费
// [OUT  ] bDimMissing: BOOL ｜ 尺寸缺失
// [OUT  ] bConfigErr : BOOL ｜ 除数非法
// 调用示例 / usage: fbDim(bEn := TRUE, rLengthCm := 40.0, rWidthCm := 30.0, rHeightCm := 25.0,
//   rActualKg := 2.4, nDivisor := 6000, nRoundStep := 1);
//   rFreight := fbDim.rChargeKg * rRatePerKg;
// 扫描周期 / scan:  每件调用一次（测量完成时），无跨件状态
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ParcelDimWeightCalc
VAR_INPUT
    bEn        : BOOL;
    rLengthCm  : REAL;
    rWidthCm   : REAL;
    rHeightCm  : REAL;
    rActualKg  : REAL;
    nDivisor   : INT;
    nRoundStep : INT;
END_VAR
VAR_OUTPUT
    rVolKg      : REAL;
    rChargeKg   : REAL;
    aRatio      : REAL;
    bByVol      : BOOL;
    bDimMissing : BOOL;
    bConfigErr  : BOOL;
END_VAR
VAR
    rVolCm3 : REAL;
    rRaw    : REAL;
    rStep   : REAL;
    rAct    : REAL;
    nUp     : DINT;
END_VAR

rVolKg := 0.0;
rChargeKg := 0.0;
aRatio := 0.0;
bByVol := FALSE;
bDimMissing := FALSE;
bConfigErr := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

rAct := rActualKg;
IF rAct < 0.0 THEN
    rAct := 0.0;
END_IF;

IF (rLengthCm <= 0.0) OR (rWidthCm <= 0.0) OR (rHeightCm <= 0.0) THEN
    bDimMissing := TRUE;                           (* 未测体积：只能按实重 *)
    rChargeKg := rAct;
    RETURN;
END_IF;

IF nDivisor <= 0 THEN
    bConfigErr := TRUE;
    rChargeKg := rAct;
    RETURN;
END_IF;

rVolCm3 := rLengthCm * rWidthCm * rHeightCm;
rRaw := rVolCm3 / INT_TO_REAL(nDivisor);

(* 进位：向上取到 nRoundStep 的整数倍 *)
IF nRoundStep > 0 THEN
    rStep := INT_TO_REAL(nRoundStep);
    nUp := REAL_TO_DINT(rRaw / rStep);
    IF (INT_TO_REAL(nUp) * rStep) < rRaw THEN
        nUp := nUp + 1;                            (* 有余数就进一位 *)
    END_IF;
    rVolKg := INT_TO_REAL(nUp) * rStep;
ELSE
    rVolKg := rRaw;
END_IF;

IF rVolKg > rAct THEN
    rChargeKg := rVolKg;
    bByVol := TRUE;
ELSE
    rChargeKg := rAct;
END_IF;

IF rAct > 0.0 THEN
    aRatio := rVolKg / rAct;
END_IF;

END_FUNCTION_BLOCK
