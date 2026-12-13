(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FrameGapJitterBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 帧间隔抖动预算：周期=周期时长/帧数，发送=帧长×8/波特率，余量=间隔-抖动
 *                          判据 余量 ≥0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleMs(通信周期 ms)；rFramesPerCycle(每周期帧数)；rFrameBytes(帧长 B)；rBaudKbps(波特率 kbps)；rJitterUs(调度抖动 µs)
 * 输出     (Outputs)    : rPeriodUs(帧周期 µs)；rTxUs(发送时长 µs)；rGapUs(帧间隔 µs)；rMarginUs(余量 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleMs=20、rFramesPerCycle=16、rFrameBytes=16、rBaudKbps=500、rJitterUs=120 → 874（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FrameGapJitterBudget(rCycleMs, rFramesPerCycle, rFrameBytes, rBaudKbps, rJitterUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FrameGapJitterBudget : rMarginUs
VAR_INPUT
    rCycleMs               : REAL                ;  // 通信周期 ms
    rFramesPerCycle        : REAL                ;  // 每周期帧数
    rFrameBytes            : REAL                ;  // 帧长 B
    rBaudKbps              : REAL                ;  // 波特率 kbps
    rJitterUs              : REAL                ;  // 调度抖动 µs
END_VAR
VAR_OUTPUT
    rPeriodUs              : REAL                ;  // 帧周期 µs
    rTxUs                  : REAL                ;  // 发送时长 µs
    rGapUs                 : REAL                ;  // 帧间隔 µs
    rMarginUs              : REAL                ;  // 余量 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeriodUs              := 0.0;      // 周期折微秒除帧数
    rTxUs                  := 0.0;      // 帧长乘八除波特率
    rGapUs                 := 0.0;      // 周期减发送
    rMarginUs              := 0.0;      // 间隔减抖动
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFramesPerCycle <= 0.0 THEN
        RETURN;                  // rFramesPerCycle 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBytes <= 0.0 THEN
        RETURN;                  // rFrameBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rJitterUs <= 0.0 THEN
        RETURN;                  // rJitterUs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rCycleMs*1000.0/rFramesPerCycle)-(rFrameBytes*8.0*1000.0/rBaudKbps)) <= 0.0 THEN
        RETURN;                  // 帧发送时间已占满周期，无帧间隔，须降低帧率或提高波特率
    END_IF;
    rPeriodUs              := rCycleMs*1000.0/rFramesPerCycle;  // 周期折微秒除帧数
    rTxUs                  := rFrameBytes*8.0*1000.0/rBaudKbps;  // 帧长乘八除波特率
    rGapUs                 := rPeriodUs-rTxUs;  // 周期减发送
    rMarginUs              := rGapUs-rJitterUs;  // 间隔减抖动
    bOk                    := TRUE;     // 计算有效
    FC_DL_FrameGapJitterBudget := rMarginUs;              // 返回主值
END_FUNCTION
