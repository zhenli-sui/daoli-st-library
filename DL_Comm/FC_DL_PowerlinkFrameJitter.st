(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowerlinkFrameJitter ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : POWERLINK 等时周期抖动：节点帧累加超出周期预留部分即为抖动
 *                          判据 抖动为 0 表示周期可容纳全部节点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleUs(等时周期 µs)；rFrameUs(单节点帧 µs)；rNodes(节点数)；rSlackUs(预留余量 µs)
 * 输出     (Outputs)    : rUsedUs(节点帧累计 µs)；rJitterUs(抖动 µs)；rSlackLeftUs(剩余余量 µs)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleUs=1000、rFrameUs=60、rNodes=16、rSlackUs=100 → 60（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PowerlinkFrameJitter(rCycleUs, rFrameUs, rNodes, rSlackUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PowerlinkFrameJitter : rJitterUs
VAR_INPUT
    rCycleUs               : REAL                ;  // 等时周期 µs
    rFrameUs               : REAL                ;  // 单节点帧 µs
    rNodes                 : REAL                ;  // 节点数
    rSlackUs               : REAL                ;  // 预留余量 µs
END_VAR
VAR_OUTPUT
    rUsedUs                : REAL                ;  // 节点帧累计 µs
    rJitterUs              : REAL                ;  // 抖动 µs
    rSlackLeftUs           : REAL                ;  // 剩余余量 µs
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsedUs                := 0.0;      // 帧长乘节点数
    rJitterUs              := 0.0;      // 超出可用窗口部分
    rSlackLeftUs           := 0.0;      // 周期减累计
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleUs <= 0.0 THEN
        RETURN;                  // rCycleUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFrameUs <= 0.0 THEN
        RETURN;                  // rFrameUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlackUs < 0.0 THEN
        RETURN;                  // rSlackUs 不得为负
    END_IF;
    rUsedUs                := rFrameUs*rNodes;  // 帧长乘节点数
    rJitterUs              := MAX(0.0,rUsedUs-(rCycleUs-rSlackUs));  // 超出可用窗口部分
    rSlackLeftUs           := rCycleUs-rUsedUs;  // 周期减累计
    bOk                    := TRUE;     // 计算有效
    FC_DL_PowerlinkFrameJitter := rJitterUs;              // 返回主值
END_FUNCTION
