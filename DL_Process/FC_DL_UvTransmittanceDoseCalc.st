(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UvTransmittanceDoseCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·水处理·紫外消毒
 * 功能 (Function)       :
 *   按 UV254 透光率修正紫外消毒的有效剂量，并反算达标所需的灯功率比例。
 *   物理依据：紫外剂量 = 光强 × 停留时间，而光强随水深按 Beer-Lambert 衰减。
 *   透光率从 95% 掉到 85% 时，同样的灯功率与流量下，有效剂量约降到
 *   (85/95)² ≈ 0.80 倍——这个"平方"关系来自往返路径（内径反射+水体两次穿透），
 *   工程上作为经验修正指数，比线性修正更贴近实测 RED（等效还原剂量）。
 *   为什么必须做这件：UV 消毒的合规判据是剂量（mJ/cm²），而在线仪只测透光率与流量。
 *   不修正就会出现"灯全开、剂量表显示达标、粪大肠菌群仍超标"的经典事故。
 *   反向输出 fPowerRatio 让运行人员知道"还差多少灯"，而不是只看到一个红字。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 GB 50014 第 6.11 节（消毒）
 *                         与 US EPA《UV Disinfection Guidance Manual》第 4 章
 *                         （RED 与 UVT 修正关系）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 经验指数固定 2.0 并显式注明；只出比例，不直接调光
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fDoseNom  : REAL ｜ 标称剂量 mJ/cm²（厂家按 95% UVT 标定）
// [IN ] fUvt      : REAL ｜ 实测 UV254 透光率 %（50..100）
// [IN ] fUvtRef   : REAL ｜ 标定基准透光率 %（通常 95）
// [IN ] fDoseNeed : REAL ｜ 达标所需最小剂量 mJ/cm²（一级 A 常用 15~22）
// [IN ] fFlowRatio: REAL ｜ 当前流量/设计流量（0.2..1.5，用于停留时间修正）
// [OUT] fDoseEff  : REAL ｜ 修正后有效剂量 mJ/cm²
// [OUT] fUvtFactor : REAL ｜ 透光率修正系数（0..1）
// [OUT] fPowerRatio : REAL ｜ 达到 fDoseNeed 所需灯功率比例（>1 表示现有灯不够）
// [OUT] fMargin   : REAL ｜ 剂量裕度 %（负=不足）
// [OUT] nTier     : INT ｜ 0 充足(≥30%) 1 关注(10~30%) 2 临界(0~10%) 3 不足
// [OUT] bOk       : BOOL｜ 输入有效
// 计算口径 / formula: fUvtFactor = (fUvt/fUvtRef)²；fDoseEff = fDoseNom×fUvtFactor/fFlowRatio；
//                     fPowerRatio = fDoseNeed/fDoseEff
// 调用示例 / usage:
//   bOk := FC_DL_UvTransmittanceDoseCalc(fDoseNom := 25.0, fUvt := 85.0, fUvtRef := 95.0,
//            fDoseNeed := 20.0, fFlowRatio := 1.0, fDoseEff => fDe, fUvtFactor => fUf,
//            fPowerRatio => fPr, fMargin => fM, nTier => nT, bOk => bK);
//   // 修正系数 0.80 → 有效 20.0 mJ/cm²，恰好等于需求，裕度 0%（临界）
// 扫描周期 / scan:  每 1~5 min（随 UVT 仪更新）；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_UvTransmittanceDoseCalc : BOOL
VAR_INPUT
    fDoseNom   : REAL;
    fUvt       : REAL;
    fUvtRef    : REAL;
    fDoseNeed  : REAL;
    fFlowRatio : REAL;
END_VAR
VAR_OUTPUT
    fDoseEff   : REAL;
    fUvtFactor : REAL;
    fPowerRatio : REAL;
    fMargin    : REAL;
    nTier      : INT;
    bOk        : BOOL;
END_VAR
VAR
    fRatio : REAL;
END_VAR

fDoseEff := 0.0;
fUvtFactor := 0.0;
fPowerRatio := 0.0;
fMargin := 0.0;
nTier := 0;
bOk := FALSE;

// 段 1｜有效域：透光率与基准必须在 (0,100]，流量比与需求为正（除零防线）
IF (fUvt <= 0.0) OR (fUvt > 100.0) THEN
    FC_DL_UvTransmittanceDoseCalc := FALSE;
    RETURN;
END_IF;
IF (fUvtRef <= 0.0) OR (fUvtRef > 100.0) THEN
    FC_DL_UvTransmittanceDoseCalc := FALSE;
    RETURN;
END_IF;
IF (fDoseNeed <= 0.0) OR (fDoseNom <= 0.0) THEN
    FC_DL_UvTransmittanceDoseCalc := FALSE;
    RETURN;
END_IF;
IF (fFlowRatio < 0.05) OR (fFlowRatio > 3.0) THEN
    FC_DL_UvTransmittanceDoseCalc := FALSE;
    RETURN;
END_IF;

// 段 2｜透光率修正：平方关系，上限 1.0（透光率高于基准时不额外奖励剂量）
fRatio := fUvt / fUvtRef;
fUvtFactor := fRatio * fRatio;
IF fUvtFactor > 1.0 THEN
    fUvtFactor := 1.0;
END_IF;

// 段 3｜有效剂量：流量增大 → 停留时间缩短 → 剂量线性下降
fDoseEff := (fDoseNom * fUvtFactor) / fFlowRatio;

// 段 4｜所需灯功率比例与裕度
IF fDoseEff > 0.0 THEN
    fPowerRatio := fDoseNeed / fDoseEff;
    fMargin := ((fDoseEff - fDoseNeed) * 100.0) / fDoseNeed;
ELSE
    fPowerRatio := 99.0;                // 无效剂量，给一个明显超限的值促使动作
    fMargin := -100.0;
END_IF;

// 段 5｜分级
IF fMargin >= 30.0 THEN
    nTier := 0;
ELSIF fMargin >= 10.0 THEN
    nTier := 1;
ELSIF fMargin >= 0.0 THEN
    nTier := 2;
ELSE
    nTier := 3;
END_IF;

bOk := TRUE;
FC_DL_UvTransmittanceDoseCalc := TRUE;
END_FUNCTION
