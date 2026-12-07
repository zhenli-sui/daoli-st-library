(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CncCuttingPower
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·机床·切削功率
 * 功能 (Function)       :
 *   由比切削力与材料去除率折算净切削功率与主轴扭矩。
 *     Pc = kc × MRR / 60000   [kW]，kc 单位 N/mm²，MRR 单位 cm³/min
 *     Mc = Pc × 9549 / n      [N·m]
 *   kc 随材料与切屑厚度变化：45 钢约 1800~2200 N/mm²，铸铁 1200~1500，铝合金 700~900。
 *   为什么必须给 kc 而不是查表硬编码：同一牌号不同热处理状态差 30%，硬编码会让功率
 *   估算偏差直接压到主轴选型上；kc 由工艺员按实测或供应商样本填入并留档。
 *   输出同时给“主轴额定功率占比”，超过 85% 置 bNearLimit：长期满功率会加速主轴轴承温升。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 16461（切削加工术语）、ISO 8688（铣削刀具寿命试验）、Sandvik Coromant《Metal Cutting Technology》技术手册第 3~5 章（kc 比切削力、MRR 与功率）、F. W. Taylor《On the Art of Cutting Metals》(1907) 刀具寿命方程、ISO 230-3（机床热变形试验）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只估算，不设限；kc 或 MRR 非正时 bOk=FALSE
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fKc           : REAL                     ｜ 比切削力 N/mm²（300..5000）
// [IN  ] fMrr          : REAL                     ｜ 材料去除率 cm³/min（>0）
// [IN  ] fRpm          : REAL                     ｜ 主轴转速 r/min（>0）
// [IN  ] fPmotorKw     : REAL                     ｜ 主轴电机额定功率 kW（>0）
// [OUT ] fPcKw         : REAL                     ｜ 净切削功率 kW
// [OUT ] fTorqueNm     : REAL                     ｜ 切削扭矩 N·m
// [OUT ] fLoadPct      : REAL                     ｜ 占额定功率 %
// [OUT ] bNearLimit    : BOOL                     ｜ 负载超过 85%
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Pc = kc·MRR/60000；Mc = Pc·9549/n
// 调用示例 / usage:
//   bOk := FC_DL_CncCuttingPower(fKc := 2000.0, fMrr := 19.2, fRpm := 6000.0,
//            fPmotorKw := 11.0, fPcKw => fP, fTorqueNm => fT, fLoadPct => fL,
//            bNearLimit => bN, bOk => bV);
//   // Pc = 2000×19.2/60000 = 0.64 kW；M = 0.64×9549/6000 = 1.02 N·m；负载 5.8 %
// 扫描周期 / scan:  工艺编排时调用；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CncCuttingPower : BOOL
VAR_INPUT
    fKc            : REAL;
    fMrr           : REAL;
    fRpm           : REAL;
    fPmotorKw      : REAL;
END_VAR
VAR_OUTPUT
    fPcKw          : REAL;
    fTorqueNm      : REAL;
    fLoadPct       : REAL;
    bNearLimit     : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fPcKw := 0.0; fTorqueNm := 0.0; fLoadPct := 0.0; bNearLimit := FALSE;
IF (fKc < 300.0) OR (fKc > 5000.0) OR (fMrr <= 0.0) OR (fRpm <= 0.0) OR (fPmotorKw <= 0.0) THEN
    FC_DL_CncCuttingPower := FALSE;
    RETURN;
END_IF;

// 段 1｜净切削功率：N/mm² × cm³/min → 系数 60000
fPcKw := (fKc * fMrr) / 60000.0;

// 段 2｜扭矩：P(kW)×9549/n(rpm)
fTorqueNm := (fPcKw * 9549.0) / fRpm;

// 段 3｜主轴负载占比
fLoadPct := fPcKw / fPmotorKw * 100.0;
bNearLimit := fLoadPct > 85.0;

bOk := TRUE;
FC_DL_CncCuttingPower := bOk;
END_FUNCTION
