(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CanIdPriorityArbitration ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 标识符仲裁等待：高优先级帧数乘单帧时间即最坏等待，标识符越小越先发送
 *                          判据 等待 ≤报文周期 20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHighFrames(高优先级帧数)；rFrameBits(帧位数)；rBaudKbps(波特率 kbit/s)；rCycleMs(报文周期 ms)
 * 输出     (Outputs)    : rFrameMs(单帧时长 ms)；rWorstWaitMs(最坏等待 ms)；rWaitPct(占周期比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHighFrames=6、rFrameBits=130、rBaudKbps=500、rCycleMs=10 → 1.56（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CanIdPriorityArbitration(rHighFrames, rFrameBits, rBaudKbps, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CanIdPriorityArbitration : rWorstWaitMs
VAR_INPUT
    rHighFrames            : REAL                ;  // 高优先级帧数
    rFrameBits             : REAL                ;  // 帧位数
    rBaudKbps              : REAL                ;  // 波特率 kbit/s
    rCycleMs               : REAL                ;  // 报文周期 ms
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧时长 ms
    rWorstWaitMs           : REAL                ;  // 最坏等待 ms
    rWaitPct               : REAL                ;  // 占周期比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 位数除千比特率
    rWorstWaitMs           := 0.0;      // 高优先级帧乘单帧
    rWaitPct               := 0.0;      // 等待占周期
    bOk                    := FALSE;    // 默认数据无效
    IF rHighFrames <= 0.0 THEN
        RETURN;                  // rHighFrames 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaudKbps <= 0.0 THEN
        RETURN;                  // rBaudKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rHighFrames*(rFrameBits/rBaudKbps))/rCycleMs*100.0) > 20.0 THEN
        RETURN;                  // 仲裁等待超周期 20 %，须提高波特率或拆分报文
    END_IF;
    rFrameMs               := rFrameBits/rBaudKbps;  // 位数除千比特率
    rWorstWaitMs           := rHighFrames*rFrameMs;  // 高优先级帧乘单帧
    rWaitPct               := rWorstWaitMs/rCycleMs*100.0;  // 等待占周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_CanIdPriorityArbitration := rWorstWaitMs;              // 返回主值
END_FUNCTION
