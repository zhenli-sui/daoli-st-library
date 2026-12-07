(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MaintSpareReorderPoint
 * 类型 (Type)           : FB（备件再订货点与在库可支撑天数）
 * 目录 (Category)       : DL_Device
 * 功能 (Function)       : 由日消耗速率、采购提前期与安全天数算再订货点，并给出
 *                         「现有库存还能撑几天」。两个数回答两个不同问题：要不要下单、
 *                         还能等多久——只报库存数量在采购会上没法决策。
 *                         现场价值：易损件断供造成的非计划停机，多数不是没钱买，
 *                         而是没人把「提前期 + 安全天数」折算成下单触发点。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 14224（备件与维护资源数据）
 *                         与 EN 13306 关于备件保障的原则，结合 (s,Q) 再订货点模型
 *                         独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；纯代数。
 * 接口约定 (Contract)   : 消耗速率为 0 时 bNoConsume=TRUE，再订货点置 0 且不触发
 *                         补货（避免「长期不用件」被反复下单）；nDaysCover=-1 表示
 *                         不可计算。
 * 轮次 (Round)          : AUTHOR-R125 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEn           : BOOL ｜ 使能
// [IN   ] rConsumePerDay: REAL ｜ 日均消耗量（件/日）
// [IN   ] nLeadDays     : INT ｜ 采购提前期（日）
// [IN   ] nSafetyDays   : INT ｜ 安全库存天数
// [IN   ] nOnHand       : INT ｜ 当前在库数量
// [OUT  ] nReorderPoint : INT ｜ 再订货点（件）
// [OUT  ] bReorder      : BOOL ｜ 应下单（在库 ≤ 再订货点）
// [OUT  ] nDaysCover    : INT ｜ 在库可支撑天数（-1 = 不可计算）
// [OUT  ] bNoConsume    : BOOL ｜ 无消耗历史
// [OUT  ] bBadParam     : BOOL ｜ 入参非法
// 计算口径 / formula: ROP = ⌈consume × (lead + safety)⌉；cover = ⌊onHand / consume⌋
// 调用示例 / usage: fbRp(bEn := TRUE, rConsumePerDay := 2.5, nLeadDays := 14,
//   nSafetyDays := 7, nOnHand := 40);
//   IF fbRp.bReorder THEN 生成采购申请 END_IF
// 扫描周期 / scan:    每日一次（或库存变动触发）；无积分环节
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MaintSpareReorderPoint
VAR_INPUT
    bEn            : BOOL;
    rConsumePerDay : REAL;
    nLeadDays      : INT;
    nSafetyDays    : INT;
    nOnHand        : INT;
END_VAR
VAR_OUTPUT
    nReorderPoint : INT;
    bReorder      : BOOL;
    nDaysCover    : INT;
    bNoConsume    : BOOL;
    bBadParam     : BOOL;
END_VAR
VAR
    rNeed  : REAL;
    rCov   : REAL;
    nDays  : INT;
END_VAR

nReorderPoint := 0;
bReorder := FALSE;
nDaysCover := -1;
bNoConsume := FALSE;
bBadParam := FALSE;

IF NOT bEn THEN
    RETURN;
END_IF;

IF (rConsumePerDay < 0.0) OR (nLeadDays < 0) OR (nSafetyDays < 0) OR (nOnHand < 0) THEN
    bBadParam := TRUE;
    RETURN;
END_IF;

IF rConsumePerDay <= 0.0 THEN
    bNoConsume := TRUE;                        (* 无消耗：不下单、不算覆盖天数 *)
    RETURN;
END_IF;

nDays := nLeadDays + nSafetyDays;
rNeed := rConsumePerDay * INT_TO_REAL(nDays);

(* 向上取整，避免 0.1 的余量被截掉 *)
nReorderPoint := REAL_TO_INT(rNeed);
IF INT_TO_REAL(nReorderPoint) < rNeed THEN
    nReorderPoint := nReorderPoint + 1;
END_IF;

rCov := INT_TO_REAL(nOnHand) / rConsumePerDay;
IF rCov < 0.0 THEN
    rCov := 0.0;
END_IF;
nDaysCover := REAL_TO_INT(rCov);

IF nOnHand <= nReorderPoint THEN
    bReorder := TRUE;
END_IF;

END_FUNCTION_BLOCK
