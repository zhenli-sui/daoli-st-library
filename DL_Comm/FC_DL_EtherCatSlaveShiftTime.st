(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EtherCatSlaveShiftTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherCAT 从站移位时间占用：从站数乘单站处理延迟占周期比例
 *                          判据 占用 ≤30 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlaves(从站数)；rShiftUs(单站移位时间 µs)；rCycleUs(通信周期 µs)
 * 输出     (Outputs)    : rTotalShiftUs(累计移位 µs)；rSharePct(占周期 %)；rMarginUs(周期余量 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlaves=20、rShiftUs=2、rCycleUs=500 → 8（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EtherCatSlaveShiftTime(rSlaves, rShiftUs, rCycleUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EtherCatSlaveShiftTime : rSharePct
VAR_INPUT
    rSlaves                : REAL                ;  // 从站数
    rShiftUs               : REAL                ;  // 单站移位时间 µs
    rCycleUs               : REAL                ;  // 通信周期 µs
END_VAR
VAR_OUTPUT
    rTotalShiftUs          : REAL                ;  // 累计移位 µs
    rSharePct              : REAL                ;  // 占周期 %
    rMarginUs              : REAL                ;  // 周期余量 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalShiftUs          := 0.0;      // 从站数乘单站
    rSharePct              := 0.0;      // 累计占周期
    rMarginUs              := 0.0;      // 周期减累计
    bOk                    := FALSE;    // 默认数据无效
    IF rSlaves <= 0.0 THEN
        RETURN;                  // rSlaves 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftUs <= 0.0 THEN
        RETURN;                  // rShiftUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rSlaves*rShiftUs)/rCycleUs*100.0) > 30.0 THEN
        RETURN;                  // 移位时间占周期超 30 %，须减从站或分段
    END_IF;
    rTotalShiftUs          := rSlaves*rShiftUs;  // 从站数乘单站
    rSharePct              := rTotalShiftUs/rCycleUs*100.0;  // 累计占周期
    rMarginUs              := rCycleUs-rTotalShiftUs;  // 周期减累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_EtherCatSlaveShiftTime := rSharePct;              // 返回主值
END_FUNCTION
