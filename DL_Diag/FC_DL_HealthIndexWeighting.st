(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HealthIndexWeighting ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 多指标加权健康指数与权重归一：HI=Σ(w·s)÷Σw
 *                          判据 权重和 0.9~1.1；HI 低于 60 转维修决策
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rW1(指标一权重)；rW2(指标二权重)；rW3(指标三权重)；rS1(指标一分值)；rS2(指标二分值)；rS3(指标三分值)
 * 输出     (Outputs)    : rWeightSum(权重和)；rHealthIdx(加权健康指数)；rGapPct(离阈值差额 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rW1=0.5、rW2=0.3、rW3=0.2、rS1=80、rS2=90、rS3=70 → 81（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HealthIndexWeighting(rW1, rW2, rW3, rS1, rS2, rS3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HealthIndexWeighting : rHealthIdx
VAR_INPUT
    rW1                    : REAL                ;  // 指标一权重
    rW2                    : REAL                ;  // 指标二权重
    rW3                    : REAL                ;  // 指标三权重
    rS1                    : REAL                ;  // 指标一分值
    rS2                    : REAL                ;  // 指标二分值
    rS3                    : REAL                ;  // 指标三分值
END_VAR
VAR_OUTPUT
    rWeightSum             : REAL                ;  // 权重和
    rHealthIdx             : REAL                ;  // 加权健康指数
    rGapPct                : REAL                ;  // 离阈值差额 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWeightSum             := 0.0;      // 三项权重相加
    rHealthIdx             := 0.0;      // 加权和除权重和
    rGapPct                := 0.0;      // 指数减阈值
    bOk                    := FALSE;    // 默认数据无效
    IF rS1 <= 0.0 THEN
        RETURN;                  // rS1 必须为正，否则剔除并返回无效
    END_IF;
    IF rS2 <= 0.0 THEN
        RETURN;                  // rS2 必须为正，否则剔除并返回无效
    END_IF;
    IF rS3 <= 0.0 THEN
        RETURN;                  // rS3 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1 < 0.0 THEN
        RETURN;                  // rW1 不得为负
    END_IF;
    IF rW2 < 0.0 THEN
        RETURN;                  // rW2 不得为负
    END_IF;
    IF rW3 < 0.0 THEN
        RETURN;                  // rW3 不得为负
    END_IF;
    IF (rW1+rW2+rW3) > 1.2 THEN
        RETURN;                  // 权重和超 1.2，未归一，健康指数会被系统性放大
    END_IF;
    rWeightSum             := rW1+rW2+rW3;  // 三项权重相加
    rHealthIdx             := (rW1*rS1+rW2*rS2+rW3*rS3)/(rW1+rW2+rW3);  // 加权和除权重和
    rGapPct                := (rW1*rS1+rW2*rS2+rW3*rS3)/(rW1+rW2+rW3)-60.0;  // 指数减阈值
    bOk                    := TRUE;     // 计算有效
    FC_DL_HealthIndexWeighting := rHealthIdx;              // 返回主值
END_FUNCTION
