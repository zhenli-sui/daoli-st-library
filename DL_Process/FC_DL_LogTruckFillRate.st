(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogTruckFillRate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·物流仓储·装车
 * 功能 (Function)       :
 *   装车满载率双约束：重量利用率与体积利用率分开算，满载判“任一达到 95 %”。
 *   为什么要双约束：轻抛货（纸箱、泡棉）先撞体积，重货（饮料、钢板）先撞重量；
 *   只报重量利用率会让轻抛车“永远装不满”，只报体积会让重货车超载。
 *   超重单列 bOverload：重量超 100 % 是法规问题（GB 1589），不是效率问题，必须硬拦。
 *   满载率取两者较大值作为“综合装载率”，这是调度考核口径，不用于结算。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB 1589（车辆外廓与载质量）、GB/T 18354、FEM 9.851
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 容量均>0；超 100 % 计入 bOverload；综合率取较大值
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWeightCapT   : REAL                     ｜ 额定载重 t（>0）
// [IN  ] fWeightActT   : REAL                     ｜ 实际装载重量 t
// [IN  ] fVolCapM3     : REAL                     ｜ 可用容积 m³（>0）
// [IN  ] fVolActM3     : REAL                     ｜ 实际装载体积 m³
// [OUT ] fWeightPct    : REAL                     ｜ 重量利用率 %
// [OUT ] fVolPct       : REAL                     ｜ 体积利用率 %
// [OUT ] fFillPct      : REAL                     ｜ 综合装载率 %（取较大）
// [OUT ] bFull         : BOOL                     ｜ 任一 ≥95 %
// [OUT ] bOverload     : BOOL                     ｜ 重量超 100 %
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: w% = act/cap×100；v% = act/cap×100；fill = max；full = any≥95
// 调用示例 / usage:
//   bOk := FC_DL_LogTruckFillRate(fWeightCapT := 25.0, fWeightActT := 12.0,
//            fVolCapM3 := 60.0, fVolActM3 := 58.0,
//            fWeightPct => fW, fVolPct => fV, fFillPct => fF, bFull => bFu,
//            bOverload => bO, bOk => bV2);
//   // 重量 48 %、体积 96.7 % → 轻抛货撞体积，判满载，重量仍有余量
// 扫描周期 / scan:  装车完成或每车次一次；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogTruckFillRate : BOOL
VAR_INPUT
    fWeightCapT    : REAL;
    fWeightActT    : REAL;
    fVolCapM3      : REAL;
    fVolActM3      : REAL;
END_VAR
VAR_OUTPUT
    fWeightPct     : REAL;
    fVolPct        : REAL;
    fFillPct       : REAL;
    bFull          : BOOL;
    bOverload      : BOOL;
    bOk            : BOOL;
END_VAR
bOk := FALSE; fWeightPct := 0.0; fVolPct := 0.0; fFillPct := 0.0; bFull := FALSE; bOverload := FALSE;
IF (fWeightCapT <= 0.0) OR (fVolCapM3 <= 0.0) THEN
    FC_DL_LogTruckFillRate := FALSE;
    RETURN;
END_IF;
IF (fWeightActT < 0.0) OR (fVolActM3 < 0.0) THEN
    FC_DL_LogTruckFillRate := FALSE;
    RETURN;
END_IF;

fWeightPct := fWeightActT / fWeightCapT * 100.0;
fVolPct := fVolActM3 / fVolCapM3 * 100.0;

fFillPct := fWeightPct;
IF fVolPct > fFillPct THEN
    fFillPct := fVolPct;
END_IF;

bFull := (fWeightPct >= 95.0) OR (fVolPct >= 95.0);
bOverload := (fWeightPct > 100.0);
bOk := TRUE;
FC_DL_LogTruckFillRate := bOk;
END_FUNCTION
