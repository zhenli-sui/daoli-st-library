(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagBearingFtfFreqCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   保持架故障特征频率 FTF 计算。
 *   FTF = (fr/2)·(1 − (d/D)·cosα)，通常只有轴频的 0.35~0.45 倍，落在低频段。
 *   保持架故障在加速度包络上表现为低频冲击，容易被高通滤波滤掉，
 *   本件同时给出建议包络下限，避免诊断时把频带选在 FTF 之上。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 15243 保持架特征频率公式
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
// [OUT ] rFtfHz             : REAL   ｜ 保持架频率 Hz
// [OUT ] rEnvLowHz          : REAL   ｜ 建议包络下限 Hz（0.8·FTF）
// [OUT ] bOk                : BOOL   ｜ 参数在有效域
// 计算口径 / formula: FTF = fr/2 * (1 - (d/D)*cosα)；env_low = 0.8*FTF
// 调用示例 / usage:
//   bOk := FC_DL_DiagBearingFtfFreqCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次诊断周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagBearingFtfFreqCalc : BOOL
VAR_INPUT
    nBallCount     : INT    ;  // 滚动体数 n
    rBallDia       : REAL   ;  // 滚动体直径 d mm
    rPitchDia      : REAL   ;  // 节圆直径 D mm
    rCosAlpha      : REAL   ;  // 接触角余弦
    rShaftHz       : REAL   ;  // 轴旋转频率 Hz

END_VAR
VAR_OUTPUT
    rFtfHz         : REAL   ;  // 保持架频率 Hz
    rEnvLowHz      : REAL   ;  // 建议包络下限 Hz（0.8·FTF）
    bOk            : BOOL   ;  // 参数在有效域

END_VAR
VAR
    rRatio         : REAL   ;  // d/D 比值
END_VAR
VAR CONSTANT
    DL_BPF_HALF          : REAL   := 0.5        ;  // 公式半系数
    DL_ENV_MARGIN        : REAL   := 0.8        ;  // 包络下限系数

END_VAR
    bOk := FALSE;
    rFtfHz := 0.0;
    rEnvLowHz := 0.0;

    IF (nBallCount < 3) OR (nBallCount > 40) THEN
        RETURN;
    END_IF;
    IF (rPitchDia <= 0.0) OR (rShaftHz <= 0.0) THEN
        RETURN;
    END_IF;
    rRatio := rBallDia / rPitchDia;
    IF (rRatio < 0.05) OR (rRatio > 0.5) THEN
        RETURN;
    END_IF;

    // 保持架频率与球数无关（球数只影响外圈/内圈公式）
    rFtfHz := DL_BPF_HALF * rShaftHz * (1.0 - rRatio * rCosAlpha);

    // 包络下限留 20% 余量，防止 FTF 落在滤波带外被判"无故障"
    rEnvLowHz := rFtfHz * DL_ENV_MARGIN;

    bOk := TRUE;
    FC_DL_DiagBearingFtfFreqCalc := bOk;
END_FUNCTION
