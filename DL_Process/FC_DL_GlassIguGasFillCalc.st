(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassIguGasFillCalc
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·玻璃深加工（中空充气）
 * 功能 (Function)       : 中空玻璃充氩浓度换算传热系数并分级。中空玻璃的隔热能力来自
 *                         间隔层气体的导热，氩气导热系数只有空气的约 63%，故充气后 U 值
 *                         按气体导热分量等比下降。关键在"只缩放气体分量"：U 值里辐射与
 *                         对流的贡献不随气体种类变化，把整个 U 乘 0.63 会把节能效果虚高
 *                         近一倍，是换热计算里的常见错误。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 EN 1279-3 中空玻璃气体浓度与泄漏率
 *                         要求、ISO 10292 中空玻璃稳态 U 值计算（气体导热分量分离）；
 *                         导热系数取 10°C 干燥空气 0.0251、氩气 0.0163 W/(m·K)。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 浓度 %(体积)，U 值 W/(m²·K)，气体分量占比 %。
 * 轮次 (Round)          : AUTHOR-R134 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rConcPct      : REAL ｜ 氩气体积浓度 %（0~100）
// [IN   ] rUairBase     : REAL ｜ 充空气时实测/标定 U 值 W/(m2*K)
// [IN   ] rGasSharePct  : REAL ｜ 气体导热在总 U 中的占比 %（典型 55~70）
// [OUT  ] rMixLambda    : REAL ｜ 混合气导热系数 W/(m*K)
// [OUT  ] rUgas         : REAL ｜ 换算后 U 值 W/(m2*K)
// [OUT  ] rGainPct      : REAL ｜ U 值降幅 %
// [OUT  ] nLevel        : INT  ｜ 0 合格 1 关注 2 不合格
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 换算 U 值     : REAL ｜ W/(m2*K)，非法时返回 -1.0
// 计算口径 / formula: λmix=λair(1−x)+λAr·x；U=Uair−(Uair·share/100)·(1−λmix/λair)
// 调用示例 / usage:
//   rU := FC_DL_GlassIguGasFillCalc(rConcPct := 92.0, rUairBase := 2.80,
//           rGasSharePct := 62.0, rMixLambda => rLam, rUgas => rUg,
//           rGainPct => rG, nLevel => nLv, bBad => bB);
// 扫描周期 / 事件触发（每批充气后由浓度检测仪读数触发一次）
// 运行环境 / env:   IEC 61131-3 标准 ST；单腔双玻口径，三玻两腔须按腔分别调用后并联热阻
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_GlassIguGasFillCalc : REAL
VAR_INPUT
    rConcPct     : REAL;   // 氩气浓度 [%] / Argon concentration [%]
    rUairBase    : REAL;   // 充空气 U 值 [W/(m2*K)] / U with air [W/(m2*K)]
    rGasSharePct : REAL;   // 气体分量占比 [%] / Gas conduction share [%]
END_VAR
VAR_OUTPUT
    rMixLambda : REAL;   // 混合气导热 [W/(m*K)] / Mix conductivity [W/(m*K)]
    rUgas      : REAL;   // 换算 U 值 [W/(m2*K)] / Converted U [W/(m2*K)]
    rGainPct   : REAL;   // U 降幅 [%] / U reduction [%]
    nLevel     : INT;    // 等级 / Level
    bBad       : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rX     : REAL;   // 氩气体积分数 [-] / Argon volume fraction [-]
    rRatio : REAL;   // 导热比 [-] / Conductivity ratio [-]
    rDrop  : REAL;   // U 下降量 [W/(m2*K)] / U drop [W/(m2*K)]
END_VAR
VAR CONSTANT
    DL_BIG      : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_LAM_AIR  : REAL := 0.0251;   // 空气导热 [W/(m*K)] / Air conductivity
    DL_LAM_AR   : REAL := 0.0163;   // 氩气导热 [W/(m*K)] / Argon conductivity
    DL_TH_PASS  : REAL := 90.0;     // 合格浓度 [%] / Pass concentration
    DL_TH_WARN  : REAL := 85.0;     // 关注浓度 [%] / Marginal concentration
END_VAR

// 段 1｜预置
FC_DL_GlassIguGasFillCalc := -1.0;
rMixLambda := DL_LAM_AIR;
rUgas := 0.0;
rGainPct := 0.0;
nLevel := 0;
bBad := FALSE;
rX := 0.0;
rRatio := 1.0;
rDrop := 0.0;

// 段 2｜非有限拦截
IF NOT (rConcPct > -DL_BIG AND rConcPct < DL_BIG)
   OR NOT (rUairBase > -DL_BIG AND rUairBase < DL_BIG)
   OR NOT (rGasSharePct > -DL_BIG AND rGasSharePct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：浓度与占比须落在物理区间；U 值须为正
IF (rConcPct < 0.0) OR (rConcPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rGasSharePct < 0.0) OR (rGasSharePct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rUairBase <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜混合气导热（线性混合，逐段核查浓度边界）
rX := rConcPct / 100.0;
rMixLambda := DL_LAM_AIR * (1.0 - rX) + DL_LAM_AR * rX;
rRatio := rMixLambda / DL_LAM_AIR;   // 恒 <=1，氩气只会降导热

// 段 5｜只缩放气体分量，其余（辐射+对流）保持不变
rDrop := rUairBase * (rGasSharePct / 100.0) * (1.0 - rRatio);
rUgas := rUairBase - rDrop;
IF rUgas < 0.0 THEN
    rUgas := 0.0;   // 极端参数下的数值地板，正常工况不会触及
END_IF;
rGainPct := rDrop / rUairBase * 100.0;

// 段 6｜按浓度分级（EN 1279-3 初始浓度要求，年泄漏另计）
IF rConcPct >= DL_TH_PASS THEN
    nLevel := 0;
ELSIF rConcPct >= DL_TH_WARN THEN
    nLevel := 1;
ELSE
    nLevel := 2;   // 充气不足或密封失效，节能指标达不到标签值
END_IF;

FC_DL_GlassIguGasFillCalc := rUgas;
END_FUNCTION
