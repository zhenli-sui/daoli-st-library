(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingBpfoFreqCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   滚动轴承外圈故障特征频率 BPFO 计算（阶次式，不含三角函数）。
 *   BPFO = (n/2)·fr·(1 − (d/D)·cosα)。接触角余弦由调用方按几何预置，
 *   件内不做三角函数——PLC 侧 COS 精度与扫描开销都不划算，且几何参数是常量。
 *   输出同时给出相对轴频的阶次，便于直接与频谱峰值比对。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SKF/ISO 15243 滚动轴承故障特征频率通用公式（球数 n、球径 d、节径 D、接触角 α）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 球数 3..40；球径/节径比 0.05..0.5；轴频 1..600 Hz；cosα 0.1..1
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBallCount         : INT    ｜ 滚动体数 n
// [IN  ] rBallDia           : REAL   ｜ 滚动体直径 d mm
// [IN  ] rPitchDia          : REAL   ｜ 节圆直径 D mm
// [IN  ] rCosAlpha          : REAL   ｜ 接触角余弦 cosα
// [IN  ] rShaftHz           : REAL   ｜ 轴旋转频率 Hz
// [OUT ] rBpfoHz            : REAL   ｜ 外圈特征频率 Hz
// [OUT ] rBpfoOrder         : REAL   ｜ 相对轴频阶次
// [OUT ] bOk                : BOOL   ｜ 参数在有效域
// 计算口径 / formula: BPFO = n/2 * fr * (1 - (d/D)*cosα)；order = BPFO/fr
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingBpfoFreqCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingBpfoFreqCalc : BOOL
VAR_INPUT
    nBallCount     : INT    ;  // 滚动体数 n
    rBallDia       : REAL   ;  // 滚动体直径 d mm
    rPitchDia      : REAL   ;  // 节圆直径 D mm
    rCosAlpha      : REAL   ;  // 接触角余弦 cosα
    rShaftHz       : REAL   ;  // 轴旋转频率 Hz

END_VAR
VAR_OUTPUT
    rBpfoHz        : REAL   ;  // 外圈特征频率 Hz
    rBpfoOrder     : REAL   ;  // 相对轴频阶次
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
    rBpfoHz := 0.0;
    rBpfoOrder := 0.0;

    // 几何参数域检查：球数过小或比值越界会让公式失去物理意义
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

    // 外圈固定、内圈随轴转：外圈通过频率比轴频高，系数取 (1 - 比值)
    rBpfoHz := DL_BPF_HALF * INT_TO_REAL(nBallCount) * rShaftHz * (1.0 - rRatio * rCosAlpha);

    // 阶次 = 特征频率/轴频，与转速无关，可直接做频谱定位
    rBpfoOrder := rBpfoHz / rShaftHz;

    bOk := TRUE;
    FC_DL_DiagBearingBpfoFreqCalc := bOk;
END_FUNCTION
