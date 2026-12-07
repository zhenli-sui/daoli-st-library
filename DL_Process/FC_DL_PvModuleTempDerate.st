(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvModuleTempDerate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏·温度降额
 * 功能 (Function)       :
 *   组件工作温度与功率温度降额。电池温度按 NOCT 经验式由环温与辐照推算：
 *     Tc = Ta + (NOCT − 20)/800 × G
 *     P/Pstc = 1 + γ/100 × (Tc − 25)，γ 为功率温度系数（晶硅典型 −0.35 %/℃）
 *   为什么要显式算 Tc 而不是直接用环温：夏季正午 G=900 W/m²、Ta=35 ℃ 时，
 *   Tc 可达 65 ℃，比环温高 30 ℃，直接按环温算会把降额漏掉 10 个百分点。
 *   同时给出高温告警位：Tc 超 65 ℃ 时组件长期工作在该区间会加速 PID 与背板老化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据IEC 60904-1（光伏电流-电压特性测量）、IEC 61215/61730（组件设计鉴定）、IEC 62548（光伏阵列设计）、GB/T 19964（光伏发电站接入电力系统技术规定）、IEC 62446-1（并网系统文档与验收）、IEC 62619/62933-5-2（储能安全）、IEEE 1188（铅酸）与 GB/T 36276（电力储能用锂离子电池）第 6 章容量与效率试验
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 只算温度与降额系数，不做功率限发；输入越界时 bOk=FALSE 且降额取 1.0
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTa           : REAL                     ｜ 环境温度 ℃（−40..60）
// [IN  ] fG            : REAL                     ｜ 面内辐照度 W/m²（0..1400）
// [IN  ] fNoct         : REAL                     ｜ 标称工作温度 ℃（典型 45）
// [IN  ] fGammaPct     : REAL                     ｜ 功率温度系数 %/℃（典型 −0.35）
// [OUT ] fTc           : REAL                     ｜ 推算电池温度 ℃
// [OUT ] fDerate       : REAL                     ｜ 功率降额系数（0.5..1.05）
// [OUT ] bHot          : BOOL                     ｜ 电池温度超过 65 ℃
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: Tc = Ta + (NOCT−20)/800×G；Derate = 1 + γ/100×(Tc−25)
// 调用示例 / usage:
//   bOk := FC_DL_PvModuleTempDerate(fTa := 35.0, fG := 900.0, fNoct := 45.0,
//            fGammaPct := -0.35, fTc => fT, fDerate => fD, bHot => bH, bOk => bV);
//   // Tc = 35 + 25/800×900 = 63.1 ℃；Derate = 1 − 0.0035×38.1 = 0.867
// 扫描周期 / scan:  每 1~5 min 随辐照仪刷新；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvModuleTempDerate : BOOL
VAR_INPUT
    fTa            : REAL;
    fG             : REAL;
    fNoct          : REAL;
    fGammaPct      : REAL;
END_VAR
VAR_OUTPUT
    fTc            : REAL;
    fDerate        : REAL;
    bHot           : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fD             : REAL;
END_VAR
bOk := FALSE; fTc := fTa; fDerate := 1.0; bHot := FALSE;
IF (fTa < -40.0) OR (fTa > 60.0) OR (fG < 0.0) OR (fG > 1400.0) THEN
    FC_DL_PvModuleTempDerate := FALSE;
    RETURN;
END_IF;
IF (fNoct < 30.0) OR (fNoct > 60.0) THEN
    FC_DL_PvModuleTempDerate := FALSE;
    RETURN;
END_IF;

// 段 1｜NOCT 温升：800 W/m² 下温升 (NOCT−20)，按辐照线性缩放
fTc := fTa + ((fNoct - 20.0) / 800.0) * fG;
bHot := fTc > 65.0;

// 段 2｜功率温度系数（负值），并钳到物理可行域
fD := fTc - 25.0;
fDerate := 1.0 + (fGammaPct / 100.0) * fD;
IF fDerate > 1.05 THEN fDerate := 1.05; END_IF;
IF fDerate < 0.50 THEN fDerate := 0.50; END_IF;

bOk := TRUE;
FC_DL_PvModuleTempDerate := bOk;
END_FUNCTION
