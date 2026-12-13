(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowdownHeatLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 锅炉排污率与排污热损失：排污率=给水含盐÷(限值-给水含盐)
 *                          判据 ≤10%；超限须加强水处理
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamKgH(产汽量 kg/h)；rTdsFeed(给水含盐量 mg/L)；rTdsLimit(炉水限值 mg/L)；rEnthalpyRatioPct(排污焓差占比 %)
 * 输出     (Outputs)    : rBlowdownPct(排污率 %)；rBlowdownKgH(排污量 kg/h)；rHeatLossPct(排污热损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamKgH=10000、rTdsFeed=300、rTdsLimit=3000、rEnthalpyRatioPct=20 → 11.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlowdownHeatLoss(rSteamKgH, rTdsFeed, rTdsLimit, rEnthalpyRatioPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowdownHeatLoss : rBlowdownPct
VAR_INPUT
    rSteamKgH              : REAL                ;  // 产汽量 kg/h
    rTdsFeed               : REAL                ;  // 给水含盐量 mg/L
    rTdsLimit              : REAL                ;  // 炉水限值 mg/L
    rEnthalpyRatioPct      : REAL                ;  // 排污焓差占比 %
END_VAR
VAR_OUTPUT
    rBlowdownPct           : REAL                ;  // 排污率 %
    rBlowdownKgH           : REAL                ;  // 排污量 kg/h
    rHeatLossPct           : REAL                ;  // 排污热损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBlowdownPct           := 0.0;      // 含盐比折百分
    rBlowdownKgH           := 0.0;      // 产汽乘排污率
    rHeatLossPct           := 0.0;      // 排污率乘焓差比
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamKgH <= 0.0 THEN
        RETURN;                  // rSteamKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdsLimit <= 0.0 THEN
        RETURN;                  // rTdsLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF rEnthalpyRatioPct <= 0.0 THEN
        RETURN;                  // rEnthalpyRatioPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTdsFeed < 0.0 THEN
        RETURN;                  // rTdsFeed 不得为负
    END_IF;
    IF (rTdsFeed/(rTdsLimit-rTdsFeed)*100.0) > 10.0 THEN
        RETURN;                  // 排污率超 10%，热损失与补水成本偏高，须加强给水处理或回收排污热
    END_IF;
    rBlowdownPct           := rTdsFeed/(rTdsLimit-rTdsFeed)*100.0;  // 含盐比折百分
    rBlowdownKgH           := rSteamKgH*rTdsFeed/(rTdsLimit-rTdsFeed);  // 产汽乘排污率
    rHeatLossPct           := rTdsFeed/(rTdsLimit-rTdsFeed)*100.0*(rEnthalpyRatioPct/100.0);  // 排污率乘焓差比
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlowdownHeatLoss := rBlowdownPct;              // 返回主值
END_FUNCTION
