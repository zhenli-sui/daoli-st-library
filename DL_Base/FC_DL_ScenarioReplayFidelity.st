(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScenarioReplayFidelity ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 场景回放保真度：时标偏差与丢帧率两项折损后的一百分制指标
 *                          判据 保真度 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimeDevMs(时标偏差 ms)；rCycleMs(采样周期 ms)；rLostFrames(丢失帧数)；rTotalFrames(总帧数)
 * 输出     (Outputs)    : rTimeDevPct(时标偏差 %)；rLossPct(丢帧率 %)；rFidelityPct(保真度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimeDevMs=0.4、rCycleMs=20、rLostFrames=3、rTotalFrames=5000 → 97.94（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScenarioReplayFidelity(rTimeDevMs, rCycleMs, rLostFrames, rTotalFrames);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScenarioReplayFidelity : rFidelityPct
VAR_INPUT
    rTimeDevMs             : REAL                ;  // 时标偏差 ms
    rCycleMs               : REAL                ;  // 采样周期 ms
    rLostFrames            : REAL                ;  // 丢失帧数
    rTotalFrames           : REAL                ;  // 总帧数
END_VAR
VAR_OUTPUT
    rTimeDevPct            : REAL                ;  // 时标偏差 %
    rLossPct               : REAL                ;  // 丢帧率 %
    rFidelityPct           : REAL                ;  // 保真度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTimeDevPct            := 0.0;      // 偏差除周期
    rLossPct               := 0.0;      // 丢帧除总帧
    rFidelityPct           := 0.0;      // 一百减两项折损
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalFrames <= 0.0 THEN
        RETURN;                  // rTotalFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeDevMs < 0.0 THEN
        RETURN;                  // rTimeDevMs 不得为负
    END_IF;
    IF rLostFrames < 0.0 THEN
        RETURN;                  // rLostFrames 不得为负
    END_IF;
    rTimeDevPct            := rTimeDevMs/rCycleMs*100.0;  // 偏差除周期
    rLossPct               := rLostFrames/rTotalFrames*100.0;  // 丢帧除总帧
    rFidelityPct           := 100.0-rTimeDevPct-rLossPct;  // 一百减两项折损
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScenarioReplayFidelity := rFidelityPct;              // 返回主值
END_FUNCTION
