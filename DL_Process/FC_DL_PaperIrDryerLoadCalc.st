(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperIrDryerLoadCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸深加工
 * 功能 (Function)       :
 *   红外干燥段热负荷与电功率需求：
 *      蒸发功率 Q = 蒸发量 × (潜热 + 显热)/3600；电功率 = Q / 辐射效率；覆盖率 = 现有装机 / 需求。
 *      为什么必须除辐射效率：红外发射器电→辐射转换约 40%~55%，且纸幅吸收率再打一次折，
 *      直接用电功率等于蒸发功率会低估装机 2 倍以上，是红外段"装了但烘不干"的根因。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 TAPPI TIP 0404 系列（纸机湿部与施胶压榨）、TAPPI T 402/T 411（定量与横向定量分布）、TAPPI T 261（纸机白水系统）、Sunds/Valmet 纸机手册真空系统与刮刀章节、GB/T 451.2 定量测定；公式形式件内注明，常数取公开规范值
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/DWORD/BYTE
 * 接口约定 (Contract)   : 蒸发量 kg/h、单位热耗 kJ/kg（含显热）、辐射效率 0~1、装机 kW
 * 轮次 (Round)          : AUTHOR-R149 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fEvapKgH       : REAL                       ｜ 本段蒸发水量 kg/h
// [IN  ] fLatentKjKg    : REAL                       ｜ 单位热耗 kJ/kg
// [IN  ] fRadEff        : REAL                       ｜ 电→辐射→吸收综合效率
// [IN  ] fAvailKw       : REAL                       ｜ 段内装机电功率 kW
// [OUT ] fThermalKw     : REAL                       ｜ 所需热功率 kW
// [OUT ] fElecKw        : REAL                       ｜ 所需电功率 kW
// [OUT ] fCoveragePct   : REAL                       ｜ 装机覆盖率 %
// [OUT ] bShort         : BOOL                       ｜ 覆盖率 < 100%
// [OUT ] bOk            : BOOL                       ｜ 输入在有效域内
// [LOC ] fRatio         : REAL                       ｜ 覆盖率中间量
// 计算口径 / formula: Q=m·h/3600；P_e=Q/η；cover=P_avail/P_e·100
// 调用示例 / usage:
//   bV := FC_DL_PaperIrDryerLoadCalc(fEvapKgH := 500.0, fLatentKjKg := 2400.0, fRadEff := 0.45,
//                 fAvailKw := 800.0, fThermalKw => fQ, fElecKw => fP, fCoveragePct => fC,
//                 bShort => bS, bOk => bOk);
//         // Q=333.3 kW；电功率 740.7 kW；覆盖率 108%
// 扫描周期 / scan:  工艺参数变更或换卷/换辊时一次；纯函数无状态，可放 100 ms 任务周期
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperIrDryerLoadCalc : BOOL
VAR_INPUT
    fEvapKgH       : REAL                      ;  // 本段蒸发水量 kg/h / Water evaporated in this section
    fLatentKjKg    : REAL                      ;  // 单位热耗 kJ/kg / Specific heat demand
    fRadEff        : REAL                      ;  // 电→辐射→吸收综合效率 / Overall radiative efficiency
    fAvailKw       : REAL                      ;  // 段内装机电功率 kW / Installed electrical power
END_VAR
VAR_OUTPUT
    fThermalKw     : REAL                      ;  // 所需热功率 kW / Required thermal power
    fElecKw        : REAL                      ;  // 所需电功率 kW / Required electrical power
    fCoveragePct   : REAL                      ;  // 装机覆盖率 % / Installed-to-required ratio
    bShort         : BOOL                      ;  // 覆盖率 < 100% / Under-powered flag
    bOk            : BOOL                      ;  // 输入在有效域内 / Inputs inside the valid domain
END_VAR
VAR
    fRatio         : REAL                      ;  // 覆盖率中间量 / Coverage intermediate
END_VAR
VAR CONSTANT
    DL_IR_SEC_PER_H      : REAL       := 3600.0        ;  // kJ/h → kW 换算 / Kilojoule per hour to kilowatt
END_VAR

(* 段 0：出口预置 *)
FC_DL_PaperIrDryerLoadCalc := FALSE;
bOk := FALSE; bShort := FALSE;
fThermalKw := 0.0; fElecKw := 0.0; fCoveragePct := 0.0;

(* 段 1：全域闸 *)
IF (fEvapKgH < 1.0) OR (fEvapKgH > 20000.0) THEN RETURN; END_IF;      // 蒸发量越界 / Evaporation out of range
IF (fLatentKjKg < 2200.0) OR (fLatentKjKg > 4200.0) THEN RETURN; END_IF;  // 单位热耗越界 / Specific heat out of range
IF (fRadEff < 0.15) OR (fRadEff > 0.90) THEN RETURN; END_IF;          // 效率越界 / Efficiency out of range
IF (fAvailKw < 1.0) OR (fAvailKw > 20000.0) THEN RETURN; END_IF;      // 装机越界 / Installed power out of range

(* 段 2：热功率与电功率 *)
fThermalKw := fEvapKgH * fLatentKjKg / DL_IR_SEC_PER_H;
fElecKw := fThermalKw / fRadEff;

(* 段 3：覆盖率 *)
fRatio := fAvailKw / fElecKw * 100.0;
fCoveragePct := fRatio;
bShort := fCoveragePct < 100.0;

bOk := TRUE;
FC_DL_PaperIrDryerLoadCalc := bOk;

END_FUNCTION
