(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DewaterFiltrateSolidLoss
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·污泥脱水
 * 功能 (Function)       :
 *   污泥脱水机的固体平衡核算：进泥固体 = 泥饼固体 + 滤液流失固体。
 *   折算：DS(kg/h) = 流量(m³/h) × 含固率(%) × 10
 *         （因为 1% 含固 ≈ 10 kg/m³，污泥密度按 1.0 t/m³ 近似，误差 <3%）
 *   为什么这件重要：脱水岗位的 KPI 常写成"泥饼含水率"，但含水率达标并不等于
 *   固体回收率高——把絮凝剂加爆可以把含水率压下去，同时滤液 SS 飙到 3000 mg/L，
 *   等于把污泥从"饼"搬回"水"，在厂内无限循环。真正该看的是回收率。
 *   本件同时输出滤液流失固体质量流与回收率，并把"含水率达标但回收率低"
 *   单独标记（bHiddenLoss），这是现场最常见的假达标。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 CJJ 131《污泥处理处置
 *                         技术规程》脱水固体回收率条款与 GB 50014 第 6.8 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL
 * 接口约定 (Contract)   : 只核算，不控加药与差速；密度按 1.0 近似并注明
 * 轮次 (Round)          : AUTHOR-R144 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] fFeedQ  : REAL ｜ 进泥流量 m³/h
// [IN ] fFeedTs : REAL ｜ 进泥含固率 %（0.5..12）
// [IN ] fCakeTs : REAL ｜ 泥饼含固率 %（10..45）
// [IN ] fFilSs  : REAL ｜ 滤液悬浮固体 mg/L（0..20000）
// [IN ] fCakeQ  : REAL ｜ 泥饼流量 m³/h（可为 0，此时由固体平衡反算）
// [OUT] fFeedDs : REAL ｜ 进泥干固体 kg/h
// [OUT] fCakeDs : REAL ｜ 泥饼干固体 kg/h
// [OUT] fLossDs : REAL ｜ 滤液流失干固体 kg/h
// [OUT] fRecovery : REAL ｜ 固体回收率 %（0..100）
// [OUT] fCakeQCalc : REAL ｜ 由平衡反算的泥饼体积流量 m³/h
// [OUT] bHiddenLoss : BOOL｜ 泥饼含固率达标（≥20%）但回收率 <90%
// [OUT] nTier   : INT ｜ 0 优（≥95%）1 可（90~95%）2 差（80~90%）3 严重（<80%）
// [OUT] bOk     : BOOL｜ 输入有效
// 计算口径 / formula: fFeedDs = fFeedQ×fFeedTs×10；fLossDs = fFeedQ×fFilSs/1000；
//                     fCakeDs = fFeedDs − fLossDs；fRecovery = fCakeDs/fFeedDs×100
// 调用示例 / usage:
//   bOk := FC_DL_DewaterFiltrateSolidLoss(fFeedQ := 20.0, fFeedTs := 3.5, fCakeTs := 22.0,
//            fFilSs := 800.0, fCakeQ := 0.0, fFeedDs => fFd, fCakeDs => fCd, fLossDs => fLd,
//            fRecovery => fR, fCakeQCalc => fCq, bHiddenLoss => bH, nTier => nT, bOk => bK);
//   // 进泥 700 kg/h，滤液流失 16 kg/h → 回收率 97.7%（优），泥饼 3.11 m³/h
// 扫描周期 / scan:  每 15 min 或批次结束时；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DewaterFiltrateSolidLoss : BOOL
VAR_INPUT
    fFeedQ  : REAL;
    fFeedTs : REAL;
    fCakeTs : REAL;
    fFilSs  : REAL;
    fCakeQ  : REAL;
END_VAR
VAR_OUTPUT
    fFeedDs    : REAL;
    fCakeDs    : REAL;
    fLossDs    : REAL;
    fRecovery  : REAL;
    fCakeQCalc : REAL;
    bHiddenLoss : BOOL;
    nTier      : INT;
    bOk        : BOOL;
END_VAR

fFeedDs := 0.0;
fCakeDs := 0.0;
fLossDs := 0.0;
fRecovery := 0.0;
fCakeQCalc := 0.0;
bHiddenLoss := FALSE;
nTier := 0;
bOk := FALSE;

// 段 1｜有效域：进泥流量与含固率必须为正；泥饼含固率必须高于进泥（否则不是脱水）
IF (fFeedQ <= 0.0) OR (fFeedQ > 500.0) THEN
    FC_DL_DewaterFiltrateSolidLoss := FALSE;
    RETURN;
END_IF;
IF (fFeedTs <= 0.0) OR (fFeedTs > 12.0) THEN
    FC_DL_DewaterFiltrateSolidLoss := FALSE;
    RETURN;
END_IF;
IF (fCakeTs <= fFeedTs) OR (fCakeTs > 60.0) THEN
    FC_DL_DewaterFiltrateSolidLoss := FALSE;
    RETURN;
END_IF;
IF (fFilSs < 0.0) OR (fFilSs > 20000.0) THEN
    FC_DL_DewaterFiltrateSolidLoss := FALSE;
    RETURN;
END_IF;

// 段 2｜固体流：1% 含固 ≈ 10 kg/m³（密度按 1.0 t/m³）
fFeedDs := fFeedQ * fFeedTs * 10.0;
fLossDs := (fFeedQ * fFilSs) / 1000.0;

// 段 3｜平衡：流失不可能大于进泥（仪表故障时会出现），按 0 回收兜底
IF fLossDs > fFeedDs THEN
    fLossDs := fFeedDs;
END_IF;
fCakeDs := fFeedDs - fLossDs;
IF fFeedDs > 0.0 THEN
    fRecovery := (fCakeDs * 100.0) / fFeedDs;
ELSE
    fRecovery := 0.0;
END_IF;

// 段 4｜泥饼体积：优先用实测流量，为 0 时按固体平衡反算
IF fCakeQ > 0.0 THEN
    fCakeQCalc := fCakeQ;
ELSE
    fCakeQCalc := fCakeDs / (fCakeTs * 10.0);
END_IF;

// 段 5｜假达标标记与分级
IF (fCakeTs >= 20.0) AND (fRecovery < 90.0) THEN
    bHiddenLoss := TRUE;
END_IF;

IF fRecovery >= 95.0 THEN
    nTier := 0;
ELSIF fRecovery >= 90.0 THEN
    nTier := 1;
ELSIF fRecovery >= 80.0 THEN
    nTier := 2;
ELSE
    nTier := 3;
END_IF;

bOk := TRUE;
FC_DL_DewaterFiltrateSolidLoss := TRUE;
END_FUNCTION
