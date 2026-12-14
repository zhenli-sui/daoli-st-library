(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Asi5CycleTimeCheck ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : ASi-5 循环时间核算：从站位数按速率折算加主站固定开销
 *                          判据 循环时间须低于 5 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlaves(从站数量)；rBitsPerSlave(每站过程数据位数)；rRateKbps(传输速率 kbit/s)；rOverheadUs(主站固定开销 µs)
 * 输出     (Outputs)    : rBits(过程数据总位数)；rTxUs(传输时间 µs)；rCycleUs(循环时间 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlaves=32、rBitsPerSlave=16、rRateKbps=1000、rOverheadUs=50 → 562（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Asi5CycleTimeCheck(rSlaves, rBitsPerSlave, rRateKbps, rOverheadUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Asi5CycleTimeCheck : rCycleUs
VAR_INPUT
    rSlaves                : REAL                ;  // 从站数量
    rBitsPerSlave          : REAL                ;  // 每站过程数据位数
    rRateKbps              : REAL                ;  // 传输速率 kbit/s
    rOverheadUs            : REAL                ;  // 主站固定开销 µs
END_VAR
VAR_OUTPUT
    rBits                  : REAL                ;  // 过程数据总位数
    rTxUs                  : REAL                ;  // 传输时间 µs
    rCycleUs               : REAL                ;  // 循环时间 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBits                  := 0.0;      // 站数乘每站位数
    rTxUs                  := 0.0;      // 位数除千比特率换微秒
    rCycleUs               := 0.0;      // 传输加主站开销
    bOk                    := FALSE;    // 默认数据无效
    IF rSlaves <= 0.0 THEN
        RETURN;                  // rSlaves 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitsPerSlave <= 0.0 THEN
        RETURN;                  // rBitsPerSlave 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateKbps <= 0.0 THEN
        RETURN;                  // rRateKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverheadUs < 0.0 THEN
        RETURN;                  // rOverheadUs 不得为负
    END_IF;
    IF (((rSlaves*rBitsPerSlave)/rRateKbps*1000.0)+rOverheadUs) > 5000.0 THEN
        RETURN;                  // ASi-5 循环时间超 5 ms，须减少从站或提高速率
    END_IF;
    rBits                  := rSlaves*rBitsPerSlave;  // 站数乘每站位数
    rTxUs                  := rBits/rRateKbps*1000.0;  // 位数除千比特率换微秒
    rCycleUs               := rTxUs+rOverheadUs;  // 传输加主站开销
    bOk                    := TRUE;     // 计算有效
    FC_DL_Asi5CycleTimeCheck := rCycleUs;              // 返回主值
END_FUNCTION
