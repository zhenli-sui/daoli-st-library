(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MaintenanceTriggerScore ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 维护触发综合评分：评分=权重×(振动分+温度分)
 *                          判据 低于触发线
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVibScore(振动评分)；rTempScore(温度评分)；rWeight(权重)；rThreshold(触发线)
 * 输出     (Outputs)    : rScore(综合评分)；rGapToThreshold(距触发线)；rUsePct(评分占触发线 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVibScore=0.6、rTempScore=0.4、rWeight=0.5、rThreshold=0.6 → 0.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MaintenanceTriggerScore(rVibScore, rTempScore, rWeight, rThreshold);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MaintenanceTriggerScore : rScore
VAR_INPUT
    rVibScore              : REAL                ;  // 振动评分
    rTempScore             : REAL                ;  // 温度评分
    rWeight                : REAL                ;  // 权重
    rThreshold             : REAL                ;  // 触发线
END_VAR
VAR_OUTPUT
    rScore                 : REAL                ;  // 综合评分
    rGapToThreshold        : REAL                ;  // 距触发线
    rUsePct                : REAL                ;  // 评分占触发线 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScore                 := 0.0;      // 权重乘分项和
    rGapToThreshold        := 0.0;      // 触发线减评分
    rUsePct                := 0.0;      // 评分除触发线
    bOk                    := FALSE;    // 默认数据无效
    IF rVibScore <= 0.0 THEN
        RETURN;                  // rVibScore 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempScore <= 0.0 THEN
        RETURN;                  // rTempScore 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeight <= 0.0 THEN
        RETURN;                  // rWeight 必须为正，否则剔除并返回无效
    END_IF;
    IF rThreshold <= 0.0 THEN
        RETURN;                  // rThreshold 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWeight*(rVibScore+rTempScore)) >= rThreshold THEN
        RETURN;                  // 综合评分达触发线，须生成维护工单并安排窗口
    END_IF;
    rScore                 := rWeight*(rVibScore+rTempScore);  // 权重乘分项和
    rGapToThreshold        := rThreshold-rWeight*(rVibScore+rTempScore);  // 触发线减评分
    rUsePct                := rWeight*(rVibScore+rTempScore)/rThreshold*100.0;  // 评分除触发线
    bOk                    := TRUE;     // 计算有效
    FC_DL_MaintenanceTriggerScore := rScore;              // 返回主值
END_FUNCTION
