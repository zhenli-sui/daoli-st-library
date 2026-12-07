(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotFixtureRepeatability
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机器人上下料
 * 功能 (Function)       :
 *   夹具重复定位精度与工序能力（Cp/Cpk）：
 *      σ 由 n 次落位偏差算样本标准差；Cp = 2T/(6σ)，Cpk = min(USL−μ, μ−LSL)/(3σ)，LSL=−T、USL=+T。
 *      为什么重复性要用 Cp/Cpk 而不是只看最大值：最大值受单次异常点支配，
 *      连续 30 次的分布宽度才决定"会不会偶发撞机/放偏"，Cp<1.33 的夹具在高速节拍下必然出问题。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 10218-1/-2（工业机器人安全）、ISO/TS 15066（协作机器人）、ISO 9283（机器人性能试验）、VDI 2860（机器人工位节拍）、FANUC/ABB 应用手册上下料章节；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 样本数 5~32、偏差 mm（带符号）、公差 ±mm
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nSample        : INT                        ｜ 样本数 5~32
// [IN  ] aDevMm         : ARRAY[1..32] OF REAL       ｜ 落位偏差 mm
// [IN  ] fTolMm         : REAL                       ｜ 单边公差 mm
// [OUT ] fMeanMm        : REAL                       ｜ 平均偏差 mm
// [OUT ] fStdMm         : REAL                       ｜ 样本标准差 mm
// [OUT ] fCp            : REAL                       ｜ 潜在能力 Cp
// [OUT ] fCpk           : REAL                       ｜ 实际能力 Cpk
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] i              : INT                        ｜ 样本循环变量
// [LOC ] fSum           : REAL                       ｜ 偏差累加
// [LOC ] fVar           : REAL                       ｜ 平方和
// [LOC ] fUp            : REAL                       ｜ 上偏余量 mm
// [LOC ] fLow           : REAL                       ｜ 下偏余量 mm
// 计算口径 / formula: μ=Σx/n；σ=√(Σ(x−μ)²/(n−1))；Cp=2T/(6σ)；Cpk=min(T−μ,μ+T)/(3σ)
// 调用示例 / usage:
//   bV := FC_DL_RobotFixtureRepeatability(nSample := 8, aDevMm := aD, fTolMm := 0.20,
//                 fMeanMm => fM, fStdMm => fS, fCp => fC, fCpk => fK, bOk => bOk);
//         // 示例偏差均值 +0.05、σ≈0.032 → Cp≈2.1、Cpk≈1.6
// 扫描周期 / scan:  换型/示教或节拍仿真时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_RobotFixtureRepeatability : BOOL
VAR_INPUT
    nSample        : INT                       ;  // 样本数 5~32 / Sample count
    aDevMm         : ARRAY[1..32] OF REAL      ;  // 落位偏差 mm / Placement deviation
    fTolMm         : REAL                      ;  // 单边公差 mm / One-sided tolerance
END_VAR
VAR_OUTPUT
    fMeanMm        : REAL                      ;  // 平均偏差 mm / Mean deviation
    fStdMm         : REAL                      ;  // 样本标准差 mm / Sample standard deviation
    fCp            : REAL                      ;  // 潜在能力 Cp / Potential capability
    fCpk           : REAL                      ;  // 实际能力 Cpk / Actual capability
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    i              : INT                       ;  // 样本循环变量 / Sample loop index
    fSum           : REAL                      ;  // 偏差累加 / Deviation accumulator
    fVar           : REAL                      ;  // 平方和 / Sum of squares
    fUp            : REAL                      ;  // 上偏余量 mm / Upper margin
    fLow           : REAL                      ;  // 下偏余量 mm / Lower margin
END_VAR
VAR CONSTANT
    DL_FX_SIGMA_MIN      : REAL       := 0.0001        ;  // σ 下限（防除零） / Sigma floor
END_VAR

(* 段 0：出口预置 *)
FC_DL_RobotFixtureRepeatability := FALSE;
bOk := FALSE;
fMeanMm := 0.0; fStdMm := 0.0; fCp := 0.0; fCpk := 0.0;

(* 段 1：全域闸 *)
IF (nSample < 5) OR (nSample > 32) THEN RETURN; END_IF;                // 样本数越界 / Sample count out of range
IF (fTolMm < 0.01) OR (fTolMm > 20.0) THEN RETURN; END_IF;             // 公差越界 / Tolerance out of range
FOR i := 1 TO nSample DO
    IF ABS(aDevMm[i]) > 50.0 THEN RETURN; END_IF;                      // 样本越界 / Sample out of range
END_FOR;

(* 段 2：均值与标准差 *)
fSum := 0.0;
FOR i := 1 TO nSample DO
    fSum := fSum + aDevMm[i];
END_FOR;
fMeanMm := fSum / INT_TO_REAL(nSample);
fVar := 0.0;
FOR i := 1 TO nSample DO
    fVar := fVar + (aDevMm[i] - fMeanMm) * (aDevMm[i] - fMeanMm);
END_FOR;
fStdMm := SQRT(fVar / INT_TO_REAL(nSample - 1));
IF fStdMm < DL_FX_SIGMA_MIN THEN fStdMm := DL_FX_SIGMA_MIN; END_IF;    // 防除零 / Division guard

(* 段 3：Cp / Cpk *)
fCp := (2.0 * fTolMm) / (6.0 * fStdMm);
fUp := fTolMm - fMeanMm;
fLow := fMeanMm + fTolMm;
IF fUp < fLow THEN
    fCpk := fUp / (3.0 * fStdMm);
ELSE
    fCpk := fLow / (3.0 * fStdMm);
END_IF;

bOk := TRUE;
FC_DL_RobotFixtureRepeatability := bOk;

END_FUNCTION
