(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperWhiteWaterClarifierLoad
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   白水回收澄清器的固体负荷与水力负荷校核：
 *      固体负荷 kg/h = 流量 × 入口悬浮物；水力负荷 m³/(m²·h) = 流量 / 沉降面积。
 *      为什么两个都要看：固体负荷决定排泥周期，水力负荷决定是否翻池（超过 25 m³/(m²·h) 细纤维会被带走），
 *      只按其中一个选型是白水系统最常见的超载来源。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 流量 m³/h、悬浮物 mg/L（=g/m³）、面积 m²
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fFlowM3h       : REAL                       ｜ 白水流量 m³/h
// [IN  ] fInSsmgL       : REAL                       ｜ 入口悬浮物 mg/L
// [IN  ] fOutSsmgL      : REAL                       ｜ 出口悬浮物 mg/L
// [IN  ] fAreaM2        : REAL                       ｜ 沉降面积 m²
// [OUT ] fSolidsKgH     : REAL                       ｜ 固体负荷 kg/h
// [OUT ] fHydLoad       : REAL                       ｜ 水力负荷 m³/(m²·h)
// [OUT ] fRemovalPct    : REAL                       ｜ 去除率 %
// [OUT ] bOverloaded    : BOOL                       ｜ 水力负荷超 25 m³/(m²·h)
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fDelta         : REAL                       ｜ 进出口浓度差 mg/L
// 计算口径 / formula: L = Q·Cin/1000；q = Q/A；η = (Cin−Cout)/Cin·100
// 调用示例 / usage:
//   bV := FC_DL_PaperWhiteWaterClarifierLoad(fFlowM3h := 800.0, fInSsmgL := 1200.0, fOutSsmgL := 80.0,
//                 fAreaM2 := 60.0, fSolidsKgH => fL, fHydLoad => fQ, fRemovalPct => fEta,
//                 bOverloaded => bOv, bOk => bOk);
//         // 960 kg/h；13.33 m³/(m²·h)；去除率 93.3%
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperWhiteWaterClarifierLoad : BOOL
VAR_INPUT
    fFlowM3h       : REAL                      ;  // 白水流量 m³/h / White water flow
    fInSsmgL       : REAL                      ;  // 入口悬浮物 mg/L / Inlet suspended solids
    fOutSsmgL      : REAL                      ;  // 出口悬浮物 mg/L / Outlet suspended solids
    fAreaM2        : REAL                      ;  // 沉降面积 m² / Settling area
END_VAR
VAR_OUTPUT
    fSolidsKgH     : REAL                      ;  // 固体负荷 kg/h / Solids load
    fHydLoad       : REAL                      ;  // 水力负荷 m³/(m²·h) / Hydraulic loading rate
    fRemovalPct    : REAL                      ;  // 去除率 % / Removal efficiency
    bOverloaded    : BOOL                      ;  // 水力负荷超 25 m³/(m²·h) / Hydraulic overload flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fDelta         : REAL                      ;  // 进出口浓度差 mg/L / Concentration drop
END_VAR
VAR CONSTANT
    DL_WW_HYD_MAX        : REAL       := 25.0          ;  // 水力负荷上限 m³/(m²·h) / Hydraulic loading limit
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperWhiteWaterClarifierLoad := FALSE;
bOk := FALSE; bOverloaded := FALSE;
fSolidsKgH := 0.0; fHydLoad := 0.0; fRemovalPct := 0.0;

(* 段 1：全域闸 *)
IF (fFlowM3h < 10.0) OR (fFlowM3h > 8000.0) THEN RETURN; END_IF;     // 流量越界 / Flow out of range
IF (fInSsmgL < 50.0) OR (fInSsmgL > 20000.0) THEN RETURN; END_IF;    // 入口浓度越界 / Inlet out of range
IF (fOutSsmgL < 0.0) THEN RETURN; END_IF;                            // 负浓度非法 / Negative outlet
IF (fOutSsmgL > fInSsmgL) THEN RETURN; END_IF;                       // 出口不能高于入口 / Outlet above inlet
IF (fAreaM2 < 1.0) OR (fAreaM2 > 2000.0) THEN RETURN; END_IF;        // 面积越界 / Area out of range

(* 段 2：负荷计算 *)
fSolidsKgH := fFlowM3h * fInSsmgL / 1000.0;                          // g/h → kg/h / kg per hour
fHydLoad := fFlowM3h / fAreaM2;                                      // m³/(m²·h) / Hydraulic rate
fDelta := fInSsmgL - fOutSsmgL;
IF fInSsmgL > 0.0 THEN
    fRemovalPct := fDelta / fInSsmgL * 100.0;
END_IF;

bOverloaded := fHydLoad > DL_WW_HYD_MAX;
bOk := TRUE;
FC_DL_PaperWhiteWaterClarifierLoad := bOk;

END_FUNCTION
