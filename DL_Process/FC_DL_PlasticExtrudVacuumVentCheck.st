(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PlasticExtrudVacuumVentCheck
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·橡塑挤出（真空排气）
 * 功能 (Function)       :
 *   真空排气有效性：把真空度、挥发分含量、泄漏率三项合成一个判定。常见故障是
 *   "真空表看着有数"，但密封圈老化漏气，实际带不走水分，产品出现气泡/银纹。
 * 溯源 (Origin)         : 道莅自研 · 依据 <排气式挤出机工艺手册> 第 5 节真空段 与 <塑料水分与挥发分测试> 第 2 章
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL 运算
 * 接口约定 (Contract)   : 真空度 kPa(abs)、泄漏率 kPa/min、挥发分 ppm；判定阈值由工艺卡给定
 * 轮次 (Round)          : AUTHOR-R156 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
//   rVacKpaAbs    真空段绝对压力 [kPa]
//   rVacTargetKpa 目标真空度上限 [kPa]（越小越好）
//   rLeakKpaMin   停机保压泄漏率 [kPa/min]（>0.5 视为密封失效）
//   rLeakLimitKpaMin 泄漏率上限 [kPa/min]
//   rVolatPpm     原料挥发分 [ppm]
//   rVolatLimitPpm 挥发分上限 [ppm]
// 计算口径 / formula:
//   ok_vac  = vac <= vac_target
//   ok_leak = leak <= leak_limit
//   ok_vol  = volat <= volat_limit（挥发分超限时真空再好也排不净）
//   判定 = 三项与
// 调用示例 / usage:
//   bOk := FC_DL_PlasticExtrudVacuumVentCheck(rVacKpaAbs := 8.5, rVacTargetKpa := 10.0,
//           rLeakKpaMin := 0.2, rLeakLimitKpaMin := 0.5, rVolatPpm := 1200.0,
//           rVolatLimitPpm := 2000.0, bLeakFail => bLeak, bVolFail => bVol);
// 扫描周期 / 每 5 s（真空系统是慢变量，过快无意义）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PlasticExtrudVacuumVentCheck : BOOL
VAR_INPUT
    rVacKpaAbs     : REAL;  // 真空段绝对压力 [kPa]
    rVacTargetKpa  : REAL;  // 目标上限 [kPa]
    rLeakKpaMin    : REAL;  // 泄漏率 [kPa/min]
    rLeakLimitKpaMin : REAL;// 泄漏率上限 [kPa/min]
    rVolatPpm      : REAL;  // 原料挥发分 [ppm]
    rVolatLimitPpm : REAL;  // 挥发分上限 [ppm]
END_VAR
VAR_OUTPUT
    bLeakFail      : BOOL;  // TRUE = 泄漏超限（密封圈/法兰）
    bVolFail       : BOOL;  // TRUE = 原料挥发分超限（需预干燥）
END_VAR
VAR CONSTANT
    DL_ZERO : REAL := 0.0;
END_VAR
VAR
    bVacOk : BOOL;
END_VAR

// 段 1｜预置
bVacOk := FALSE;
bLeakFail := FALSE;
bVolFail := FALSE;

// 段 2｜三项判据
IF (rVacTargetKpa > DL_ZERO) AND (rVacKpaAbs <= rVacTargetKpa) THEN
    bVacOk := TRUE;
END_IF;
IF (rLeakLimitKpaMin > DL_ZERO) AND (rLeakKpaMin > rLeakLimitKpaMin) THEN
    bLeakFail := TRUE;
END_IF;
IF (rVolatLimitPpm > DL_ZERO) AND (rVolatPpm > rVolatLimitPpm) THEN
    bVolFail := TRUE;
END_IF;

// 段 3｜合成（泄漏或挥发分超限时，即使真空读数达标也判失效）
FC_DL_PlasticExtrudVacuumVentCheck := bVacOk AND (NOT bLeakFail) AND (NOT bVolFail);
END_FUNCTION
