(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerLoadingCalc
 * 类型 (Type)           : FC（变压器负载率与环境温度修正后的允许负载）
 * 目录 (Category)       : DL_Process
 * 功能 (Function)       : 由视在功率与额定容量算负载率，并按环境温度对「允许负载率」
 *                         做修正：夏季 40℃ 车间与冬季 5℃ 车间，同样 100% 负载的
 *                         绕组热点温度差十几度，寿命损耗完全不同。
 *                         现场价值：只看「负载率 95% 没超」会掩盖夏季过载风险；
 *                         给出温度修正后的允许值，才能在夏天提前错峰。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB/T 1094.7（电力变压器负载导则：
 *                         环境温度与负载能力的关系、热点温度限值）与 GB/T 6451
 *                         （油浸式变压器技术参数）关于温升限值的规定独立实现；
 *                         温度修正采用线性化简口径，已在接口约定中注明；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : 允许负载率口径：基准 20℃ 时为 100%，每升高 1℃ 降 1%，
 *                         低于 20℃ 每降 1℃ 增 1%，并钳在 80%~110%。这是工程简化，
 *                         精算须按 GB/T 1094.7 的温升模型与日负荷曲线。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rSkva    : REAL ｜ 当前视在功率（kVA）
// [IN   ] rRatedKva: REAL ｜ 额定容量（kVA），必须 >0
// [IN   ] rAmbientC: REAL ｜ 环境温度（℃）
// [OUT  ] rLoadPct    : REAL ｜ 负载率（%）
// [OUT  ] rAllowedPct : REAL ｜ 温度修正后的允许负载率（%）
// [OUT  ] nClass      : INT ｜ 0 正常 / 1 注意（>90% 允许值）/ 2 过载 / 3 严重（>110% 允许值）
// [OUT  ] bOverload   : BOOL ｜ 超过修正后允许值
// [OUT  ] bBadParam   : BOOL ｜ 容量非法或功率为负
// 计算口径 / formula: load% = S/Sr×100；allowed% = 100 − (T−20)，钳位 80~110
// 调用示例 / usage: FC_DL_TransformerLoadingCalc(rSkva := rS, rRatedKva := 1250.0,
//   rAmbientC := rT, rLoadPct => rLd, rAllowedPct => rAl, nClass => nC,
//   bOverload => bOv, bBadParam => bBad);
//   IF nC >= 2 THEN 提示错峰或投风机降温 END_IF
// 扫描周期 / scan:    FUNCTION 无状态；1 s 级或每分钟调用
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_TransformerLoadingCalc : INT
VAR_INPUT
    rSkva     : REAL;
    rRatedKva : REAL;
    rAmbientC : REAL;
END_VAR
VAR_OUTPUT
    rLoadPct    : REAL;
    rAllowedPct : REAL;
    nClass      : INT;
    bOverload   : BOOL;
    bBadParam   : BOOL;
END_VAR
VAR
    rAl : REAL;
    rT  : REAL;
END_VAR

FC_DL_TransformerLoadingCalc := 0;
rLoadPct := 0.0;
rAllowedPct := 100.0;
nClass := 0;
bOverload := FALSE;
bBadParam := FALSE;

IF (rRatedKva <= 0.0) OR (rSkva < 0.0) THEN
    bBadParam := TRUE;
    FC_DL_TransformerLoadingCalc := -1;
    RETURN;
END_IF;

rLoadPct := rSkva / rRatedKva * 100.0;

rT := rAmbientC;
IF rT < -40.0 THEN
    rT := -40.0;
END_IF;
IF rT > 80.0 THEN
    rT := 80.0;
END_IF;

rAl := 100.0 - (rT - 20.0);
IF rAl > 110.0 THEN
    rAl := 110.0;
END_IF;
IF rAl < 80.0 THEN
    rAl := 80.0;
END_IF;
rAllowedPct := rAl;

IF rLoadPct > (rAl * 1.10) THEN
    nClass := 3;
    bOverload := TRUE;
ELSIF rLoadPct > rAl THEN
    nClass := 2;
    bOverload := TRUE;
ELSIF rLoadPct > (rAl * 0.90) THEN
    nClass := 1;
ELSE
    nClass := 0;
END_IF;

FC_DL_TransformerLoadingCalc := nClass;
END_FUNCTION
