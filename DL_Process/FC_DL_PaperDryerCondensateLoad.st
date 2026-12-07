(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperDryerCondensateLoad
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·造纸（烘缸冷凝水）
 * 功能 (Function)       : 烘缸冷凝水负荷与吹通率核算。进缸蒸汽除蒸发带走外全部冷凝，
 *                         冷凝量 = 蒸汽量 ×(1 − 吹通率)；按缸数均分得单缸负荷，用于
 *                         选疏水阀与判断积水。吹通率过低缸内积水（传热系数骤降、烘缸
 *                         表面温度不均），过高则蒸汽直排（能耗虚高），故双阈分级。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据《制浆造纸手册》第五册烘缸疏水
 *                         章「吹通率 5%~15%」与 TAPPI TIP 0404-31 蒸汽系统口径；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯四则运算。
 * 接口约定 (Contract)   : 蒸汽 kg/h，吹通率百分数，缸数为整数；冷凝水 kg/h。
 * 轮次 (Round)          : AUTHOR-R133 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSteamKgH     : REAL ｜ 进干燥部蒸汽量 kg/h
// [IN   ] rBlowthruPct  : REAL ｜ 吹通率 %（典型 5~15）
// [IN   ] nCylCount     : INT   ｜ 投用烘缸数 个
// [IN   ] rMinBlowPct   : REAL ｜ 吹通率下限 %（低于判积水）
// [IN   ] rMaxBlowPct   : REAL ｜ 吹通率上限 %（高于判浪费）
// [OUT  ] rCondKgH      : REAL ｜ 冷凝水总量 kg/h
// [OUT  ] rPerCylKgH    : REAL ｜ 单缸冷凝负荷 kg/h
// [OUT  ] nLevel        : INT   ｜ 0 正常 1 偏低 2 偏高
// [OUT  ] bBad          : BOOL ｜ 入参非法
// [RET  ] 冷凝水       : REAL ｜ kg/h，非法时返回 -1.0
// 计算口径 / formula: 冷凝=蒸汽·(1−吹通率/100)；单缸=冷凝/缸数
// 调用示例 / usage:
//   rC := FC_DL_PaperDryerCondensateLoad(rSteamKgH := 25500.0, rBlowthruPct := 9.5,
//           nCylCount := 48, rMinBlowPct := 5.0, rMaxBlowPct := 15.0,
//           rCondKgH => rCd, rPerCylKgH => rPc, nLevel => nLv, bBad => bB);
// 扫描周期 / scan:  2 s 周期（蒸汽量为分钟均值）
// 运行环境 / env:   IEC 61131-3 标准 ST；不依赖厂商库；吹通率取自流量计或导淋温度估算
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PaperDryerCondensateLoad : REAL
VAR_INPUT
    rSteamKgH    : REAL;   // 蒸汽量 [kg/h] / Steam flow [kg/h]
    rBlowthruPct : REAL;   // 吹通率 [%] / Blow-through ratio [%]
    nCylCount    : INT;    // 缸数 [个] / Cylinder count [-]
    rMinBlowPct  : REAL;   // 吹通率下限 [%] / Lower blow-through limit [%]
    rMaxBlowPct  : REAL;   // 吹通率上限 [%] / Upper blow-through limit [%]
END_VAR
VAR_OUTPUT
    rCondKgH     : REAL;   // 冷凝水总量 [kg/h] / Total condensate [kg/h]
    rPerCylKgH   : REAL;   // 单缸负荷 [kg/h] / Per-cylinder load [kg/h]
    nLevel       : INT;    // 等级 / Level
    bBad         : BOOL;   // 入参非法 / Bad input
END_VAR
VAR
    rKeepRatio   : REAL;   // 冷凝份额 (1−吹通率) [-] / Condensing fraction [-]
    rCylR        : REAL;   // 缸数实数化 [-] / Cylinder count as real [-]
END_VAR
VAR CONSTANT
    DL_BIG : REAL := 1.0E12;   // 非有限值闸 [-] / Finiteness gate
    DL_EPS : REAL := 1.0E-6;   // 分母零闸 [-] / Division-zero gate
END_VAR

// 段 1｜预置
FC_DL_PaperDryerCondensateLoad := -1.0;
rCondKgH := 0.0;
rPerCylKgH := 0.0;
nLevel := 0;
bBad := FALSE;
rKeepRatio := 0.0;
rCylR := 0.0;

// 段 2｜非有限拦截
IF NOT (rSteamKgH > -DL_BIG AND rSteamKgH < DL_BIG)
   OR NOT (rBlowthruPct > -DL_BIG AND rBlowthruPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF NOT (rMinBlowPct > -DL_BIG AND rMinBlowPct < DL_BIG)
   OR NOT (rMaxBlowPct > -DL_BIG AND rMaxBlowPct < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 3｜域闸：吹通率必须在 [0,100)，上下限须构成正向区间，缸数须为正
IF rSteamKgH <= 0.0 OR rBlowthruPct < 0.0 OR rBlowthruPct >= 100.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rMinBlowPct < 0.0 OR rMaxBlowPct <= rMinBlowPct OR rMaxBlowPct >= 100.0 THEN
    bBad := TRUE;   // 限值倒挂或越界
    RETURN;
END_IF;
IF nCylCount <= 0 THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 4｜冷凝份额与总量
rKeepRatio := 1.0 - (rBlowthruPct / 100.0);
IF rKeepRatio <= DL_EPS THEN
    bBad := TRUE;   // 吹通率接近 100%：全部蒸汽直排，冷凝负荷无物理意义
    RETURN;
END_IF;
rCondKgH := rSteamKgH * rKeepRatio;

// 段 5｜单缸均分
rCylR := INT_TO_REAL(nCylCount);
rPerCylKgH := rCondKgH / rCylR;
IF NOT (rPerCylKgH > -DL_BIG AND rPerCylKgH < DL_BIG) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 6｜双阈分级：低于下限=积水（更危险，优先判），高于上限=浪费
IF rBlowthruPct < rMinBlowPct THEN
    nLevel := 1;
ELSIF rBlowthruPct > rMaxBlowPct THEN
    nLevel := 2;
ELSE
    nLevel := 0;
END_IF;

FC_DL_PaperDryerCondensateLoad := rCondKgH;
END_FUNCTION
