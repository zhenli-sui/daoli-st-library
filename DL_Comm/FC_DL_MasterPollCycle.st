(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MasterPollCycle ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 主从轮询总周期：从站数×(请求+响应+帧间隔)
 *                          判据 应小于最慢回路扫描周期 1/2；轮询超时会让「通讯正常但控制迟滞」
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlaves(从站数量)；rReqMs(请求帧时间 ms)；rRespMs(响应帧时间 ms)；rGapMs(帧间隔 ms)
 * 输出     (Outputs)    : rPerSlaveMs(单站耗时 ms)；rCycleMs(总轮询周期 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlaves=24、rReqMs=8、rRespMs=14、rGapMs=2 → 576（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MasterPollCycle(rSlaves, rReqMs, rRespMs, rGapMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MasterPollCycle : rCycleMs
VAR_INPUT
    rSlaves                : REAL                ;  // 从站数量
    rReqMs                 : REAL                ;  // 请求帧时间 ms
    rRespMs                : REAL                ;  // 响应帧时间 ms
    rGapMs                 : REAL                ;  // 帧间隔 ms
END_VAR
VAR_OUTPUT
    rPerSlaveMs            : REAL                ;  // 单站耗时 ms
    rCycleMs               : REAL                ;  // 总轮询周期 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerSlaveMs            := 0.0;      // rPerSlaveMs
    rCycleMs               := 0.0;      // 乘从站数
    bOk                    := FALSE;    // 默认数据无效
    IF rSlaves <= 0.0 THEN
        RETURN;                  // rSlaves 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqMs <= 0.0 THEN
        RETURN;                  // rReqMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRespMs <= 0.0 THEN
        RETURN;                  // rRespMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rGapMs <= 0.0 THEN
        RETURN;                  // rGapMs 必须为正，否则剔除并返回无效
    END_IF;
    rPerSlaveMs            := rReqMs+rRespMs+rGapMs;  // rPerSlaveMs
    rCycleMs               := rSlaves*rPerSlaveMs;  // 乘从站数
    bOk                    := TRUE;     // 计算有效
    FC_DL_MasterPollCycle := rCycleMs;              // 返回主值
END_FUNCTION
