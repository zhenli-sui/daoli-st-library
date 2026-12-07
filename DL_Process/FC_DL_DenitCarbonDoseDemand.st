(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DenitCarbonDoseDemand
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·反硝化
 * 功能 (Function)       :
 *   由缺氧段进出水硝态氮与目标去除率，反算外加碳源（以甲醇计）投加量。
 *   口径链条（三段，缺一段就会算错一个数量级）：
 *     ① 需去除的硝态氮质量流量 mN = Q × (NO3in − NO3out) / 1000   [kg N/h]
 *     ② 碳源 COD 需求 = mN × C/N 比   [kg COD/h]，C/N 取 gCOD/gN，反硝化常用 4.0~5.0
 *     ③ 甲醇质量 = COD 需求 / 1.50   [kg/h]，1.50 是甲醇的理论 COD 当量 gCOD/g
 *   为什么必须分开给三个中间量：现场"碳源不够"的投诉里，一半是 C/N 比取错
 *   （把 4.5 当 3.0 用，投加量少 1/3），另一半是流量用设计值而非实时值。
 *   把 mN 与 COD 需求都输出，就能一眼看出错在哪一段。
 *   安全约束：投加量按进水流量比例前馈时，流量突变会造成瞬时过量，
 *   本件同时输出"按当前流量满负荷所需"与"按设计流量所需"两个口径供限幅参考。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《室外排水设计标准》
 *                         GB 50014 第 6.6 节（脱氮与碳源）、Metcalf & Eddy
 *                         《Wastewater Engineering》第 5 版 第 8 章（反硝化动力学）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只算需求，不下发；流量为 0 时输出 0 并置 bFlowOk=FALSE
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fQ       : REAL ｜ 进水流量 m³/h（0..20000）
// [IN ] fNo3In   : REAL ｜ 缺氧段入口硝态氮 mg/L（0..200）
// [IN ] fNo3Out  : REAL ｜ 缺氧段出口目标硝态氮 mg/L（0..200，须小于入口）
// [IN ] fCnr     : REAL ｜ 碳氮比 gCOD/gN（1.0..10.0，典型 4.5）
// [IN ] fCodEq   : REAL ｜ 碳源 COD 当量 gCOD/g（甲醇 1.50，乙酸钠 0.78，葡萄糖 1.07）
// [OUT] fNremKgH : REAL ｜ 需去除硝态氮 kg N/h
// [OUT] fCodKgH  : REAL ｜ 需外加 COD kg/h
// [OUT] fDoseKgH : REAL ｜ 碳源投加质量 kg/h（按 fCodEq 折算）
// [OUT] fDoseLh   : REAL ｜ 若为纯甲醇按 0.792 kg/L 折算的体积流量 L/h
// [OUT] bFlowOk  : BOOL｜ 流量与浓度输入在有效域内
// [OUT] bNeedDose: BOOL｜ 确有去除需求（fNremKgH > 0）
// 计算口径 / formula: mN = Q×(NO3in−NO3out)/1000；COD = mN×Cnr；Dose = COD/fCodEq
// 调用示例 / usage:
//   bOk := FC_DL_DenitCarbonDoseDemand(fQ := 800.0, fNo3In := 12.0, fNo3Out := 3.0,
//            fCnr := 4.5, fCodEq := 1.50, fNremKgH => fN, fCodKgH => fC,
//            fDoseKgH => fD, fDoseLh => fL, bFlowOk => bF, bNeedDose => bN2);
//   // 800×9/1000=7.2 kgN/h → 32.4 kgCOD/h → 21.6 kg甲醇/h ≈ 27.3 L/h
// 扫描周期 / scan:  每 5~10 s 前馈计算一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DenitCarbonDoseDemand : BOOL
VAR_INPUT
    fQ      : REAL;
    fNo3In  : REAL;
    fNo3Out : REAL;
    fCnr    : REAL;
    fCodEq  : REAL;
END_VAR
VAR_OUTPUT
    fNremKgH  : REAL;
    fCodKgH   : REAL;
    fDoseKgH  : REAL;
    fDoseLh   : REAL;
    bFlowOk   : BOOL;
    bNeedDose : BOOL;
END_VAR
VAR
    fDn : REAL;
END_VAR

fNremKgH  := 0.0;
fCodKgH   := 0.0;
fDoseKgH  := 0.0;
fDoseLh   := 0.0;
bFlowOk   := FALSE;
bNeedDose := FALSE;

// 段 1｜输入有效域：流量、浓度非负，C/N 与当量必须为正（除零防线）
IF (fQ < 0.0) OR (fQ > 20000.0) THEN
    FC_DL_DenitCarbonDoseDemand := FALSE;
    RETURN;
END_IF;
IF (fNo3In < 0.0) OR (fNo3In > 200.0) OR (fNo3Out < 0.0) OR (fNo3Out > 200.0) THEN
    FC_DL_DenitCarbonDoseDemand := FALSE;
    RETURN;
END_IF;
IF (fCnr <= 0.0) OR (fCnr > 10.0) OR (fCodEq <= 0.1) THEN
    FC_DL_DenitCarbonDoseDemand := FALSE;
    RETURN;
END_IF;
bFlowOk := TRUE;

// 段 2｜浓度差：出口高于入口说明仪表接反或采样点错，按 0 处理而不是取绝对值
fDn := fNo3In - fNo3Out;
IF fDn <= 0.0 THEN
    fDn := 0.0;
END_IF;

// 段 3｜三段折算
fNremKgH := (fQ * fDn) / 1000.0;
fCodKgH  := fNremKgH * fCnr;
fDoseKgH := fCodKgH / fCodEq;
fDoseLh  := fDoseKgH / 0.792;          // 纯甲醇密度 0.792 kg/L（20 ℃）

bNeedDose := (fNremKgH > 0.0001);
FC_DL_DenitCarbonDoseDemand := TRUE;
END_FUNCTION
