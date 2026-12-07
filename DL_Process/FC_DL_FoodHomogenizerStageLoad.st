(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FoodHomogenizerStageLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·食品饮料·均质
 * 功能 (Function)       :
 *   均质机两级压力分配与比能耗：总均质压力取一级表压（二级是背压，不叠加），
 *   二级压力应为一级的 5%~30%——低于 5% 阀座易空打、高于 30% 一级阀反而不做功。
 *   功率按 P = Δp·Q/η 折算，Δp 用 bar、Q 用 m³/h 时系数正好是 1/36（推导见公式行），
 *   比能耗再除以流量得 kWh/m³，这是乳品厂单吨电耗里最容易被忽略的一块。
 *   bStageOk 单独判压力分配，不参与 bOk——分配不合理是工艺调参问题，不是表计故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB 12693（乳制品良好生产规范）、GB 4789（微生物检验）、GB 14881（食品生产通用卫生规范）、3-A Sanitary Standards（美国乳品卫生标准）、EHEDG Guideline Doc.8/20（无菌灌装与清洗）、ISO 22000 / HACCP、ICUMSA GS4/3-13（折光锤度换算）、GB/T 18455 与 GB 50072（冷库与工艺管道）；GB/T 15685（均质机）、EHEDG Doc.8（在线清洗）、均质阀两级压降分配惯例（二级 = 一级 5%~30%，GEA/Tetra Pak 工艺手册第 4 章）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；效率给 0 或 >1 返回 FALSE；二级压力高于一级只置 bStageOk=FALSE 不报错
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fP1_bar       : REAL                     ｜ 一级均质压力 bar（表压）
// [IN  ] fP2_bar       : REAL                     ｜ 二级均质压力 bar（表压）
// [IN  ] fFlow_m3h     : REAL                     ｜ 通过量 m³/h
// [IN  ] fEff          : REAL                     ｜ 泵-阀组总效率 0.2~1.0（典型 0.55）
// [OUT ] fPower_kW     : REAL                     ｜ 轴功率 kW
// [OUT ] fSpecific_kWhm3 : REAL                     ｜ 比能耗 kWh/m³
// [OUT ] fStageRatio   : REAL                     ｜ 二级/一级压力比
// [OUT ] bStageOk      : BOOL                     ｜ 压力分配在 5%~30% 合理带
// 计算口径 / formula: P_kW = Δp_bar×Q_m3h/(36×η)；Δp 取一级表压；比能耗 = P/Q
// 调用示例 / usage:
//   bOk := FC_DL_FoodHomogenizerStageLoad(fP1_bar := 180.0, fP2_bar := 36.0,
//            fFlow_m3h := 5.0, fEff := 0.55, fPower_kW => fP,
//            fSpecific_kWhm3 => fE, fStageRatio => fR, bStageOk => bSt);
//   // 180×5/(36×0.55) = 45.5 kW；5 m³/h → 9.1 kWh/m³；36/180 = 20% 落在合理带
// 扫描周期 / scan:  每周期或每批次调用一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_FoodHomogenizerStageLoad : BOOL
VAR_INPUT
    fP1_bar        : REAL;
    fP2_bar        : REAL;
    fFlow_m3h      : REAL;
    fEff           : REAL;
END_VAR
VAR_OUTPUT
    fPower_kW      : REAL;
    fSpecific_kWhm3 : REAL;
    fStageRatio    : REAL;
    bStageOk       : BOOL;
END_VAR
VAR
    fRatio         : REAL;
END_VAR
FC_DL_FoodHomogenizerStageLoad := FALSE;
fPower_kW := 0.0; fSpecific_kWhm3 := 0.0; fStageRatio := 0.0; bStageOk := FALSE;

// 段 1｜输入域：效率必须落在 (0,1]，流量为正
IF (fEff <= 0.0) OR (fEff > 1.0) OR (fFlow_m3h <= 0.0) THEN
    RETURN;
END_IF;
IF (fP1_bar < 0.0) OR (fP2_bar < 0.0) OR (fP1_bar > 400.0) THEN
    RETURN;
END_IF;

// 段 2｜总压降取一级表压：二级是背压，不叠加（常见误算点）
fPower_kW := fP1_bar * fFlow_m3h / (36.0 * fEff);
fSpecific_kWhm3 := fPower_kW / fFlow_m3h;

// 段 3｜两级分配合理性：5%~30% 为工艺合理带
IF fP1_bar > 0.0 THEN
    fRatio := fP2_bar / fP1_bar;
ELSE
    fRatio := 0.0;
END_IF;
fStageRatio := fRatio;
IF (fRatio >= 0.05) AND (fRatio <= 0.30) THEN
    bStageOk := TRUE;
END_IF;
FC_DL_FoodHomogenizerStageLoad := TRUE;
END_FUNCTION
