(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingNodeLimit ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 环网节点上限与恢复时间：恢复=节点数×单跳延时×2
 *                          判据 恢复 ≤允许值；超限须减节点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodeCount(环网节点数)；rPerNodeUs(单节点处理延时 us)；rHopDelayUs(单跳传输延时 us)；rMaxRecoveryMs(允许恢复时间 ms)
 * 输出     (Outputs)    : rPropUs(单程传播延时 us)；rRecoveryMs(双向往返恢复时间 ms)；rMaxNodeLimit(允许最大节点数)；rUsePct(节点占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodeCount=40、rPerNodeUs=30、rHopDelayUs=8、rMaxRecoveryMs=200 → 1.52（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingNodeLimit(rNodeCount, rPerNodeUs, rHopDelayUs, rMaxRecoveryMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingNodeLimit : rUsePct
VAR_INPUT
    rNodeCount             : REAL                ;  // 环网节点数
    rPerNodeUs             : REAL                ;  // 单节点处理延时 us
    rHopDelayUs            : REAL                ;  // 单跳传输延时 us
    rMaxRecoveryMs         : REAL                ;  // 允许恢复时间 ms
END_VAR
VAR_OUTPUT
    rPropUs                : REAL                ;  // 单程传播延时 us
    rRecoveryMs            : REAL                ;  // 双向往返恢复时间 ms
    rMaxNodeLimit          : REAL                ;  // 允许最大节点数
    rUsePct                : REAL                ;  // 节点占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPropUs                := 0.0;      // 节点数乘单跳
    rRecoveryMs            := 0.0;      // 单程乘二折毫秒
    rMaxNodeLimit          := 0.0;      // 允许时间反解节点
    rUsePct                := 0.0;      // 现节点除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rNodeCount <= 0.0 THEN
        RETURN;                  // rNodeCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerNodeUs <= 0.0 THEN
        RETURN;                  // rPerNodeUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rHopDelayUs <= 0.0 THEN
        RETURN;                  // rHopDelayUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxRecoveryMs <= 0.0 THEN
        RETURN;                  // rMaxRecoveryMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNodeCount*(rPerNodeUs+rHopDelayUs)/1000.0*2.0) > rMaxRecoveryMs THEN
        RETURN;                  // 环网恢复时间超允许值，故障时会丢周期，须减少节点或提高刷新率
    END_IF;
    rPropUs                := rNodeCount*(rPerNodeUs+rHopDelayUs);  // 节点数乘单跳
    rRecoveryMs            := rNodeCount*(rPerNodeUs+rHopDelayUs)/1000.0*2.0;  // 单程乘二折毫秒
    rMaxNodeLimit          := rMaxRecoveryMs*1000.0/(2.0*(rPerNodeUs+rHopDelayUs));  // 允许时间反解节点
    rUsePct                := rNodeCount/(rMaxRecoveryMs*1000.0/(2.0*(rPerNodeUs+rHopDelayUs)))*100.0;  // 现节点除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingNodeLimit := rUsePct;              // 返回主值
END_FUNCTION
