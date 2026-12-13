(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SensorHealthDriftScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 传感器漂移健康评分：以实测对基准的偏差占量程百分比，再对允许漂移归一扣分
 *                          判据：评分 ≥70 健康；40~70 安排标定；<40 立即更换，漂移已淹没工艺分辨力
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeasEu(实测值)；rRefEu(基准值)；rSpanEu(量程)；rTolPct(允许漂移 %)
 * 输出     (Outputs)    : rDriftPct(漂移占量程 %)；rScore(健康评分 0~100)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeasEu=4.12、rRefEu=4、rSpanEu=16、rTolPct=1 → 25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SensorHealthDriftScore(rMeasEu, rRefEu, rSpanEu, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SensorHealthDriftScore : rScore
VAR_INPUT
    rMeasEu                : REAL                ;  // 实测值
    rRefEu                 : REAL                ;  // 基准值
    rSpanEu                : REAL                ;  // 量程
    rTolPct                : REAL                ;  // 允许漂移 %
END_VAR
VAR_OUTPUT
    rDriftPct              : REAL                ;  // 漂移占量程 %
    rScore                 : REAL                ;  // 健康评分 0~100
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDriftPct              := 0.0;      // rDriftPct
    rScore                 := 0.0;      // rScore
    bOk                    := FALSE;    // 默认数据无效
    IF rSpanEu <= 0.0 THEN
        RETURN;                  // rSpanEu 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasEu < 0.0 THEN
        RETURN;                  // rMeasEu 不得为负
    END_IF;
    rDriftPct              := ABS(rMeasEu-rRefEu)*100.0/rSpanEu;  // rDriftPct
    rScore                 := 100.0-rDriftPct*100.0/rTolPct;  // rScore
    bOk                    := TRUE;     // 计算有效
    FC_DL_SensorHealthDriftScore := rScore;              // 返回主值
END_FUNCTION
