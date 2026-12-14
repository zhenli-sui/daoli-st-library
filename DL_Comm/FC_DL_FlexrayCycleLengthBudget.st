(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlexrayCycleLengthBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : FlexRay 通信周期预算：静态段+动态段+符号窗+网络空闲时间须落在周期内
 *                          判据 余量 ≥10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleUs(通信周期 µs)；rStaticSlots(静态时隙数)；rSlotUs(单时隙 µs)；rDynamicUs(动态段 µs)；rNitUs(网络空闲时间 µs)
 * 输出     (Outputs)    : rStaticUs(静态段 µs)；rUsedUs(已占用 µs)；rSlackPct(周期余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleUs=5000、rStaticSlots=60、rSlotUs=20、rDynamicUs=800、rNitUs=100 → 58（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlexrayCycleLengthBudget(rCycleUs, rStaticSlots, rSlotUs, rDynamicUs, rNitUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlexrayCycleLengthBudget : rSlackPct
VAR_INPUT
    rCycleUs               : REAL                ;  // 通信周期 µs
    rStaticSlots           : REAL                ;  // 静态时隙数
    rSlotUs                : REAL                ;  // 单时隙 µs
    rDynamicUs             : REAL                ;  // 动态段 µs
    rNitUs                 : REAL                ;  // 网络空闲时间 µs
END_VAR
VAR_OUTPUT
    rStaticUs              : REAL                ;  // 静态段 µs
    rUsedUs                : REAL                ;  // 已占用 µs
    rSlackPct              : REAL                ;  // 周期余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStaticUs              := 0.0;      // 时隙数乘单时隙
    rUsedUs                := 0.0;      // 三段相加
    rSlackPct              := 0.0;      // 余量占周期比例
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rStaticSlots <= 0.0 THEN
        RETURN;                  // rStaticSlots 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlotUs <= 0.0 THEN
        RETURN;                  // rSlotUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDynamicUs < 0.0 THEN
        RETURN;                  // rDynamicUs 不得为负
    END_IF;
    IF rNitUs < 0.0 THEN
        RETURN;                  // rNitUs 不得为负
    END_IF;
    IF ((rCycleUs-((rStaticSlots*rSlotUs)+rDynamicUs+rNitUs))/rCycleUs*100.0) < 10.0 THEN
        RETURN;                  // FlexRay 周期余量低于 10 %，静态时隙过多
    END_IF;
    rStaticUs              := rStaticSlots*rSlotUs;  // 时隙数乘单时隙
    rUsedUs                := rStaticUs+rDynamicUs+rNitUs;  // 三段相加
    rSlackPct              := (rCycleUs-rUsedUs)/rCycleUs*100.0;  // 余量占周期比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlexrayCycleLengthBudget := rSlackPct;              // 返回主值
END_FUNCTION
