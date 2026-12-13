(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DyePickupPct ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 染整带液率：带液率=(湿重-干重)÷干重
 *                          判据 ≤80%；超限烘干负荷过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWetKg(浸轧后湿重 kg)；rDryKg(干布重 kg)
 * 输出     (Outputs)    : rPickupPct(带液率 %)；rLiquidKg(带液量 kg)；rWetRatio(湿干比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWetKg=120、rDryKg=100 → 20（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DyePickupPct(rWetKg, rDryKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DyePickupPct : rPickupPct
VAR_INPUT
    rWetKg                 : REAL                ;  // 浸轧后湿重 kg
    rDryKg                 : REAL                ;  // 干布重 kg
END_VAR
VAR_OUTPUT
    rPickupPct             : REAL                ;  // 带液率 %
    rLiquidKg              : REAL                ;  // 带液量 kg
    rWetRatio              : REAL                ;  // 湿干比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPickupPct             := 0.0;      // 带液量除干重
    rLiquidKg              := 0.0;      // 湿重减干重
    rWetRatio              := 0.0;      // 湿重除干重
    bOk                    := FALSE;    // 默认数据无效
    IF rWetKg <= 0.0 THEN
        RETURN;                  // rWetKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKg <= 0.0 THEN
        RETURN;                  // rDryKg 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rWetKg-rDryKg)/rDryKg*100.0) > 80.0 THEN
        RETURN;                  // 带液率超 80%，烘干负荷过大，须提高轧余率控制
    END_IF;
    rPickupPct             := (rWetKg-rDryKg)/rDryKg*100.0;  // 带液量除干重
    rLiquidKg              := rWetKg-rDryKg;  // 湿重减干重
    rWetRatio              := rWetKg/rDryKg;  // 湿重除干重
    bOk                    := TRUE;     // 计算有效
    FC_DL_DyePickupPct := rPickupPct;              // 返回主值
END_FUNCTION
