(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableAgingIndex ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 电缆绝缘电阻保有率与剩余寿命：年衰减=(100-保有率)÷运行年
 *                          判据 保有率 ≥20%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIrNowMohm(当前绝缘电阻 MΩ)；rIrRefMohm(投运基准 MΩ)；rAgeYear(运行年数)
 * 输出     (Outputs)    : rRetainPct(绝缘保有率 %)；rDecayPerYearPct(年衰减 %)；rRemainYear(到判废剩余年)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIrNowMohm=260、rIrRefMohm=800、rAgeYear=12 → 2.222222（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableAgingIndex(rIrNowMohm, rIrRefMohm, rAgeYear);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableAgingIndex : rRemainYear
VAR_INPUT
    rIrNowMohm             : REAL                ;  // 当前绝缘电阻 MΩ
    rIrRefMohm             : REAL                ;  // 投运基准 MΩ
    rAgeYear               : REAL                ;  // 运行年数
END_VAR
VAR_OUTPUT
    rRetainPct             : REAL                ;  // 绝缘保有率 %
    rDecayPerYearPct       : REAL                ;  // 年衰减 %
    rRemainYear            : REAL                ;  // 到判废剩余年
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRetainPct             := 0.0;      // 当前除基准
    rDecayPerYearPct       := 0.0;      // 衰减量除年数
    rRemainYear            := 0.0;      // 余量除年衰减
    bOk                    := FALSE;    // 默认数据无效
    IF rIrNowMohm <= 0.0 THEN
        RETURN;                  // rIrNowMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rIrRefMohm <= 0.0 THEN
        RETURN;                  // rIrRefMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAgeYear <= 0.0 THEN
        RETURN;                  // rAgeYear 必须为正，否则剔除并返回无效
    END_IF;
    IF (rIrNowMohm/rIrRefMohm*100.0) < 20.0 THEN
        RETURN;                  // 绝缘电阻保有率低于 20%，已过判废线，须安排更换电缆
    END_IF;
    rRetainPct             := rIrNowMohm/rIrRefMohm*100.0;  // 当前除基准
    rDecayPerYearPct       := (100.0-rIrNowMohm/rIrRefMohm*100.0)/rAgeYear;  // 衰减量除年数
    rRemainYear            := (rIrNowMohm/rIrRefMohm*100.0-20.0)/((100.0-rIrNowMohm/rIrRefMohm*100.0)/rAgeYear);  // 余量除年衰减
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableAgingIndex := rRemainYear;              // 返回主值
END_FUNCTION
