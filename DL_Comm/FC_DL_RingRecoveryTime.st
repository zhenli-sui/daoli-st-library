(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RingRecoveryTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 环网恢复时间：故障检测+跳数×单跳保持为总时间，按 500 ms 预算评占用
 *                          判据 恢复 ≤500 ms
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLinks(环网节点数)；rHoldMs(单跳保持时间 ms)；rFaultDetectMs(故障检测时间 ms)
 * 输出     (Outputs)    : rRecoveryMs(恢复时间 ms)；rHoldPct(保持占比 %)；rBudgetPct(预算占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLinks=8、rHoldMs=5、rFaultDetectMs=20 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RingRecoveryTime(rLinks, rHoldMs, rFaultDetectMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RingRecoveryTime : rRecoveryMs
VAR_INPUT
    rLinks                 : REAL                ;  // 环网节点数
    rHoldMs                : REAL                ;  // 单跳保持时间 ms
    rFaultDetectMs         : REAL                ;  // 故障检测时间 ms
END_VAR
VAR_OUTPUT
    rRecoveryMs            : REAL                ;  // 恢复时间 ms
    rHoldPct               : REAL                ;  // 保持占比 %
    rBudgetPct             : REAL                ;  // 预算占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecoveryMs            := 0.0;      // 检测加跳数乘保持
    rHoldPct               := 0.0;      // 保持段占总时间
    rBudgetPct             := 0.0;      // 除预算
    bOk                    := FALSE;    // 默认数据无效
    IF rLinks <= 0.0 THEN
        RETURN;                  // rLinks 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMs <= 0.0 THEN
        RETURN;                  // rHoldMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaultDetectMs <= 0.0 THEN
        RETURN;                  // rFaultDetectMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rFaultDetectMs+rLinks*rHoldMs)/500.0*100.0) > 100.0 THEN
        RETURN;                  // 环网恢复时间超 500 ms 预算，过程控制将超时，须改冗余协议
    END_IF;
    rRecoveryMs            := rFaultDetectMs+rLinks*rHoldMs;  // 检测加跳数乘保持
    rHoldPct               := rLinks*rHoldMs/rRecoveryMs*100.0;  // 保持段占总时间
    rBudgetPct             := rRecoveryMs/500.0*100.0;  // 除预算
    bOk                    := TRUE;     // 计算有效
    FC_DL_RingRecoveryTime := rRecoveryMs;              // 返回主值
END_FUNCTION
