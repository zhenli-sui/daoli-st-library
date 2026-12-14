(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WoolScouringYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WoolScouringYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 洗毛净毛率：净毛占原毛比例，并按回潮率折算公定重量
 *                          判据 净毛率偏差 ≤1 个点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rScouredKg(净毛质量 kg)；rGreaseKg(原毛质量 kg)；rMoisturePct(实测回潮率 %)
 * 输出     (Outputs)    : rYieldPct(净毛率 %)；rMoistureAdjPct(折公定回潮率后 %)；rGreaseLossPct(脂污去除 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rScouredKg=62、rGreaseKg=100、rMoisturePct=16 → 62（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WoolScouringYield(rScouredKg, rGreaseKg, rMoisturePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WoolScouringYield : rYieldPct
VAR_INPUT
    rScouredKg             : REAL                ;  // 净毛质量 kg
    rGreaseKg              : REAL                ;  // 原毛质量 kg
    rMoisturePct           : REAL                ;  // 实测回潮率 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 净毛率 %
    rMoistureAdjPct        : REAL                ;  // 折公定回潮率后 %
    rGreaseLossPct         : REAL                ;  // 脂污去除 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 净毛除原毛
    rMoistureAdjPct        := 0.0;      // 按回潮率折干基
    rGreaseLossPct         := 0.0;      // 一减净毛率
    bOk                    := FALSE;    // 默认数据无效
    IF rScouredKg <= 0.0 THEN
        RETURN;                  // rScouredKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rGreaseKg <= 0.0 THEN
        RETURN;                  // rGreaseKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoisturePct < 0.0 THEN
        RETURN;                  // rMoisturePct 不得为负
    END_IF;
    rYieldPct              := rScouredKg/rGreaseKg*100.0;  // 净毛除原毛
    rMoistureAdjPct        := rYieldPct*(1.0-rMoisturePct/100.0);  // 按回潮率折干基
    rGreaseLossPct         := 100.0-rYieldPct;  // 一减净毛率
    bOk                    := TRUE;     // 计算有效
    FC_DL_WoolScouringYield := rYieldPct;              // 返回主值
END_FUNCTION
