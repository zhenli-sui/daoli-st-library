(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBioFedBatchFeedRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·生物制药上游（细胞培养）
 * 功能 (Function)       :
 *   指数补料（fed-batch）速率核算：为维持恒定比生长速率 μ，
 *   葡萄糖质量流率 = μ × X × V / Yxs（g/h），体积流率 = 上式 / Sf（L/h）。
 *   ① **除以 Yxs 还是乘 Yxs** 是这一族最常见的错：Yxs 是"每克底物生成多少克细胞"
 *      （g/g），底物需求 = 生成量 / Yxs；乘 Yxs 会让补料量偏小到不可行，
 *      表现为"设定 μ 达不到、培养后期掉速"，且不会报任何错；
 *   ② X 用 g/L（干重），V 用 L，二者相乘是 g 全罐细胞量，量纲必须自查：
 *      (1/h)·(g/L)·L = g/h；
 *   ③ 补料液浓度 Sf 是"每升补料液含多少克葡萄糖"，不是补料液的密度；
 *      用密度代入会让体积流率小一个数量级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《生物反应工程原理》第 6 章
 *                         分批/补料分批操作物料衡算，与 Shuler & Kargi《Bioprocess
 *                         Engineering》第 6 章 fed-batch 设计方程
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL
 * 接口约定 (Contract)   : rYxs >0；rSf >0；rX ≥0；rV >0
 * 轮次 (Round)          : AUTHOR-R142 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] rMu   : REAL ｜ 目标比生长速率 1/h（如 0.05 = 倍增 13.9 h）
// [IN ] rYxs  : REAL ｜ 细胞对底物得率 g/g（CHO 常用 0.35~0.5）
// [IN ] rSf   : REAL ｜ 补料液葡萄糖浓度 g/L（如 400）
// [IN ] rX    : REAL ｜ 当前细胞密度 g/L（干重）
// [IN ] rV    : REAL ｜ 当前培养液体积 L
// [OUT] rGlcGph : REAL ｜ 葡萄糖质量流率 g/h
// [OUT] rFeedLph: REAL ｜ 补料体积流率 L/h
// [OUT] rFeedMlMin: REAL ｜ 补料体积流率 mL/min（现场泵标定常用）
// [OUT] rDoublingH: REAL ｜ 对应倍增时间 h
// [OUT] bBad   : BOOL ｜ 入参非法
// [RET] 有效   : BOOL（= NOT bBad）
// 计算口径 / formula: Glc=μ*X*V/Yxs；Feed=Glc/Sf；mL/min=Feed*1000/60；td=ln2/μ
// 调用示例 / usage:
//   // μ=0.04/h、Yxs=0.4、Sf=400 g/L、X=12 g/L、V=200 L
//   bOk := FC_DL_PharmaBioFedBatchFeedRate(rMu := 0.04, rYxs := 0.4, rSf := 400.0,
//            rX := 12.0, rV := 200.0, rGlcGph => rG, rFeedLph => rF,
//            rFeedMlMin => rM, rDoublingH => rT, bBad => bB);
//   // rG=0.04*12*200/0.4=240 g/h；rF=0.6 L/h；rM=10 mL/min；rT≈17.3 h
// 扫描周期 / scan:  补料速率重算周期（通常 1~10 min）调用；无状态，可重入
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBioFedBatchFeedRate : BOOL
VAR_INPUT
    rMu  : REAL;
    rYxs : REAL;
    rSf  : REAL;
    rX   : REAL;
    rV   : REAL;
END_VAR
VAR_OUTPUT
    rGlcGph    : REAL;
    rFeedLph   : REAL;
    rFeedMlMin : REAL;
    rDoublingH : REAL;
    bBad       : BOOL;
END_VAR
VAR CONSTANT
    DL_LN2 : REAL := 0.69314718;
END_VAR

FC_DL_PharmaBioFedBatchFeedRate := FALSE;
rGlcGph := 0.0; rFeedLph := 0.0; rFeedMlMin := 0.0; rDoublingH := 0.0; bBad := FALSE;

// 段 1｜入参校验：Yxs 与 Sf 都是除数
IF rMu < 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rYxs <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF rSf <= 0.0 THEN
    bBad := TRUE; RETURN;
END_IF;
IF (rX < 0.0) OR (rV <= 0.0) THEN
    bBad := TRUE; RETURN;
END_IF;

// 段 2｜质量流率：底物需求 = 细胞生成量 / 得率
rGlcGph := rMu * rX * rV / rYxs;

// 段 3｜体积流率
rFeedLph := rGlcGph / rSf;
rFeedMlMin := rFeedLph * 1000.0 / 60.0;

// 段 4｜倍增时间（μ=0 时为无穷大，用 0 表示"不增长"避免除零）
IF rMu > 0.0 THEN
    rDoublingH := DL_LN2 / rMu;
ELSE
    rDoublingH := 0.0;
END_IF;

FC_DL_PharmaBioFedBatchFeedRate := TRUE;
END_FUNCTION
