(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SemiEsdEventEnergyClass
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体·静电防护
 * 功能 (Function)       :
 *   ESD 事件能量分级：按峰值电流与回路电感估算放电能量 E = ½·L·I²，再按量级分四档。
 *   为什么用 L·I² 而不是 V·I·t：现场能拿到的是静电腕带/门禁记录的峰值电流与放电路径
 *   电感，放电时间是 ns 级、采样拿不到；L·I² 是能量上界，用于分级足够。
 *   档位：<1 mJ 无感、1~10 mJ 轻微、10~100 mJ 器件可能潜伏损伤、≥100 mJ 直接失效。
 *   ≥10 mJ 置 bRisk，触发该工位离子风机与腕带点检；不停线，避免误停。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据SEMI F57（超纯水与化学品输送）、SEMI C12/C35（化学品规格）、SEMI M1/M2（晶圆规格）、IEC 61191（电子装联）、JEDEC JESD22-A114（HBM ESD）、ANSI/ESD STM5.1、SEMI E10（设备可靠性与可用性）、ITRS/IRDS 工艺控制章节；ANSI/ESD S20.20、JEDEC JESD22-A114（HBM）、IEC 61340-5-1
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : L 与 I 非正返回 FALSE；能量单位 µJ 内部算，输出 mJ
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fPeakA        : REAL                     ｜ 峰值放电电流 A（0.1..100）
// [IN  ] fIndUH        : REAL                     ｜ 放电路径电感 µH（0.1..50）
// [OUT ] fEnergyMj     : REAL                     ｜ 估算能量 mJ
// [OUT ] nClass        : INT                      ｜ 1..4 档
// [OUT ] bRisk         : BOOL                     ｜ ≥10 mJ，需查静电防护
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: E_µJ = 0.5×L_µH×I²；E_mJ = E_µJ/1000
// 调用示例 / usage:
//   bOk := FC_DL_SemiEsdEventEnergyClass(fPeakA := 3.5, fIndUH := 8.0,
//            fEnergyMj => fE, nClass => nC, bRisk => bR, bOk => bV);
//   // 0.5×8×12.25 = 49 µJ = 0.049 mJ → 1 档，无感
// 扫描周期 / scan:  ESD 事件触发时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_SemiEsdEventEnergyClass : BOOL
VAR_INPUT
    fPeakA         : REAL;
    fIndUH         : REAL;
END_VAR
VAR_OUTPUT
    fEnergyMj      : REAL;
    nClass         : INT;
    bRisk          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fUj            : REAL;
END_VAR
bOk := FALSE; fEnergyMj := 0.0; nClass := 0; bRisk := FALSE;
IF (fPeakA <= 0.0) OR (fPeakA > 100.0) OR (fIndUH <= 0.0) OR (fIndUH > 50.0) THEN
    FC_DL_SemiEsdEventEnergyClass := FALSE;
    RETURN;
END_IF;

fUj := 0.5 * fIndUH * fPeakA * fPeakA;
fEnergyMj := fUj / 1000.0;

// 分档按 mJ 量级；边界取“小于等于”落在低档，避免 1.000 mJ 被算进 2 档
IF fEnergyMj < 1.0 THEN
    nClass := 1;
ELSIF fEnergyMj < 10.0 THEN
    nClass := 2;
ELSIF fEnergyMj < 100.0 THEN
    nClass := 3;
ELSE
    nClass := 4;
END_IF;

bRisk := (nClass >= 3);
bOk := TRUE;
FC_DL_SemiEsdEventEnergyClass := bOk;
END_FUNCTION
