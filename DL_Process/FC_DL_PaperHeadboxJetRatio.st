(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperHeadboxJetRatio
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（流浆箱喷速比）
 * 功能 (Function)       : 唇口喷射速度与网速比（jet-to-wire ratio）核算。由唇口压差、
 *                         浆料密度与流量系数算喷速，除以成形网线速得分；同时由唇口
 *                         开度 × 幅宽反算体积流量。比值 <1 纤维取向被拉伸（纵横向
 *                         强度差拉大），>1 则絮聚加剧、成形变差，故只在小窗口内合格。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404-38 唇口喷速
 *                         v = Cd·sqrt(2Δp/ρ) 与《制浆造纸手册》第三册流浆箱章
 *                         「浆速网速比 0.95~1.05」；实现独立。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；SQRT 为标准函数。
 * 接口约定 (Contract)   : 压差 kPa、密度 kg/m³、开度 mm、幅宽 m、网速 m/min；
 *                         喷速 m/s，流量 m³/h，比值无因次。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rDpKpa    : REAL ｜ 唇口压差 kPa
// [IN   ] rRhoKgM3  : REAL ｜ 浆料密度 kg/m³（1.5% 浆约 1005）
// [IN   ] rCd       : REAL ｜ 流量系数 0.6~0.95
// [IN   ] rSlotMm   : REAL ｜ 唇口开度 mm
// [IN   ] rTrimM    : REAL ｜ 上网幅宽 m
// [IN   ] rWireMpm  : REAL ｜ 成形网线速 m/min
// [OUT  ] rJetMps   : REAL ｜ 唇口喷速 m/s
// [OUT  ] rRatio    : REAL ｜ 浆速/网速比 [-]
// [OUT  ] rFlowM3h  : REAL ｜ 体积流量 m³/h
// [OUT  ] nLevel    : INT  ｜ 0 正常 1 边界 2 越界
// [OUT  ] bBad      : BOOL ｜ 入参非法
// [RET  ] 浆速比    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula: v=Cd·sqrt(2·Δp·1000/ρ) [m/s]；rat=v/(网速/60)；
//                     Q=Cd·(开度/1000·幅宽)·v·3600 [m³/h]
// 调用示例 / usage:
//   rR := FC_DL_PaperHeadboxJetRatio(rDpKpa := 32.0, rRhoKgM3 := 1005.0, rCd := 0.88,
//           rSlotMm := 12.5, rTrimM := 5.6, rWireMpm := 820.0,
//           rJetMps => rV, rRatio => rR, rFlowM3h => rQ, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  100 ms 周期（压差脉动快，须配一阶滤波后再入本件）
// 运行环境 / env:   IEC 61131-3 标准 ST；压差按 kPa 输入，代码内乘 1000 转 Pa
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperHeadboxJetRatio : REAL
VAR_INPUT
    rDpKpa    : REAL;   // 唇口压差 [kPa] / Slice pressure drop [kPa]
    rRhoKgM3  : REAL;   // 浆料密度 [kg/m3] / Stock density [kg/m3]
    rCd       : REAL;   // 流量系数 [-] / Discharge coefficient [-]
    rSlotMm   : REAL;   // 唇口开度 [mm] / Slice opening [mm]
    rTrimM    : REAL;   // 幅宽 [m] / Trim width [m]
    rWireMpm  : REAL;   // 网速 [m/min] / Wire speed [m/min]
END_VAR
VAR_OUTPUT
    rJetMps   : REAL;   // 喷速 [m/s] / Jet velocity [m/s]
    rRatio    : REAL;   // 浆速比 [-] / Jet-to-wire ratio [-]
    rFlowM3h  : REAL;   // 体积流量 [m3/h] / Volumetric flow [m3/h]
    nLevel    : INT;    // 等级 / Level
    bBad      : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rWireMps  : REAL;   // 网速 [m/s] / Wire speed [m/s]
    rAreaM2   : REAL;   // 唇口面积 [m2] / Slice area [m2]
    rDev      : REAL;   // 比值偏离 1 的量 [-] / Deviation from unity [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperHeadboxJetRatio := -1.0;
rJetMps := 0.0;
rRatio := 0.0;
rFlowM3h := 0.0;
nLevel := 0;
bBad := FALSE;
rWireMps := 0.0;
rAreaM2 := 0.0;
rDev := 0.0;

// 段 2｜非有限拦截
IF NOT (rDpKpa > -DL_BIG AND rDpKpa < DL_BIG)
   OR NOT (rRhoKgM3 > -DL_BIG AND rRhoKgM3 < DL_BIG)
   OR NOT (rCd > -DL_BIG AND rCd < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rSlotMm > -DL_BIG AND rSlotMm < DL_BIG)
   OR NOT (rTrimM > -DL_BIG AND rTrimM < DL_BIG)
   OR NOT (rWireMpm > -DL_BIG AND rWireMpm < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：负压差=倒流；密度限浆料物理区间（填 g/cm³ 会差 1000 倍）
IF rDpKpa <= DL_EPS OR rWireMpm <= DL_EPS OR rSlotMm <= DL_EPS OR rTrimM <= DL_EPS THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rRhoKgM3 < 900.0 OR rRhoKgM3 > 1200.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rCd <= 0.0 OR rCd > 1.0 THEN
    bBad := TRUE;   // 流量系数 >1 违反能量守恒
    RETURN;
END_IF;

// 段 4｜喷速：kPa → Pa 乘 1000
rJetMps := rCd * SQRT(2.0 * (rDpKpa * 1000.0) / rRhoKgM3);
IF NOT (rJetMps > -DL_BIG AND rJetMps < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 5｜网速换算与浆速比
rWireMps := rWireMpm / 60.0;
rRatio := rJetMps / rWireMps;

// 段 6｜唇口流量：开度 mm→m 乘幅宽得面积，再乘喷速与 3600
rAreaM2 := (rSlotMm / 1000.0) * rTrimM;
rFlowM3h := rCd * rAreaM2 * rJetMps * 3600.0;

// 段 7｜分级：偏离 1 的绝对值 3% 边界、6% 越界
rDev := rRatio - 1.0;
IF rDev < 0.0 THEN
    rDev := -rDev;
END_IF;
IF rDev >= 0.06 THEN
    nLevel := 2;
ELSIF rDev >= 0.03 THEN
    nLevel := 1;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperHeadboxJetRatio := rRatio;
END_FUNCTION
