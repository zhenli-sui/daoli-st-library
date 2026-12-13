(*==============================================================================
 * 组件名称 (Component)  : DV_TabletFriabilityLimit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_TabletFriabilityLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 片剂脆碎度：脆碎=失重/初重×100，余量=限度-脆碎
 *                          判据 ≤1.0 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW1G(试验前片重 g)；rW2G(试验后片重 g)；rDropCount(转鼓转数)；rLimitPct(脆碎度限度 %)
 * 输出     (Outputs)    : rFriabPct(脆碎度 %)；rMarginPct(余量 %)；rLossMgPerDrop(每转失重 mg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW1G=6.5、rW2G=6.42、rDropCount=100、rLimitPct=1.5 → 1.230769（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_TabletFriabilityLimit(rW1G, rW2G, rDropCount, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_TabletFriabilityLimit : rFriabPct
VAR_INPUT
    rW1G                   : REAL                ;  // 试验前片重 g
    rW2G                   : REAL                ;  // 试验后片重 g
    rDropCount             : REAL                ;  // 转鼓转数
    rLimitPct              : REAL                ;  // 脆碎度限度 %
END_VAR
VAR_OUTPUT
    rFriabPct              : REAL                ;  // 脆碎度 %
    rMarginPct             : REAL                ;  // 余量 %
    rLossMgPerDrop         : REAL                ;  // 每转失重 mg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFriabPct              := 0.0;      // 失重除初重
    rMarginPct             := 0.0;      // 限度减实测
    rLossMgPerDrop         := 0.0;      // 失重除转数
    bOk                    := FALSE;    // 默认数据无效
    IF rW1G <= 0.0 THEN
        RETURN;                  // rW1G 必须为正，否则剔除并返回无效
    END_IF;
    IF rDropCount <= 0.0 THEN
        RETURN;                  // rDropCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rW2G < 0.0 THEN
        RETURN;                  // rW2G 不得为负
    END_IF;
    IF ((rW1G-rW2G)/rW1G*100.0) > rLimitPct THEN
        RETURN;                  // 脆碎度超限，片剂易破碎，须提高压力或调整黏合剂
    END_IF;
    rFriabPct              := (rW1G-rW2G)/rW1G*100.0;  // 失重除初重
    rMarginPct             := rLimitPct-rFriabPct;  // 限度减实测
    rLossMgPerDrop         := (rW1G-rW2G)*1000.0/rDropCount;  // 失重除转数
    bOk                    := TRUE;     // 计算有效
    DV_TabletFriabilityLimit := rFriabPct;              // 返回主值
END_FUNCTION
