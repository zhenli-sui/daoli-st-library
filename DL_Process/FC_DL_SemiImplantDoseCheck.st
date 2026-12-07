(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiImplantDoseCheck
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·离子注入
 * 功能 (Function)       :
 *   离子注入剂量核算：dose = I×t/(q×A×z)，I 束流 A、t 注入时间 s、A 扫描面积 cm²、
 *   z 电荷态（单电荷 1、双电荷 2），q=1.602e-19 C。输出 ions/cm² 与相对配方偏差。
 *   为什么用束流×时间而不是看机台读数：机台给的是法拉第杯瞬时束流，批次剂量是积分量，
 *   束流在批次内有漂移，只有乘积才对应真实注入量；这也解释了“同配方不同批电阻率不同”。
 *   z 必须显式给：双电荷注入的剂量是单电荷的 1/2，漏掉 z 会让剂量翻倍。
 *   偏差按 ±3 % 判：注入剂量误差直接进阈值电压，3 % 已是良率红线。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；SEMI M1、IRDS 2023 工艺控制、SIMS 剂量标定方法（ASTM E1504）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : fAreaCm2 或 z 非法返回 FALSE；fDose 超 1e18 视为输入异常
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fBeamA        : REAL                     ｜ 平均束流 A（0.0001..0.05）
// [IN  ] fTimeS        : REAL                     ｜ 注入时间 s（1..3600）
// [IN  ] fAreaCm2      : REAL                     ｜ 扫描面积 cm²（>0）
// [IN  ] nCharge       : INT                      ｜ 电荷态 z（1..3）
// [IN  ] fTargetDose   : REAL                     ｜ 配方剂量 ions/cm²（1e10..1e17）
// [OUT ] fDose         : REAL                     ｜ 核算剂量 ions/cm²
// [OUT ] fDevPct       : REAL                     ｜ 相对配方偏差 %
// [OUT ] bInSpec       : BOOL                     ｜ 偏差在 ±3 % 内
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: dose = I×t/(1.602e-19×A×z)；dev% = (dose−target)/target×100
// 调用示例 / usage:
//   bOk := FC_DL_SemiImplantDoseCheck(fBeamA := 0.0025, fTimeS := 120.0, fAreaCm2 := 200.0,
//            nCharge := 1, fTargetDose := 9.4E15, fDose => fD, fDevPct => fP,
//            bInSpec => bS, bOk => bV);
//   // 0.0025×120 = 0.3 C；/(1.602e-19×200) = 9.36e15 → 偏差 −0.4 %，合格
// 扫描周期 / scan:  每批注入结束核算一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiImplantDoseCheck : BOOL
VAR_INPUT
    fBeamA         : REAL;
    fTimeS         : REAL;
    fAreaCm2       : REAL;
    nCharge        : INT;
    fTargetDose    : REAL;
END_VAR
VAR_OUTPUT
    fDose          : REAL;
    fDevPct        : REAL;
    bInSpec        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fQ             : REAL;
    fDen           : REAL;
END_VAR
bOk := FALSE; fDose := 0.0; fDevPct := 0.0; bInSpec := FALSE;
IF (fBeamA <= 0.0) OR (fBeamA > 0.05) OR (fTimeS <= 0.0) OR (fTimeS > 3600.0) THEN
    FC_DL_SemiImplantDoseCheck := FALSE;
    RETURN;
END_IF;
IF (fAreaCm2 <= 0.0) OR (nCharge < 1) OR (nCharge > 3) THEN
    FC_DL_SemiImplantDoseCheck := FALSE;
    RETURN;
END_IF;
IF (fTargetDose < 1.0E10) OR (fTargetDose > 1.0E17) THEN
    FC_DL_SemiImplantDoseCheck := FALSE;
    RETURN;
END_IF;

fQ := fBeamA * fTimeS;
fDen := 1.602E-19 * fAreaCm2 * INT_TO_REAL(nCharge);
fDose := fQ / fDen;
IF fDose > 1.0E18 THEN
    FC_DL_SemiImplantDoseCheck := FALSE;
    RETURN;
END_IF;

fDevPct := (fDose - fTargetDose) / fTargetDose * 100.0;
bInSpec := (fDevPct >= -3.0) AND (fDevPct <= 3.0);
bOk := TRUE;
FC_DL_SemiImplantDoseCheck := bOk;
END_FUNCTION
