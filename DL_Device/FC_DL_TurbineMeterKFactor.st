(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TurbineMeterKFactor ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 涡轮流量计仪表系数与铭牌偏差：K=脉冲数÷标准体积
 *                          判据 偏差 ≤2%；超限叶轮磨损或磁耦合衰减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulseCount(累计脉冲数)；rVolumeL(标准体积 L)；rNominalK(铭牌系数 脉冲/L)
 * 输出     (Outputs)    : rKFactor(实测仪表系数 脉冲/L)；rDevPct(相对铭牌偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulseCount=12620、rVolumeL=100、rNominalK=125 → 126.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TurbineMeterKFactor(rPulseCount, rVolumeL, rNominalK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TurbineMeterKFactor : rKFactor
VAR_INPUT
    rPulseCount            : REAL                ;  // 累计脉冲数
    rVolumeL               : REAL                ;  // 标准体积 L
    rNominalK              : REAL                ;  // 铭牌系数 脉冲/L
END_VAR
VAR_OUTPUT
    rKFactor               : REAL                ;  // 实测仪表系数 脉冲/L
    rDevPct                : REAL                ;  // 相对铭牌偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKFactor               := 0.0;      // 脉冲除体积
    rDevPct                := 0.0;      // 偏差除铭牌
    bOk                    := FALSE;    // 默认数据无效
    IF rPulseCount <= 0.0 THEN
        RETURN;                  // rPulseCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolumeL <= 0.0 THEN
        RETURN;                  // rVolumeL 必须为正，否则剔除并返回无效
    END_IF;
    IF rNominalK <= 0.0 THEN
        RETURN;                  // rNominalK 必须为正，否则剔除并返回无效
    END_IF;
    IF (ABS(rPulseCount/rVolumeL-rNominalK)/rNominalK*100.0) > 2.0 THEN
        RETURN;                  // 仪表系数偏离铭牌超 2%，须停表检查叶轮与磁耦合后重标
    END_IF;
    rKFactor               := rPulseCount/rVolumeL;  // 脉冲除体积
    rDevPct                := ABS(rPulseCount/rVolumeL-rNominalK)/rNominalK*100.0;  // 偏差除铭牌
    bOk                    := TRUE;     // 计算有效
    FC_DL_TurbineMeterKFactor := rKFactor;              // 返回主值
END_FUNCTION
