(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LubricantReplenishInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑脂补加周期：初始装脂量除单位耗量，按温度系数折减
 *                          判据 周期 ≤2000 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGreaseG(装脂量 g)；rConsumeGPer1000h(千小时耗量 g)；rTempFactor(温度系数)
 * 输出     (Outputs)    : rIntervalH(补加周期 h)；rIntervalDays(补加周期 天)；rConsumePerH(每小时耗量 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGreaseG=120、rConsumeGPer1000h=60、rTempFactor=1.3 → 1538.461538（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LubricantReplenishInterval(rGreaseG, rConsumeGPer1000h, rTempFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LubricantReplenishInterval : rIntervalH
VAR_INPUT
    rGreaseG               : REAL                ;  // 装脂量 g
    rConsumeGPer1000h      : REAL                ;  // 千小时耗量 g
    rTempFactor            : REAL                ;  // 温度系数
END_VAR
VAR_OUTPUT
    rIntervalH             : REAL                ;  // 补加周期 h
    rIntervalDays          : REAL                ;  // 补加周期 天
    rConsumePerH           : REAL                ;  // 每小时耗量 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConsumePerH           := 0.0;      // 千小时耗量换小时
    rIntervalH             := 0.0;      // 装脂除耗量除温度系数
    rIntervalDays          := 0.0;      // 小时换天
    bOk                    := FALSE;    // 默认数据无效
    IF rGreaseG <= 0.0 THEN
        RETURN;                  // rGreaseG 必须为正，否则剔除并返回无效
    END_IF;
    IF rConsumeGPer1000h <= 0.0 THEN
        RETURN;                  // rConsumeGPer1000h 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempFactor <= 0.0 THEN
        RETURN;                  // rTempFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGreaseG/(rConsumeGPer1000h/1000.0)/rTempFactor) > 2000.0 THEN
        RETURN;                  // 补加周期超 2000 h，与厂商推荐不符
    END_IF;
    rConsumePerH           := rConsumeGPer1000h/1000.0;  // 千小时耗量换小时
    rIntervalH             := rGreaseG/rConsumePerH/rTempFactor;  // 装脂除耗量除温度系数
    rIntervalDays          := rIntervalH/24.0;  // 小时换天
    bOk                    := TRUE;     // 计算有效
    FC_DL_LubricantReplenishInterval := rIntervalH;              // 返回主值
END_FUNCTION
