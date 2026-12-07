(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperCdProfileDeviation
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   横向（CD）定量偏差统计与执行器调整量：
 *      由 N 个执行器分区的定量样本算全幅均值、样本标准差（n−1）、2σ 带、最差分区，
 *      再按分区增益反算该区执行器（稀释水阀 / 唇口微调螺栓）需要走多少工程单位。
 *      为什么用 n−1：分区样本是抽样，用总体标准差会把偏差低估 10%~15%，
 *      导致"看板合格、实物超差"。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 分区数 2~32；样本 g/m²；增益 = 每单位执行器行程引起的定量变化 g/m²
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nZone          : INT                        ｜ 有效分区数 2~32
// [IN  ] aGsm           : ARRAY[1..32] OF REAL       ｜ 各分区定量 g/m²
// [IN  ] fTargetGsm     : REAL                       ｜ 目标定量 g/m²
// [IN  ] fActGain       : REAL                       ｜ 分区增益 g/m² per 单位行程
// [OUT ] fMeanGsm       : REAL                       ｜ 全幅均值 g/m²
// [OUT ] fTwoSigma      : REAL                       ｜ 2σ 带宽 g/m²
// [OUT ] nWorstZone     : INT                        ｜ 最差分区号（1 基）
// [OUT ] fActDelta      : REAL                       ｜ 最差区执行器调整量（工程单位）
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] i              : INT                        ｜ 分区循环变量
// [LOC ] fSum           : REAL                       ｜ 定量累加
// [LOC ] fVar           : REAL                       ｜ 样本方差
// [LOC ] fMaxAbs        : REAL                       ｜ 最大绝对偏差
// 计算口径 / formula: mean=Σx/n；s=√(Σ(x−mean)²/(n−1))；2σ=2s；Δact=(mean−x_worst)/gain
// 调用示例 / usage:
//   bV := FC_DL_PaperCdProfileDeviation(nZone := 8, aGsm := aG, fTargetGsm := 80.0, fActGain := 2.0,
//                 fMeanGsm => fM, fTwoSigma => f2s, nWorstZone => nW, fActDelta => fD, bOk => bOk);
//         // 均值 80.375；2σ ≈ 3.20；最差第 5 区（84.0）；Δact ≈ −1.81
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperCdProfileDeviation : BOOL
VAR_INPUT
    nZone          : INT                       ;  // 有效分区数 2~32 / Number of valid zones
    aGsm           : ARRAY[1..32] OF REAL      ;  // 各分区定量 g/m² / Grammage per zone
    fTargetGsm     : REAL                      ;  // 目标定量 g/m² / Target grammage
    fActGain       : REAL                      ;  // 分区增益 g/m² per 单位行程 / Zone actuator gain
END_VAR
VAR_OUTPUT
    fMeanGsm       : REAL                      ;  // 全幅均值 g/m² / Cross-direction mean
    fTwoSigma      : REAL                      ;  // 2σ 带宽 g/m² / Two-sigma band
    nWorstZone     : INT                       ;  // 最差分区号（1 基） / Worst zone index
    fActDelta      : REAL                      ;  // 最差区执行器调整量（工程单位） / Actuator correction for the worst zone
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    i              : INT                       ;  // 分区循环变量 / Zone loop index
    fSum           : REAL                      ;  // 定量累加 / Grammage accumulator
    fVar           : REAL                      ;  // 样本方差 / Sample variance
    fMaxAbs        : REAL                      ;  // 最大绝对偏差 / Largest absolute deviation
END_VAR
VAR CONSTANT
    DL_CD_TINY           : REAL       := 0.000001      ;  // 微小量哨兵 / Tiny sentinel
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperCdProfileDeviation := FALSE;
bOk := FALSE;
fMeanGsm := 0.0; fTwoSigma := 0.0; nWorstZone := 0; fActDelta := 0.0;

(* 段 1：全域闸 *)
IF (nZone < 2) OR (nZone > 32) THEN RETURN; END_IF;                  // 分区数越界 / Zone count out of range
IF (fTargetGsm < 20.0) OR (fTargetGsm > 400.0) THEN RETURN; END_IF;  // 目标定量越界 / Target out of range
IF (fActGain < 0.05) OR (fActGain > 5.0) THEN RETURN; END_IF;        // 增益越界 / Gain out of range
FOR i := 1 TO nZone DO
    IF (aGsm[i] < 1.0) OR (aGsm[i] > 600.0) THEN RETURN; END_IF;     // 分区样本越界 / Zone sample out of range
END_FOR;

(* 段 2：均值 *)
fSum := 0.0;
FOR i := 1 TO nZone DO
    fSum := fSum + aGsm[i];
END_FOR;
fMeanGsm := fSum / INT_TO_REAL(nZone);

(* 段 3：样本方差（n−1）与最差分区 *)
fVar := 0.0;
fMaxAbs := -1.0;
nWorstZone := 1;
FOR i := 1 TO nZone DO
    fVar := fVar + (aGsm[i] - fMeanGsm) * (aGsm[i] - fMeanGsm);
    IF ABS(aGsm[i] - fMeanGsm) > fMaxAbs THEN
        fMaxAbs := ABS(aGsm[i] - fMeanGsm);
        nWorstZone := i;
    END_IF;
END_FOR;
fTwoSigma := 2.0 * SQRT(fVar / INT_TO_REAL(nZone - 1));

(* 段 4：执行器调整量（把最差区拉回均值） *)
fActDelta := (fMeanGsm - aGsm[nWorstZone]) / fActGain;

bOk := TRUE;
FC_DL_PaperCdProfileDeviation := bOk;

END_FUNCTION
