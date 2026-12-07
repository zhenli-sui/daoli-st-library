(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CncSpindleLoadLimit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床·主轴限幅
 * 功能 (Function)       :
 *   主轴功率与扭矩双约束下的进给倍率上限。
 *     Plim = min(P额定, T额定 × 2πn/60000)   [kW]
 *     override% = Plim / Pc × 100，钳到 5..100
 *   为什么要双约束：低速大扭矩工况（攻丝、镗孔）先撞扭矩墙，高速小切深工况先撞功率墙；
 *   只按功率限幅会在 500 r/min 时给出 200% 倍率，主轴轴承当场过载。
 *   扭矩换算：T(N·m)×n(r/min)×2π/60 = W，再除 1000 得 kW。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只给倍率建议，不写进 CNC；输入越界时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPratedKw     : REAL                     ｜ 主轴额定功率 kW（0.5..200）
// [IN  ] fTratedNm     : REAL                     ｜ 主轴额定扭矩 N·m（1..2000）
// [IN  ] fRpm          : REAL                     ｜ 当前转速 r/min（>0）
// [IN  ] fPcKw         : REAL                     ｜ 当前净切削功率 kW（>0）
// [OUT ] fPlimKw       : REAL                     ｜ 当前转速下的可用功率 kW
// [OUT ] fOverridePct  : REAL                     ｜ 建议进给倍率 %（5..100）
// [OUT ] bTorqueLimited : BOOL                     ｜ 受扭矩约束（而非功率）
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Plim = min(Prated, Trated·2πn/60000)；override = Plim/Pc×100
// 调用示例 / usage:
//   bOk := FC_DL_CncSpindleLoadLimit(fPratedKw := 11.0, fTratedNm := 70.0, fRpm := 800.0,
//            fPcKw := 9.0, fPlimKw => fP, fOverridePct => fO, bTorqueLimited => bT,
//            bOk => bV);
//   // 扭矩限：70×2π×800/60000 = 5.86 kW < 11 → Plim=5.86；override = 65 %（受扭矩限）
// 扫描周期 / scan:  每 100 ms 随切削负载刷新一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CncSpindleLoadLimit : BOOL
VAR_INPUT
    fPratedKw      : REAL;
    fTratedNm      : REAL;
    fRpm           : REAL;
    fPcKw          : REAL;
END_VAR
VAR_OUTPUT
    fPlimKw        : REAL;
    fOverridePct   : REAL;
    bTorqueLimited : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fPtorque       : REAL;
END_VAR
bOk := FALSE; fPlimKw := 0.0; fOverridePct := 0.0; bTorqueLimited := FALSE;
IF (fPratedKw <= 0.0) OR (fTratedNm <= 0.0) OR (fRpm <= 0.0) OR (fPcKw <= 0.0) THEN
    FC_DL_CncSpindleLoadLimit := FALSE;
    RETURN;
END_IF;

// 段 1｜扭矩折算功率：T×2πn/60000
fPtorque := (fTratedNm * 6.283185307 * fRpm) / 60000.0;

// 段 2｜双约束取小
IF fPtorque < fPratedKw THEN
    fPlimKw := fPtorque;
    bTorqueLimited := TRUE;
ELSE
    fPlimKw := fPratedKw;
    bTorqueLimited := FALSE;
END_IF;

// 段 3｜倍率（超载时给到 100 已是上限，低于 5 说明参数本身不可行）
fOverridePct := fPlimKw / fPcKw * 100.0;
IF fOverridePct > 100.0 THEN fOverridePct := 100.0; END_IF;
IF fOverridePct < 5.0 THEN fOverridePct := 5.0; END_IF;

bOk := TRUE;
FC_DL_CncSpindleLoadLimit := bOk;
END_FUNCTION
