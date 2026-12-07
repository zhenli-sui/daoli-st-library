(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagMttrConfidenceIntervalCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（维修时长置信区间）
 * 功能 (Function)       :
 *   MTTR 的置信区间。报一个「平均 4.2 小时」没有意义，因为维修时长是右偏的：
 *   大多数 1~2 小时，偶尔一次 36 小时，算术平均被尾部拉坏。
 *   对策是取对数后正态（对数正态模型），用几何均值与 ln 标准差给 95% 区间；
 *   区间宽度同时告诉你样本够不够——样本少，区间会宽到没有决策价值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60300-3-1 维修性（对数正态
 *                         维修时间模型）、ISO 14224 第 10 章（维修时间统计与分布拟合）、
 *                         IEC 61124（置信区间的统计基础）；推导自写
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 EXP/SQRT
 * 接口约定 (Contract)   : 输入是「已取自然对数」的样本均值与标准差（由统计块算好，
 *                         本件不做对数变换，避免传数组）；样本数 < 5 时不给区间，
 *                         bSufficient=FALSE，只回几何均值；
 *                         95% 区间用 1.96 倍标准误，样本少时应改用 t 分布系数
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（对数正态）:
//   se     = s_ln / sqrt(n)                标准误
//   下限   = exp(m_ln - 1.96·se)
//   上限   = exp(m_ln + 1.96·se)
//   几何均值 = exp(m_ln)                   对应 MTTR 的中位口径
// 调用示例 / usage:
//   rG := FC_DL_DiagMttrConfidenceIntervalCalc(rLnMeanH := 1.32, rLnSd := 0.78,
//           nSamples := 24, rMttrGeoH => rGeo, rLowerH => rLo, rUpperH => rHi,
//           rWidthRatio => rW, bSufficient => bSuf);
// 扫描周期 / 1 h（工单统计，小时级刷新）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagMttrConfidenceIntervalCalc : REAL
VAR_INPUT
    rLnMeanH  : REAL;  // ln(维修时长[h]) 的样本均值
    rLnSd     : REAL;  // ln(维修时长[h]) 的样本标准差
    nSamples  : INT;   // 样本数
END_VAR
VAR_OUTPUT
    rMttrGeoH    : REAL;  // 几何均值 [h]（MTTR 中位口径）
    rLowerH      : REAL;  // 95% 区间下限 [h]
    rUpperH      : REAL;  // 95% 区间上限 [h]
    rWidthRatio  : REAL;  // 区间宽/几何均值（越小越可靠）
    bSufficient  : BOOL;  // TRUE = 样本数 >= 5，区间可用
END_VAR
VAR CONSTANT
    DL_Z    : REAL := 1.96;
    DL_NMIN : INT := 5;
    DL_EPS  : REAL := 0.000001;
    DL_WMAX : REAL := 1.0;
END_VAR
VAR
    rSe : REAL;
    rN  : REAL;
END_VAR

// 段 1｜预置
rMttrGeoH := 0.0;
rLowerH := 0.0;
rUpperH := 0.0;
rWidthRatio := 0.0;
bSufficient := FALSE;

// 段 2｜几何均值总是可给（单样本也有中位口径）
rMttrGeoH := EXP(rLnMeanH);

IF nSamples >= DL_NMIN THEN
    rN := INT_TO_REAL(nSamples);
    IF rLnSd < 0.0 THEN
        rSe := 0.0;
    ELSE
        rSe := rLnSd / SQRT(rN);
    END_IF;
    rLowerH := EXP(rLnMeanH - DL_Z * rSe);
    rUpperH := EXP(rLnMeanH + DL_Z * rSe);
    IF rMttrGeoH > DL_EPS THEN
        rWidthRatio := (rUpperH - rLowerH) / rMttrGeoH;
    END_IF;
    bSufficient := rWidthRatio <= (DL_WMAX * 2.0);
ELSIF nSamples > 0 THEN
    // 样本不足：区间退化为点估计，且明确不可用于决策
    rLowerH := rMttrGeoH;
    rUpperH := rMttrGeoH;
    rWidthRatio := 0.0;
    bSufficient := FALSE;
END_IF;

FC_DL_DiagMttrConfidenceIntervalCalc := rMttrGeoH;
END_FUNCTION
