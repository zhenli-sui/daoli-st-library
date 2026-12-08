(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingBsfFreqCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   滚动体自转故障特征频率 BSF 计算。
 *   BSF = (D/(2d))·fr·(1 − ((d/D)·cosα)²)。
 *   滚动体故障的特征是 2×BSF 更明显（每转进出内外圈各一次冲击），
 *   因此本件同时输出 2×BSF，诊断时优先在倍频上找峰。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15243 滚动体自转频率公式
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 球数 3..40；比值 0.05..0.5；轴频 1..600 Hz
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBallCount         : INT    ｜ 滚动体数 n（仅做域校验，不进公式）
// [IN  ] rBallDia           : REAL   ｜ 滚动体直径 d mm
// [IN  ] rPitchDia          : REAL   ｜ 节圆直径 D mm
// [IN  ] rCosAlpha          : REAL   ｜ 接触角余弦
// [IN  ] rShaftHz           : REAL   ｜ 轴旋转频率 Hz
// [OUT ] rBsfHz             : REAL   ｜ 滚动体自转频率 Hz
// [OUT ] rBsf2Hz            : REAL   ｜ 2×BSF Hz（优先观察）
// [OUT ] bOk                : BOOL   ｜ 参数在有效域
// 计算口径 / formula: BSF = (D/(2d))*fr*(1-((d/D)cosα)^2)；2xBSF = 2*BSF
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingBsfFreqCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingBsfFreqCalc : BOOL
VAR_INPUT
    nBallCount     : INT    ;  // 滚动体数 n（仅做域校验，不进公式）
    rBallDia       : REAL   ;  // 滚动体直径 d mm
    rPitchDia      : REAL   ;  // 节圆直径 D mm
    rCosAlpha      : REAL   ;  // 接触角余弦
    rShaftHz       : REAL   ;  // 轴旋转频率 Hz

END_VAR
VAR_OUTPUT
    rBsfHz         : REAL   ;  // 滚动体自转频率 Hz
    rBsf2Hz        : REAL   ;  // 2×BSF Hz（优先观察）
    bOk            : BOOL   ;  // 参数在有效域

END_VAR
VAR
    rRatio         : REAL   ;  // d/D 比值
    rCosSq         : REAL   ;  // cosα²
END_VAR
VAR CONSTANT
    DL_BSF_MUL           : REAL   := 2.0        ;  // 倍频系数

END_VAR
    bOk := FALSE;
    rBsfHz := 0.0;
    rBsf2Hz := 0.0;

    // 球数只做合理性校验：单球轴承（n<3）不存在此公式的适用前提
    IF (nBallCount < 3) OR (nBallCount > 40) THEN
        RETURN;
    END_IF;
    IF (rBallDia <= 0.0) OR (rPitchDia <= 0.0) OR (rShaftHz <= 0.0) THEN
        RETURN;
    END_IF;
    rRatio := rBallDia / rPitchDia;
    IF (rRatio < 0.05) OR (rRatio > 0.5) THEN
        RETURN;
    END_IF;

    // 注意此处是 (D/(2d))，与外圈/内圈公式的 (n/2) 结构不同
    rCosSq := rCosAlpha * rCosAlpha;
    rBsfHz := (rPitchDia / (2.0 * rBallDia)) * rShaftHz * (1.0 - rRatio * rRatio * rCosSq);

    // 滚动体每转冲击内外圈各一次，2×BSF 往往比基频更强
    rBsf2Hz := rBsfHz * DL_BSF_MUL;

    bOk := TRUE;
    FC_DL_DiagBearingBsfFreqCalc := bOk;
END_FUNCTION
