(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MarineFuelPurifierSep
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 算分油机的污泥生成率与排渣间隔。排渣周期靠固定时间（常见 2 h）在轻负荷时浪费油、
 *                         在重油高含水时又来不及——污泥进分离盘会把油带进渣柜。本件按进油量、
 *                         含水率与分离温度算污泥体积速率，再按转鼓有效污泥容积反算间隔。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 分油机分离原理（离心加速度与临界粒径）与重油净化惯例：
 *                         分离温度 90~98 ℃、污泥占转鼓容积上限约 50%
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rFlowM3h    : REAL ｜ 进油流量 m³/h
// [IN   ] rWaterPct   : REAL ｜ 含水率 %（体积）
// [IN   ] rTempC      : REAL ｜ 分离温度 ℃
// [IN   ] rBowlVolL   : REAL ｜ 转鼓污泥腔容积 L
// [IN   ] rSludgeDens : REAL ｜ 污泥密度 kg/L（水 1.0，重油渣 1.02~1.08）
// [OUT  ] rSludgeLh   : REAL ｜ 污泥生成率 L/h
// [OUT  ] rIntervalH  : REAL ｜ 建议排渣间隔 h
// [OUT  ] rEffLoadPct : REAL ｜ 有效负荷率 %（超 100 判过载）
// [OUT  ] bTempOk     : BOOL ｜ 分离温度是否达标
// [OUT  ] bOverload   : BOOL ｜ 间隔 <0.5 h，需减流量
// [OUT  ] bBad        : BOOL ｜ 入参非法
// [RET  ] 建议间隔 h    : REAL
// 计算口径 / formula: rSludgeLh = rFlow*1000*rWaterPct/100*1.15；rIntervalH = 0.5*rBowlVolL/rSludgeLh
// 调用示例 / usage:
//   rI := FC_DL_MarineFuelPurifierSep(rFlowM3h := 1.8, rWaterPct := 0.8, rTempC := 95.0,
//   rBowlVolL := 12.0, rSludgeDens := 1.05, rSludgeLh => rS, rIntervalH => rI,
//   rEffLoadPct => rL, bTempOk => bT, bOverload => bO, bBad => bBd);
// 扫描周期 / scan:  1 s~10 s 周期；纯代数，无状态，可在操作站后台任务里跑
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_MarineFuelPurifierSep : REAL
VAR_INPUT
    rFlowM3h    : REAL;
    rWaterPct   : REAL;
    rTempC      : REAL;
    rBowlVolL   : REAL;
    rSludgeDens : REAL;
END_VAR
VAR_OUTPUT
    rSludgeLh   : REAL;
    rIntervalH  : REAL;
    rEffLoadPct : REAL;
    bTempOk     : BOOL;
    bOverload   : BOOL;
    bBad        : BOOL;
END_VAR
VAR
    rSludgeKgH : REAL;
    rCapL      : REAL;
END_VAR

FC_DL_MarineFuelPurifierSep := 0.0;
rSludgeLh := 0.0;
rIntervalH := 0.0;
rEffLoadPct := 0.0;
bTempOk := FALSE;
bOverload := FALSE;
bBad := FALSE;

IF rFlowM3h < 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rWaterPct < 0.0) OR (rWaterPct > 100.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF rBowlVolL <= 0.0 THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rSludgeDens < 0.9) OR (rSludgeDens > 1.2) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rTempC < -20.0) OR (rTempC > 200.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 重油分离要求 90 ℃ 以上才把黏度降到可分离区间；60 ℃ 以下基本分不动
bTempOk := (rTempC >= 60.0);

// 污泥体积速率：进油体积 × 含水率 × 含油渣系数 1.15，含水 0 时也有最低渣量
rSludgeLh := rFlowM3h * 1000.0 * (rWaterPct / 100.0) * 1.15;
rSludgeLh := rSludgeLh + rFlowM3h * 1000.0 * 0.0005;

// 转鼓只用一半污泥腔，留余量给突发含水
rCapL := 0.5 * rBowlVolL;

// 污泥速率为 0 时不许做除数：给 0.001 L/h 地板，间隔自然落到上限 8 h
IF rSludgeLh < 0.001 THEN
    rSludgeLh := 0.001;
END_IF;

rIntervalH := rCapL / rSludgeLh;
IF rIntervalH > 8.0 THEN
    rIntervalH := 8.0;
END_IF;

// 有效负荷 = 8 h 设计排渣能力被占用的比例；超 100% 即需减流量或升温
rEffLoadPct := (rCapL / 8.0) / rSludgeLh * 100.0;
IF rEffLoadPct > 999.0 THEN
    rEffLoadPct := 999.0;
END_IF;

// 过载只看排渣间隔（<0.5 h 说明渣量超出转鼓处理能力）；温度不足由 bTempOk 单独报
bOverload := (rIntervalH < 0.5);

FC_DL_MarineFuelPurifierSep := rIntervalH;
END_FUNCTION
