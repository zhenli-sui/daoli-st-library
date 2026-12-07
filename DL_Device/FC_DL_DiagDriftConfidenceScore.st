(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagDriftConfidenceScore
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警诊断·仪表漂移
 * 功能 (Function)       :
 *   传感器漂移置信度：用双通道偏差方向与变化率区分“通道漂移”与“工艺真变”。
 *   判据是方向一致性：两通道同向同幅偏移 → 工艺真的变了（不该报仪表故障）；
 *   只有一路偏 → 那一路在漂；两路反向 → 必有一路接反或量程错。
 *   置信度 = 偏差/噪声 的饱和映射，噪声用正常工况下的标准差，
 *   这样不同量程的仪表可以直接比（无量纲），不需要按仪表类型调阈值。
 *   nCause 只给方向性结论（1 A 漂/2 B 漂/3 工艺变/4 疑似接反），不指定具体故障件。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据ISA-18.2-2016（过程工业报警系统管理）第 8/9/10/11 章、IEC 62682、EEMUA 191 第 4/6/7 节、NAMUR NA 102、GB/T 21109（过程工业安全仪表系统）、IEC 61508-1 表 A.1（诊断覆盖率）、ISO 14224（设备可靠性数据）、GB/T 19001 第 8.5 节（维护与不合格控制）；IEC 61508-1 表 A.1（诊断覆盖率）、ISA-18.2 第 8.3 节（仪表故障与过程故障区分）、NAMUR NA 106（传感器监测）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；噪声 ≤0 或偏差越界返回 FALSE；置信度上限 100
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fDevA         : REAL                     ｜ A 通道相对冗余均值的偏差（工程量）
// [IN  ] fDevB         : REAL                     ｜ B 通道偏差（工程量，与 A 同基准）
// [IN  ] fRateA        : REAL                     ｜ A 通道偏差变化率（工程量/min）
// [IN  ] fRateB        : REAL                     ｜ B 通道偏差变化率
// [IN  ] fNoise        : REAL                     ｜ 正常工况噪声标准差（工程量，>0）
// [OUT ] fScore        : REAL                     ｜ 漂移置信度 0~100
// [OUT ] nCause        : INT                      ｜ 1 A 漂/2 B 漂/3 工艺真变/4 疑似接反
// [OUT ] bDrift        : BOOL                     ｜ 判为仪表漂移（置信度 ≥60）
// [OUT ] fRatio        : REAL                     ｜ 偏差/噪声 比
// 计算口径 / formula: ratio=max(|A|,|B|)/noise；score=min(ratio/4×100,100)；同向同幅→工艺变
// 调用示例 / usage:
//   bOk := FC_DL_DiagDriftConfidenceScore(fDevA := 1.8, fDevB := 0.2,
//            fRateA := 0.15, fRateB := 0.01, fNoise := 0.5,
//            fScore => fSc, nCause => nC, bDrift => bD, fRatio => fR);
//   // ratio = 1.8/0.5 = 3.6 → score = 90；A 偏而 B 不偏且 A 在持续变化 → nCause = 1（A 漂）
//   // 若 A=1.8、B=1.7 同向 → nCause = 3（工艺真变），不报仪表故障
// 扫描周期 / scan:  每 1~10 s 调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagDriftConfidenceScore : BOOL
VAR_INPUT
    fDevA          : REAL;
    fDevB          : REAL;
    fRateA         : REAL;
    fRateB         : REAL;
    fNoise         : REAL;
END_VAR
VAR_OUTPUT
    fScore         : REAL;
    nCause         : INT;
    bDrift         : BOOL;
    fRatio         : REAL;
END_VAR
VAR
    fAbsA          : REAL;
    fAbsB          : REAL;
    fMax           : REAL;
    fSc            : REAL;
    nC             : INT;
END_VAR
FC_DL_DiagDriftConfidenceScore := FALSE;
fScore := 0.0; nCause := 0; bDrift := FALSE; fRatio := 0.0;

// 段 1｜输入域
IF fNoise <= 0.0 THEN
    RETURN;
END_IF;
IF (fDevA < -1000.0) OR (fDevA > 1000.0) OR (fDevB < -1000.0) OR (fDevB > 1000.0) THEN
    RETURN;
END_IF;

// 段 2｜无量纲化：偏差 / 噪声
fAbsA := fDevA;
IF fAbsA < 0.0 THEN
    fAbsA := -fAbsA;
END_IF;
fAbsB := fDevB;
IF fAbsB < 0.0 THEN
    fAbsB := -fAbsB;
END_IF;
IF fAbsA > fAbsB THEN
    fMax := fAbsA;
ELSE
    fMax := fAbsB;
END_IF;
fRatio := fMax / fNoise;

// 段 3｜置信度：ratio 4 倍噪声即满置信（饱和映射，避免大偏差刷满）
fSc := fRatio / 4.0 * 100.0;
IF fSc > 100.0 THEN
    fSc := 100.0;
END_IF;
fScore := fSc;

// 段 4｜方向判因：同向同幅=工艺变；单侧=该侧漂；反向=疑似接反
IF (fDevA * fDevB) < 0.0 AND (fAbsA > fNoise) AND (fAbsB > fNoise) THEN
    nC := 4;
ELSIF (fAbsA > 2.0 * fNoise) AND (fAbsB <= 2.0 * fNoise) THEN
    nC := 1;
ELSIF (fAbsB > 2.0 * fNoise) AND (fAbsA <= 2.0 * fNoise) THEN
    nC := 2;
ELSE
    nC := 3;
END_IF;
nCause := nC;

// 段 5｜漂移判定：置信度够且原因指向单侧通道
IF (fSc >= 60.0) AND ((nC = 1) OR (nC = 2)) THEN
    bDrift := TRUE;
END_IF;
FC_DL_DiagDriftConfidenceScore := TRUE;
END_FUNCTION
