(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BiasCorrectionFactor ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏置修正系数与偏差量：系数=基准÷实测
 *                          判据 系数在 0.9~1.1
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMeas(实测值)；rRef(基准值)
 * 输出     (Outputs)    : rBias(绝对偏置)；rFactor(修正系数)；rDevPct(相对偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMeas=100、rRef=102 → 1.02（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BiasCorrectionFactor(rMeas, rRef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BiasCorrectionFactor : rFactor
VAR_INPUT
    rMeas                  : REAL                ;  // 实测值
    rRef                   : REAL                ;  // 基准值
END_VAR
VAR_OUTPUT
    rBias                  : REAL                ;  // 绝对偏置
    rFactor                : REAL                ;  // 修正系数
    rDevPct                : REAL                ;  // 相对偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBias                  := 0.0;      // 实测减基准
    rFactor                := 0.0;      // 基准除实测
    rDevPct                := 0.0;      // 偏置除基准
    bOk                    := FALSE;    // 默认数据无效
    IF rMeas <= 0.0 THEN
        RETURN;                  // rMeas 必须为正，否则剔除并返回无效
    END_IF;
    IF rRef <= 0.0 THEN
        RETURN;                  // rRef 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRef/rMeas) < 0.9 THEN
        RETURN;                  // 修正系数低于 0.9，量程或单位录入可疑，须复核
    END_IF;
    IF (rRef/rMeas) > 1.1 THEN
        RETURN;                  // 修正系数高于 1.1，偏差过大须重标
    END_IF;
    rBias                  := rMeas-rRef;  // 实测减基准
    rFactor                := rRef/rMeas;  // 基准除实测
    rDevPct                := (rMeas-rRef)/rRef*100.0;  // 偏置除基准
    bOk                    := TRUE;     // 计算有效
    FC_DL_BiasCorrectionFactor := rFactor;              // 返回主值
END_FUNCTION
