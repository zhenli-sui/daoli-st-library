(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvCellAlkaliPolishCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏（电池片湿法 / 碱抛）
 * 功能 (Function)       : 碱抛（单面抛光）去除量与槽液寿命核算。TOPCon 路线里碱抛
 *                         的作用是把背面金字塔抛平以便隧穿氧化层均匀生长，去除量
 *                         通常只有 1~3 µm，比制绒小一个量级，所以任何系统性偏差
 *                         都占比很大。
 *                         本件做两件事：一是按"去除速率 × 时间"给出去除量，并把
 *                         速率按碱浓度与温度修正（这两个是主导因素，浓度掉 5%
 *                         去除速率约掉 8%）；二是按累计过片面积估算槽液负荷，
 *                         给出换槽提示——碱抛槽的寿命不是按时间算的，是按"溶解了
 *                         多少硅"算的，同样的时间过片面积翻倍，槽液提前失效。
 *                         单面抛光的语义必须显式：背面抛光正面积去除，正面有掩膜
 *                         保护，若按双面折算会少算一半，抛光不足导致背面金字塔
 *                         残留、开压偏低，而这个现象在电性能上要等整批做完才看到。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《晶体硅太阳电池制造技术》
 *                         碱抛与背面钝化章、TOPCon 工艺路线公开资料；碱浓度/温度
 *                         修正系数与槽液负荷口径为独立设计。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 速率 µm/min，时间 s，浓度 %，面积 m²，温度 °C。
 * 轮次 (Round)          : AUTHOR-R135 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rBaseRateUmMin : REAL ｜ 标定基准去除速率 µm/min（标况下）
// [IN   ] rProcessSec    : REAL ｜ 实际浸槽时间 s
// [IN   ] rConcPct       : REAL ｜ 碱质量浓度 %
// [IN   ] rConcRefPct    : REAL ｜ 标定时的碱浓度 %
// [IN   ] rTempC         : REAL ｜ 槽液温度 °C
// [IN   ] rTempRefC      : REAL ｜ 标定温度 °C
// [IN   ] rTargetUm      : REAL ｜ 目标单面去除 µm
// [IN   ] rBatchAreaM2   : REAL ｜ 本批过片总面积 m²（用于槽液负荷）
// [IN   ] rSiLoadLimit   : REAL ｜ 槽液硅负荷上限 g/L
// [IN   ] rBathVolL      : REAL ｜ 槽液体积 L
// [OUT  ] rRemovalUm     : REAL ｜ 单面去除 µm
// [OUT  ] rSiLoadGperL   : REAL ｜ 累计硅负荷 g/L
// [OUT  ] rBathLifePct   : REAL ｜ 槽液剩余寿命 %
// [OUT  ] nLevel         : INT  ｜ 0 正常 1 偏差/接近换槽 2 超差或须换槽
// [OUT  ] bBad           : BOOL ｜ 入参非法
// [RET  ] 单面去除 µm    : REAL ｜ 非法时返回 -1.0
// 计算口径 / formula:
//   速率修正 = 基准速率 ×(浓度/基准浓度)×(1+0.03×(温度−基准温度))
//   去除 µm = 修正速率 × 时间 s/60（单面，不除 2）
//   硅负荷 g/L = 去除体积×2.33/槽液体积；剩余寿命 = 1 − 负荷/上限
// 调用示例 / usage:
//   rU := FC_DL_PvCellAlkaliPolishCalc(rBaseRateUmMin := 0.30, rProcessSec := 420.0,
//           rConcPct := 4.5, rConcRefPct := 5.0, rTempC := 68.0, rTempRefC := 65.0,
//           rTargetUm := 2.0, rBatchAreaM2 := 96.0, rSiLoadLimit := 12.0, rBathVolL := 4200.0,
//           rRemovalUm => rRu, rSiLoadGperL => rSl, rBathLifePct => rBl,
//           nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批出槽后；慢周期亦可 60 s）
// 运行环境 / env:  IEC 61131-3 标准 ST；CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；
//                  纯四则，修正系数为线性近似
// 测试状态 / test: 待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvCellAlkaliPolishCalc : REAL
VAR_INPUT
    rBaseRateUmMin : REAL;   // 基准速率 [um/min] / Base removal rate [um/min]
    rProcessSec    : REAL;   // 浸槽时间 [s] / Process time [s]
    rConcPct       : REAL;   // 碱浓度 [%] / Alkali concentration [%]
    rConcRefPct    : REAL;   // 基准浓度 [%] / Reference concentration [%]
    rTempC         : REAL;   // 槽温 [C] / Bath temperature [C]
    rTempRefC      : REAL;   // 基准温度 [C] / Reference temperature [C]
    rTargetUm      : REAL;   // 目标去除 [um] / Target removal [um]
    rBatchAreaM2   : REAL;   // 本批面积 [m2] / Batch area [m2]
    rSiLoadLimit   : REAL;   // 硅负荷上限 [g/L] / Silicon load limit [g/L]
    rBathVolL      : REAL;   // 槽液体积 [L] / Bath volume [L]
END_VAR
VAR_OUTPUT
    rRemovalUm   : REAL;   // 单面去除 [um] / Per-side removal [um]
    rSiLoadGperL : REAL;   // 硅负荷 [g/L] / Silicon load [g/L]
    rBathLifePct : REAL;   // 剩余寿命 [%] / Bath remaining life [%]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 非法 / Bad
END_VAR
VAR
    rRate    : REAL;   // 修正速率 [um/min] / Corrected rate [um/min]
    rTempF   : REAL;   // 温度因子 [-] / Temperature factor
    rConcF   : REAL;   // 浓度因子 [-] / Concentration factor
    rVolCm3  : REAL;   // 去除体积 [cm3] / Removed volume [cm3]
    rSiG     : REAL;   // 溶解硅 [g] / Dissolved silicon [g]
    rDevPct  : REAL;   // 偏差 [%] / Deviation [%]
END_VAR
VAR CONSTANT
    DL_BIG   : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS   : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
    DL_TC    : REAL := 0.03;     // 温度系数 [1/K] / Temperature coefficient
    DL_SI    : REAL := 2.33;     // 硅密度 [g/cm3] / Silicon density [g/cm3]
    DL_TOL_1 : REAL := 8.0;      // 一级偏差带 [%] / Level-1 band [%]
    DL_TOL_2 : REAL := 15.0;     // 二级偏差带 [%] / Level-2 band [%]
END_VAR

// 段 1｜预置
FC_DL_PvCellAlkaliPolishCalc := -1.0;
rRemovalUm := 0.0;
rSiLoadGperL := 0.0;
rBathLifePct := 0.0;
nLevel := 0;
bBad := FALSE;
rRate := 0.0;
rTempF := 1.0;
rConcF := 1.0;
rVolCm3 := 0.0;
rSiG := 0.0;
rDevPct := 0.0;

// 段 2｜非有限拦截
IF NOT (rBaseRateUmMin > -DL_BIG AND rBaseRateUmMin < DL_BIG)
   OR NOT (rProcessSec > -DL_BIG AND rProcessSec < DL_BIG)
   OR NOT (rConcPct > -DL_BIG AND rConcPct < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rConcRefPct > -DL_BIG AND rConcRefPct < DL_BIG)
   OR NOT (rTempC > -DL_BIG AND rTempC < DL_BIG)
   OR NOT (rTempRefC > -DL_BIG AND rTempRefC < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rTargetUm > -DL_BIG AND rTargetUm < DL_BIG)
   OR NOT (rBatchAreaM2 > -DL_BIG AND rBatchAreaM2 < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF NOT (rSiLoadLimit > -DL_BIG AND rSiLoadLimit < DL_BIG)
   OR NOT (rBathVolL > -DL_BIG AND rBathVolL < DL_BIG) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;

// 段 3｜域闸
IF (rBaseRateUmMin <= 0.0) OR (rProcessSec <= 0.0) OR (rTargetUm <= 0.0) THEN
    bBad := TRUE;   // 速率/时间/目标为零，去除量或偏差无定义
    nLevel := 2;
    RETURN;
END_IF;
IF (rConcRefPct <= 0.0) OR (rBathVolL <= 0.0) OR (rSiLoadLimit <= 0.0) THEN
    bBad := TRUE;
    nLevel := 2;
    RETURN;
END_IF;
IF (rConcPct <= 0.0) OR (rConcPct > 30.0) THEN
    bBad := TRUE;   // 碱浓度越界，多为百分比与 g/L 混用
    nLevel := 2;
    RETURN;
END_IF;

// 段 4｜速率修正（浓度线性、温度按 3%/K）
rConcF := rConcPct / rConcRefPct;
rTempF := 1.0 + DL_TC * (rTempC - rTempRefC);
IF rTempF < 0.2 THEN
    rTempF := 0.2;   // 温度远低于基准时不让因子穿零
END_IF;
rRate := rBaseRateUmMin * rConcF * rTempF;

// 段 5｜单面去除（背面单面抛光，不除 2）
rRemovalUm := rRate * rProcessSec / 60.0;

// 段 6｜槽液硅负荷（面积 m2 × 厚度 um 折算体积；1 m2 × 1 um = 1 cm3）
rVolCm3 := rBatchAreaM2 * rRemovalUm;
rSiG := rVolCm3 * DL_SI;
rSiLoadGperL := rSiG / rBathVolL;

// 段 7｜偏差判级
rDevPct := (rRemovalUm - rTargetUm) / rTargetUm * 100.0;
IF (rDevPct < -DL_TOL_2) OR (rDevPct > DL_TOL_2) THEN
    nLevel := 2;
ELSIF (rDevPct < -DL_TOL_1) OR (rDevPct > DL_TOL_1) THEN
    nLevel := 1;
END_IF;

// 段 8｜槽液寿命（负荷越高，剩余越低；超限直接 2 级换槽）
rBathLifePct := (1.0 - rSiLoadGperL / rSiLoadLimit) * 100.0;
IF rBathLifePct <= 0.0 THEN
    rBathLifePct := 0.0;
    nLevel := 2;
ELSIF rBathLifePct < 20.0 THEN
    IF nLevel < 1 THEN
        nLevel := 1;
    END_IF;
END_IF;

FC_DL_PvCellAlkaliPolishCalc := rRemovalUm;
END_FUNCTION
