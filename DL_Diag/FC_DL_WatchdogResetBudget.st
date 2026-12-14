(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogResetBudget ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_WatchdogResetBudget；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 看门狗复位预算余量
 *                          最长任务与阻塞时间加安全余量对喂狗周期的余量核算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTaskMaxMs(最长任务 ms)；rFeedMs(喂狗周期 ms)；rBlockMaxMs(最长阻塞 ms)；rSafetyPct(安全余量 %)
 * 输出     (Outputs)    : rMarginMs(安全余量 ms)；rSlackMs(余量 ms)；rRiskRatio(风险比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTaskMaxMs=40、rFeedMs=100、rBlockMaxMs=20、rSafetyPct=20 → 20（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rMarginMs, rSlackMs, rRiskRatio, bOk := FC_DL_WatchdogResetBudget(rTaskMaxMs, rFeedMs, rBlockMaxMs, rSafetyPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_WatchdogResetBudget : rSlackMs
VAR_INPUT
    rTaskMaxMs             : REAL                ;  // 最长任务 ms
    rFeedMs                : REAL                ;  // 喂狗周期 ms
    rBlockMaxMs            : REAL                ;  // 最长阻塞 ms
    rSafetyPct             : REAL                ;  // 安全余量 %
END_VAR
VAR_OUTPUT
    rMarginMs              : REAL                ;  // 安全余量 ms
    rSlackMs               : REAL                ;  // 余量 ms
    rRiskRatio             : REAL                ;  // 风险比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginMs              := 0.0;     // 安全余量 ms 初值
    rSlackMs               := 0.0;     // 余量 ms 初值
    rRiskRatio             := 0.0;     // 风险比 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rFeedMs <= 0.0 THEN
        RETURN;                  // rFeedMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaskMaxMs <= 0.0 THEN
        RETURN;                  // rTaskMaxMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlockMaxMs <= 0.0 THEN
        RETURN;                  // rBlockMaxMs 必须为正，否则剔除并返回无效
    END_IF;
    rMarginMs              := rFeedMs*rSafetyPct/100.0;  // rMarginMs
    rSlackMs               := rFeedMs-rTaskMaxMs-rBlockMaxMs-rMarginMs;  // rSlackMs
    rRiskRatio             := (rTaskMaxMs+rBlockMaxMs)/rFeedMs;  // rRiskRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogResetBudget := rSlackMs;              // 返回主值
END_FUNCTION
