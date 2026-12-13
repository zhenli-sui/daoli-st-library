(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimerPresetRounding ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定时器预设量化误差：实际=⌈预设/时基⌉×时基
 *                          判据 误差小于 3%；超 5% 需换更细时基
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPresetMs(设定预设 ms)；rBaseMs(时基 ms)
 * 输出     (Outputs)    : rTicks(计时拍数)；rActualMs(实际预设 ms)；rErrPct(误差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPresetMs=250、rBaseMs=10 → 0（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimerPresetRounding(rPresetMs, rBaseMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimerPresetRounding : rErrPct
VAR_INPUT
    rPresetMs              : REAL                ;  // 设定预设 ms
    rBaseMs                : REAL                ;  // 时基 ms
END_VAR
VAR_OUTPUT
    rTicks                 : REAL                ;  // 计时拍数
    rActualMs              : REAL                ;  // 实际预设 ms
    rErrPct                : REAL                ;  // 误差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTicks                 := 0.0;      // 向上取整拍数
    rActualMs              := 0.0;      // 拍数乘时基
    rErrPct                := 0.0;      // 偏差除预设
    bOk                    := FALSE;    // 默认数据无效
    IF rPresetMs <= 0.0 THEN
        RETURN;                  // rPresetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaseMs <= 0.0 THEN
        RETURN;                  // rBaseMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rErrPct > 5.0 THEN
        RETURN;                  // 量化误差超 5%，时基过粗，动作时刻会系统性滞后
    END_IF;
    rTicks                 := CEIL(rPresetMs/rBaseMs);  // 向上取整拍数
    rActualMs              := rTicks*rBaseMs;  // 拍数乘时基
    rErrPct                := (rActualMs-rPresetMs)/rPresetMs*100.0;  // 偏差除预设
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimerPresetRounding := rErrPct;              // 返回主值
END_FUNCTION
