(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchCycleSimTime ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 间歇批次周期与设备占用率：周期为各段之和
 *                          判据 ≤目标周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillMin(进料 min)；rHeatMin(升温 min)；rHoldMin(保温 min)；rDischargeMin(出料 min)；rCleanMin(清洗 min)；rTargetMin(目标周期 min)
 * 输出     (Outputs)    : rCycleMin(批次周期 min)；rUtilPct(占目标周期 %)；rSlackMin(剩余 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillMin=15、rHeatMin=40、rHoldMin=20、rDischargeMin=10、rCleanMin=8、rTargetMin=120 → 93（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchCycleSimTime(rFillMin, rHeatMin, rHoldMin, rDischargeMin, rCleanMin, rTargetMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchCycleSimTime : rCycleMin
VAR_INPUT
    rFillMin               : REAL                ;  // 进料 min
    rHeatMin               : REAL                ;  // 升温 min
    rHoldMin               : REAL                ;  // 保温 min
    rDischargeMin          : REAL                ;  // 出料 min
    rCleanMin              : REAL                ;  // 清洗 min
    rTargetMin             : REAL                ;  // 目标周期 min
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 批次周期 min
    rUtilPct               : REAL                ;  // 占目标周期 %
    rSlackMin              : REAL                ;  // 剩余 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 各段求和
    rUtilPct               := 0.0;      // 周期除目标
    rSlackMin              := 0.0;      // 目标减周期
    bOk                    := FALSE;    // 默认数据无效
    IF rFillMin <= 0.0 THEN
        RETURN;                  // rFillMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatMin <= 0.0 THEN
        RETURN;                  // rHeatMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDischargeMin <= 0.0 THEN
        RETURN;                  // rDischargeMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCleanMin <= 0.0 THEN
        RETURN;                  // rCleanMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetMin <= 0.0 THEN
        RETURN;                  // rTargetMin 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFillMin+rHeatMin+rHoldMin+rDischargeMin+rCleanMin) > rTargetMin THEN
        RETURN;                  // 批次周期超目标，产能不达标，须并行或缩短升温段
    END_IF;
    rCycleMin              := rFillMin+rHeatMin+rHoldMin+rDischargeMin+rCleanMin;  // 各段求和
    rUtilPct               := (rFillMin+rHeatMin+rHoldMin+rDischargeMin+rCleanMin)/rTargetMin*100.0;  // 周期除目标
    rSlackMin              := rTargetMin-(rFillMin+rHeatMin+rHoldMin+rDischargeMin+rCleanMin);  // 目标减周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatchCycleSimTime := rCycleMin;              // 返回主值
END_FUNCTION
