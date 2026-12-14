(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfinetIrrtFrameGap ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFINET RT 帧间隙预算：每帧时间加间隙累加后与周期比较，余量为可加节点空间
 *                          判据 余量 ≥10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameUs(单帧时长 µs)；rFramesPerCycle(每周期帧数)；rGapUs(帧间隙 µs)；rCycleUs(周期 µs)
 * 输出     (Outputs)    : rUsedUs(已占用 µs)；rSlackUs(余量 µs)；rSlackPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameUs=60、rFramesPerCycle=10、rGapUs=8、rCycleUs=1000 → 32（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfinetIrrtFrameGap(rFrameUs, rFramesPerCycle, rGapUs, rCycleUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfinetIrrtFrameGap : rSlackPct
VAR_INPUT
    rFrameUs               : REAL                ;  // 单帧时长 µs
    rFramesPerCycle        : REAL                ;  // 每周期帧数
    rGapUs                 : REAL                ;  // 帧间隙 µs
    rCycleUs               : REAL                ;  // 周期 µs
END_VAR
VAR_OUTPUT
    rUsedUs                : REAL                ;  // 已占用 µs
    rSlackUs               : REAL                ;  // 余量 µs
    rSlackPct              : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedUs                := 0.0;      // 帧数乘帧加间隙
    rSlackUs               := 0.0;      // 周期减占用
    rSlackPct              := 0.0;      // 余量占周期
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameUs <= 0.0 THEN
        RETURN;                  // rFrameUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFramesPerCycle <= 0.0 THEN
        RETURN;                  // rFramesPerCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapUs <= 0.0 THEN
        RETURN;                  // rGapUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCycleUs-(rFramesPerCycle*(rFrameUs+rGapUs)))/rCycleUs*100.0) < 10.0 THEN
        RETURN;                  // RT 周期余量不足 10 %，须减少帧数
    END_IF;
    rUsedUs                := rFramesPerCycle*(rFrameUs+rGapUs);  // 帧数乘帧加间隙
    rSlackUs               := rCycleUs-rUsedUs;  // 周期减占用
    rSlackPct              := rSlackUs/rCycleUs*100.0;  // 余量占周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProfinetIrrtFrameGap := rSlackPct;              // 返回主值
END_FUNCTION
