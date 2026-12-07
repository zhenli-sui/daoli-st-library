(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaFillWeightReject
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   灌装装量判定与剔除决策：按目标装量的百分比偏差给合格/预警/剔除三级结论，
 *   并识别"连续同向偏移"这一趋势特征。
 *   单点超差只能剔除一瓶，连续同向超差说明计量泵在漂移，此时剔除再多也只是
 *   把不良品挑出来，产量全废；趋势标志给上层一个"该停线调泵"的依据。
 *   判定用相对偏差（百分比），不用绝对克数：不同规格共用一条线时，绝对值门限
 *   无法复用，只能每种规格改一次程序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 中国药典 2020 版 通则 0102（注射剂装量检查）、GMP 附录 1 无菌药品
 *                         第 7 章（灌装过程控制）、ISO 9001 8.5.1 过程监视
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 偏差以目标值为基准的相对百分比；剔除与预警为两套门限，预警门限必须小于剔除门限
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rTarget  目标装量 [g 或 mL]
//   rActual  实测装量（同单位）
//   rTolPct  剔除门限 [%]（超此值剔除）
//   rWarnPct 预警门限 [%]（超此值仅预警，必须 < rTolPct）
//   nTrendN  连续同向判定条数（>=2），用于识别泵漂移
//   bEnable  剔除使能（FALSE 时只报不剔，用于试机）
// 计算口径 / formula:
//   dev% = (rActual - rTarget)/rTarget×100
//   bReject = bEnable AND |dev%| > rTolPct；bWarn = |dev%| > rWarnPct
//   趋势：同一方向连续出现次数（无状态，本件只回单点方向；连续计数在上层做）
// 调用示例 / usage:
//   bOk := FC_DL_PharmaFillWeightReject(rTarget := 2.15, rActual := 2.28,
//           rTolPct := 5.0, rWarnPct := 3.0, nTrendN := 3, bEnable := TRUE,
//           bReject => bR, bWarn => bW, rDevPct => rD, nDir => nDir);
// 扫描周期 / 每瓶一次（事件）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaFillWeightReject : BOOL
VAR_INPUT
    rTarget  : REAL;
    rActual  : REAL;
    rTolPct  : REAL;
    rWarnPct : REAL;
    nTrendN  : INT;
    bEnable  : BOOL;
END_VAR
VAR_OUTPUT
    rDevPct : REAL;
    nDir    : INT;    // 1=偏重 -1=偏轻 0=在预警带内
    bReject : BOOL;
    bWarn   : BOOL;
    bValid  : BOOL;
END_VAR
VAR
    rWarnEff : REAL;
END_VAR

rDevPct := 0.0;
nDir := 0;
bReject := FALSE;
bWarn := FALSE;
bValid := FALSE;

IF (rTarget > 0.0) AND (rTolPct > 0.0) THEN
    rDevPct := (rActual - rTarget) / rTarget * 100.0;

    // 段 1｜预警门限不得大于剔除门限，否则预警永远先于剔除失效
    rWarnEff := rWarnPct;
    IF rWarnEff > rTolPct THEN
        rWarnEff := rTolPct;
    END_IF;
    IF rWarnEff < 0.0 THEN
        rWarnEff := 0.0;
    END_IF;

    // 段 2｜三级判定
    IF ABS(rDevPct) > rTolPct THEN
        bReject := bEnable;
        bWarn := TRUE;
    ELSIF ABS(rDevPct) > rWarnEff THEN
        bWarn := TRUE;
    END_IF;

    // 段 3｜方向（供上层做连续同向计数）
    IF rDevPct > rWarnEff THEN
        nDir := 1;
    ELSIF rDevPct < (0.0 - rWarnEff) THEN
        nDir := -1;
    ELSE
        nDir := 0;
    END_IF;

    bValid := TRUE;
END_IF;

FC_DL_PharmaFillWeightReject := bReject;
END_FUNCTION
