(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CncThermalDriftComp
 * 类型 (Type)           : FB（功能块，带状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床·热漂移补偿
 * 功能 (Function)       :
 *   主轴热伸长的一阶惯性跟踪与补偿量输出（带状态的功能块）。
 *     稳态伸长 Lss = k × (n/n_rated)²   [µm]，k 为实测稳态伸长（ISO 230-3 试验值）
 *     一阶跟踪：L ← L + (Lss − L) × Δt/τ，τ 为主轴热时间常数（典型 20~40 min）
 *   为什么用一阶而不是查表：开机曲线与停机冷却曲线不对称（冷却更慢），查表只能覆盖
 *   升速过程；一阶式同一组参数可双向工作，且 Δt 变化时只需改一个除数。
 *   补偿量取 −L 加到 Z 轴偏置：主轴伸长会让刀具“多下”，必须反向补。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算补偿量，不写偏置；bEnable=FALSE 时保持当前值并停止跟踪
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bEnable       : BOOL                     ｜ 使能跟踪
// [IN  ] bReset        : BOOL                     ｜ 复位伸长量为 0（换刀/长时间停机后）
// [IN  ] fRpm          : REAL                     ｜ 主轴实际转速 r/min（0..30000）
// [IN  ] fRatedRpm     : REAL                     ｜ 额定转速 r/min（>0）
// [IN  ] fKssUm        : REAL                     ｜ 额定转速稳态伸长 µm（0..200）
// [IN  ] fTauMin       : REAL                     ｜ 热时间常数 min（1..200）
// [IN  ] fDtS          : REAL                     ｜ 本周期时长 s（0.001..1）
// [OUT ] fDriftUm      : REAL                     ｜ 当前热伸长 µm
// [OUT ] fCompUm       : REAL                     ｜ 应叠加的补偿量 µm（=−伸长）
// [OUT ] bSettled      : BOOL                     ｜ 与稳态差小于 1 µm
// 计算口径 / formula: Lss = k·(n/n_rated)²；L <- L+(Lss-L)·Δt/τ
// 调用示例 / usage:
//   fbTherm(bEnable := bRun, bReset := fbReset, fRpm := fSpd, fRatedRpm := 12000.0,
//           fKssUm := 45.0, fTauMin := 30.0, fDtS := 0.004,
//           fDriftUm => fD, fCompUm => fC, bSettled => bS);
//   // 12000 r/min 稳态 45 µm；30 min 时间常数下约 2 h 到 98 %，补偿量 -45 µm 量级
// 扫描周期 / scan:  与位置环同周期（1~10 ms）调用；Δt 由外部按实际周期给，本块不做定时
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_CncThermalDriftComp
VAR_INPUT
    bEnable        : BOOL;
    bReset         : BOOL;
    fRpm           : REAL;
    fRatedRpm      : REAL;
    fKssUm         : REAL;
    fTauMin        : REAL;
    fDtS           : REAL;
END_VAR
VAR_OUTPUT
    fDriftUm       : REAL;
    fCompUm        : REAL;
    bSettled       : BOOL;
END_VAR
VAR
    fLss           : REAL;
    fRatio         : REAL;
    fAlpha         : REAL;
END_VAR
// 段 1｜复位优先
IF bReset THEN
    fDriftUm := 0.0;
END_IF;

IF NOT bEnable THEN
    // 不使能时冻结当前值，补偿量按冻结值给，避免松使能瞬间跳变
    fCompUm := -fDriftUm;
    bSettled := FALSE;
    RETURN;
END_IF;

IF (fRatedRpm <= 0.0) OR (fTauMin <= 0.0) OR (fDtS <= 0.0) THEN
    fCompUm := -fDriftUm;
    bSettled := FALSE;
    RETURN;
END_IF;

// 段 2｜稳态伸长随转速平方增长
fRatio := fRpm / fRatedRpm;
IF fRatio < 0.0 THEN fRatio := 0.0; END_IF;
IF fRatio > 1.5 THEN fRatio := 1.5; END_IF;
fLss := fKssUm * fRatio * fRatio;

// 段 3｜一阶跟踪：步长系数钳到 0..1，防止 Δt 突跳造成过冲
fAlpha := (fDtS / 60.0) / fTauMin;
IF fAlpha > 1.0 THEN fAlpha := 1.0; END_IF;
fDriftUm := fDriftUm + (fLss - fDriftUm) * fAlpha;

// 段 4｜输出补偿量与稳态判定
fCompUm := -fDriftUm;
bSettled := ABS(fLss - fDriftUm) < 1.0;
END_FUNCTION_BLOCK
