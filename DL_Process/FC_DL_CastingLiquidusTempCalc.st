(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CastingLiquidusTempCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·铸造浇注温度
 * 功能 (Function)       :
 *   由化学成分估铸铁液相线温度，并给出过热度与浇注窗口判定：
 *     T_liq = 1537 − 88·C − 8·Si − 5·Mn − 30·P − 25·S
 *   过热度 ΔT = 浇注温度 − 液相线。球铁/灰铁各有其窗口，过热度低则冷隔夹渣、
 *   高则缩孔粘砂，本件按调用方给的窗口判，不预设材料牌号。
 *   ① 液相线对 C 最敏感（88 K/%），C 由 3.4 变 3.6 就差 17.6 K，
 *      用手抄的“经验液相线”而不按当炉成分算，是温度窗口漂移的主因；
 *   ② 硫的影响系数大（25 K/%）但含量小，S 从 0.02 到 0.08 只差 1.5 K，
 *      不能因为“系数大”就把它当主控量；
 *   ③ 过热度必须用**包内实测温度**，用炉内温度会高估 30~60 K（出铁与转运温降）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《铸造手册》第 5 卷（熔炼）
 *                         第 4 章铸铁液相线经验式；GB/T 9439 附录 B 浇注温度推荐；
 *                         ASM Handbook Vol.15 第 18 章（浇注过热度与缺陷关系）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 成分按 % 输入；温度按 °C
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rC / rSi / rMn / rP / rS : 成分 %（0..5 / 0..4.5 / 0..2 / 0..0.5 / 0..0.3）
//   rPourTempC : 包内实测浇注温度 °C
//   rMinSuperK : 允许最小过热度 K（灰铁常用 40..60，球铁 50..90）
//   rMaxSuperK : 允许最大过热度 K（防缩孔与粘砂，常用 180..220）
// 输出：
//   rLiqC     : 液相线温度 °C
//   rSuperK   : 过热度 K
//   bInWindow : 是否落在 [min,max] 窗口
//   nBias     : -1 偏低 / 0 合适 / 1 偏高
// 计算口径 / formula:
//   T_liq = 1537 − 88C − 8Si − 5Mn − 30P − 25S ；ΔT = T_pour − T_liq
// 调用示例 / usage:
//   bOk := FC_DL_CastingLiquidusTempCalc(rC := 3.45, rSi := 2.10, rMn := 0.60,
//            rP := 0.05, rS := 0.03, rPourTempC := 1360.0, rMinSuperK := 50.0,
//            rMaxSuperK := 200.0, rLiqC => rL, rSuperK => rS2, bInWindow => bW);
// 扫描周期 / 每包测温后算一次；连续测温时可 1 s 一次做趋势
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// 适用范围 / scope: 亚共晶与近共晶灰铸铁；高合金铸铁（Cr/Ni/Mo 合计 >3%）不适用
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CastingLiquidusTempCalc : BOOL
VAR_INPUT
    rC         : REAL;
    rSi        : REAL;
    rMn        : REAL;
    rP         : REAL;
    rS         : REAL;
    rPourTempC : REAL;
    rMinSuperK : REAL;
    rMaxSuperK : REAL;
END_VAR
VAR_OUTPUT
    rLiqC     : REAL;
    rSuperK   : REAL;
    bInWindow : BOOL;
    nBias     : INT;
    nErr      : INT;   // 0 正常 / 1 成分越界 / 2 浇注温度越界 / 3 窗口非法
END_VAR

// 段 1｜预置
rLiqC := 0.0;
rSuperK := 0.0;
bInWindow := FALSE;
nBias := 0;
nErr := 0;

// 段 2｜守卫
IF (rC < 2.0) OR (rC > 5.0) OR (rSi < 0.0) OR (rSi > 4.5) OR
   (rMn < 0.0) OR (rMn > 2.5) OR (rP < 0.0) OR (rP > 0.5) OR
   (rS < 0.0) OR (rS > 0.3) THEN
    nErr := 1;
    FC_DL_CastingLiquidusTempCalc := FALSE;
    RETURN;
END_IF;
IF (rPourTempC < 1200.0) OR (rPourTempC > 1600.0) THEN
    nErr := 2;
    FC_DL_CastingLiquidusTempCalc := FALSE;
    RETURN;
END_IF;
IF (rMinSuperK < 0.0) OR (rMaxSuperK <= rMinSuperK) THEN
    nErr := 3;
    FC_DL_CastingLiquidusTempCalc := FALSE;
    RETURN;
END_IF;

// 段 3｜液相线
rLiqC := 1537.0 - 88.0 * rC - 8.0 * rSi - 5.0 * rMn - 30.0 * rP - 25.0 * rS;

// 段 4｜过热度
rSuperK := rPourTempC - rLiqC;

// 段 5｜窗口
IF rSuperK < rMinSuperK THEN
    nBias := -1;
ELSIF rSuperK > rMaxSuperK THEN
    nBias := 1;
ELSE
    nBias := 0;
    bInWindow := TRUE;
END_IF;
FC_DL_CastingLiquidusTempCalc := TRUE;
END_FUNCTION
