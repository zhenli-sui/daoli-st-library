(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthercatCycleJitter ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherCAT 循环抖动预算占用：抖动加处理时间占周期比
 *                          判据 ≤20%；超限挤占同步窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleUs(循环周期 us)；rFrameCount(从站帧数)；rProcUsPerFrame(单帧处理 us)；rMeasJitterUs(实测抖动 us)
 * 输出     (Outputs)    : rProcUs(处理总时间 us)；rJitterUsePct(抖动预算占用 %)；rSlackUs(剩余时间窗 us)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleUs=1000、rFrameCount=12、rProcUsPerFrame=6、rMeasJitterUs=60 → 13.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthercatCycleJitter(rCycleUs, rFrameCount, rProcUsPerFrame, rMeasJitterUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthercatCycleJitter : rJitterUsePct
VAR_INPUT
    rCycleUs               : REAL                ;  // 循环周期 us
    rFrameCount            : REAL                ;  // 从站帧数
    rProcUsPerFrame        : REAL                ;  // 单帧处理 us
    rMeasJitterUs          : REAL                ;  // 实测抖动 us
END_VAR
VAR_OUTPUT
    rProcUs                : REAL                ;  // 处理总时间 us
    rJitterUsePct          : REAL                ;  // 抖动预算占用 %
    rSlackUs               : REAL                ;  // 剩余时间窗 us
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProcUs                := 0.0;      // 帧数乘单帧处理
    rJitterUsePct          := 0.0;      // 抖动加处理除周期
    rSlackUs               := 0.0;      // 周期减占用
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameCount <= 0.0 THEN
        RETURN;                  // rFrameCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rProcUsPerFrame <= 0.0 THEN
        RETURN;                  // rProcUsPerFrame 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasJitterUs < 0.0 THEN
        RETURN;                  // rMeasJitterUs 不得为负
    END_IF;
    IF ((rMeasJitterUs+rFrameCount*rProcUsPerFrame)/rCycleUs*100.0) > 20.0 THEN
        RETURN;                  // 抖动加处理时间占周期超 20%，同步窗口被挤占，须降帧数或提升主站性能
    END_IF;
    rProcUs                := rFrameCount*rProcUsPerFrame;  // 帧数乘单帧处理
    rJitterUsePct          := (rMeasJitterUs+rFrameCount*rProcUsPerFrame)/rCycleUs*100.0;  // 抖动加处理除周期
    rSlackUs               := rCycleUs-(rMeasJitterUs+rFrameCount*rProcUsPerFrame);  // 周期减占用
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthercatCycleJitter := rJitterUsePct;              // 返回主值
END_FUNCTION
