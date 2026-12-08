(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingBpfiFreqCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   滚动轴承内圈故障特征频率 BPFI 计算。
 *   BPFI = (n/2)·fr·(1 + (d/D)·cosα)，与外圈公式仅符号不同。
 *   内圈随轴转，故障点交替进出载荷区，频谱上通常伴随轴频边频带——
 *   因此本件额外给出边频间距（等于轴频），供诊断时判断内圈而非外圈。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15243 与 SKF 轴承诊断通用公式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 球数 3..40；比值 0.05..0.5；轴频 1..600 Hz
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBallCount         : INT    ｜ 滚动体数 n
// [IN  ] rBallDia           : REAL   ｜ 滚动体直径 d mm
// [IN  ] rPitchDia          : REAL   ｜ 节圆直径 D mm
// [IN  ] rCosAlpha          : REAL   ｜ 接触角余弦
// [IN  ] rShaftHz           : REAL   ｜ 轴旋转频率 Hz
// [OUT ] rBpfiHz            : REAL   ｜ 内圈特征频率 Hz
// [OUT ] rSidebandHz        : REAL   ｜ 边频间距 Hz（= 轴频）
// [OUT ] bOk                : BOOL   ｜ 参数在有效域
// 计算口径 / formula: BPFI = n/2 * fr * (1 + (d/D)*cosα)；sideband = fr
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingBpfiFreqCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingBpfiFreqCalc : BOOL
VAR_INPUT
    nBallCount     : INT    ;  // 滚动体数 n
    rBallDia       : REAL   ;  // 滚动体直径 d mm
    rPitchDia      : REAL   ;  // 节圆直径 D mm
    rCosAlpha      : REAL   ;  // 接触角余弦
    rShaftHz       : REAL   ;  // 轴旋转频率 Hz

END_VAR
VAR_OUTPUT
    rBpfiHz        : REAL   ;  // 内圈特征频率 Hz
    rSidebandHz    : REAL   ;  // 边频间距 Hz（= 轴频）
    bOk            : BOOL   ;  // 参数在有效域

END_VAR
VAR
    rRatio         : REAL   ;  // d/D 比值
END_VAR
VAR CONSTANT
    DL_BPF_HALF          : REAL   := 0.5        ;  // 公式半系数
    DL_MIN_HZ            : REAL   := 0.01       ;  // 频率下限 Hz

END_VAR
    bOk := FALSE;
    rBpfiHz := 0.0;
    rSidebandHz := 0.0;

    // 同外圈件做同样的几何域检查，避免两件结论不一致
    IF (nBallCount < 3) OR (nBallCount > 40) THEN
        RETURN;
    END_IF;
    IF (rPitchDia <= 0.0) OR (rShaftHz < DL_MIN_HZ) THEN
        RETURN;
    END_IF;
    rRatio := rBallDia / rPitchDia;
    IF (rRatio < 0.05) OR (rRatio > 0.5) THEN
        RETURN;
    END_IF;
    IF (rCosAlpha < 0.1) OR (rCosAlpha > 1.0) THEN
        RETURN;
    END_IF;

    // 内圈随轴转：系数取 (1 + 比值)，故 BPFI 恒大于 BPFO
    rBpfiHz := DL_BPF_HALF * INT_TO_REAL(nBallCount) * rShaftHz * (1.0 + rRatio * rCosAlpha);

    // 内圈故障的调制边频间距等于轴频，这是与外圈区分的关键特征
    rSidebandHz := rShaftHz;

    bOk := TRUE;
    FC_DL_DiagBearingBpfiFreqCalc := bOk;
END_FUNCTION
