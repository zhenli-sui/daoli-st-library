(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistCableThermalShortTimeCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·配电与变电所（短路热稳定）
 * 功能 (Function)       :
 *   电缆短路热稳定校核：S >= I × sqrt(t) / k，反算最小允许截面与现有截面下的允许切除时间。
 *   这条校核常被跳过，直到烧穿配电柜才回头补算：载流量够不等于短路撑得住，
 *   400 mm2 的铜缆在 25 kA 下只能撑 0.3 s，而继电保护整定 0.5 s 就超了。
 *   k 取 IEC 60364-4-43 表 43.1 的导体-绝缘组合值（PVC 铜 115、XLPE 铜 143）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60364-4-43 表 43.1（热稳定
 *                         系数 k 与 S >= I*sqrt(t)/k 判据）、GB/T 16895.5、GB 50217
 *                         电力工程电缆设计规范（短路热稳定与允许温度）；公式自实现
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 截面 mm2、电流 A（用短路电流有效值 Isc）、时间 s（用保护
 *                         全切除时间，含断路器分闸时间）；k 由绝缘材料与导体材质决定；
 *                         输出最小截面向上取到标准截面由调用方完成，本件只给计算值
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula:
//   S_min = I × sqrt(t) / k                 最小允许截面 [mm2]
//   t_max = (k × S / I)^2                   现有截面允许的最长切除时间 [s]
//   判据：S_actual >= S_min（或等价地 t_clear <= t_max）→ 热稳定通过
// 调用示例 / usage:
//   bOk := FC_DL_DistCableThermalShortTimeCalc(rIscA := 25000.0, rClearS := 0.5,
//           rSectionMm2 := 240.0, rKCoeff := 143.0, rSminMm2 => rSmin,
//           rTmaxS => rTmax, bThermalOk => bOk);
// 扫描周期 / 按需（设计校核；整定变更时重算）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DistCableThermalShortTimeCalc : BOOL
VAR_INPUT
    rIscA      : REAL;  // 短路电流有效值 [A]
    rClearS    : REAL;  // 保护全切除时间 [s]（含断路器分闸）
    rSectionMm2: REAL;  // 现有导体截面 [mm2]
    rKCoeff    : REAL;  // 热稳定系数 k（PVC 铜 115 / XLPE 铜 143）
END_VAR
VAR_OUTPUT
    rSminMm2   : REAL;  // 最小允许截面 [mm2]
    rTmaxS     : REAL;  // 现有截面允许最长切除时间 [s]
    bThermalOk : BOOL;  // TRUE = 热稳定通过
    rMarginPct : REAL;  // 截面裕度 [%]，负值表示不足
END_VAR
VAR CONSTANT
    DL_100 : REAL := 100.0;
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rSq : REAL;
END_VAR

// 段 1｜预置
rSminMm2 := 0.0;
rTmaxS := 0.0;
bThermalOk := FALSE;
rMarginPct := 0.0;

IF (rIscA > DL_EPS) AND (rClearS > 0.0) AND (rKCoeff > DL_EPS) THEN
    // 段 2｜最小截面
    rSq := SQRT(rClearS);
    rSminMm2 := rIscA * rSq / rKCoeff;

    // 段 3｜允许最长切除时间（现有截面）
    rSq := rKCoeff * rSectionMm2 / rIscA;
    rTmaxS := rSq * rSq;

    // 段 4｜判据与裕度
    bThermalOk := rSectionMm2 >= rSminMm2;
    IF rSminMm2 > DL_EPS THEN
        rMarginPct := (rSectionMm2 - rSminMm2) / rSminMm2 * DL_100;
    END_IF;
    // 切除时间也必须真的小于允许时间，两个判据任一不满足都不算过
    IF rClearS > rTmaxS THEN
        bThermalOk := FALSE;
    END_IF;
END_IF;

FC_DL_DistCableThermalShortTimeCalc := bThermalOk;
END_FUNCTION
