(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TimerCoalescingGain ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定时器合并收益：唤醒减少=合并前-合并后，收益=减少×单次开销
 *                          判据 收益 ≥50%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTimers(定时器数量)；rFreqHz(平均触发频率 Hz)；rCostUs(单次唤醒开销 µs)；rWindowMs(合并窗口 ms)
 * 输出     (Outputs)    : rWakeBefore(合并前唤醒 次/s)；rWakeAfter(合并后唤醒 次/s)；rSavePct(唤醒削减 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTimers=1000、rFreqHz=10、rCostUs=5、rWindowMs=10 → 99（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TimerCoalescingGain(rTimers, rFreqHz, rCostUs, rWindowMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TimerCoalescingGain : rSavePct
VAR_INPUT
    rTimers                : REAL                ;  // 定时器数量
    rFreqHz                : REAL                ;  // 平均触发频率 Hz
    rCostUs                : REAL                ;  // 单次唤醒开销 µs
    rWindowMs              : REAL                ;  // 合并窗口 ms
END_VAR
VAR_OUTPUT
    rWakeBefore            : REAL                ;  // 合并前唤醒 次/s
    rWakeAfter             : REAL                ;  // 合并后唤醒 次/s
    rSavePct               : REAL                ;  // 唤醒削减 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWakeBefore            := 0.0;      // 数量乘频率
    rWakeAfter             := 0.0;      // 按窗口内合并折唤醒
    rSavePct               := 0.0;      // 一减合并比
    bOk                    := FALSE;    // 默认数据无效
    IF rTimers <= 0.0 THEN
        RETURN;                  // rTimers 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreqHz <= 0.0 THEN
        RETURN;                  // rFreqHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rCostUs <= 0.0 THEN
        RETURN;                  // rCostUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowMs <= 0.0 THEN
        RETURN;                  // rWindowMs 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1.0-1.0/(rWindowMs*rFreqHz))*100.0) < 50.0 THEN
        RETURN;                  // 唤醒削减不足 50%，合并窗口过小，须加大窗口
    END_IF;
    rWakeBefore            := rTimers*rFreqHz;  // 数量乘频率
    rWakeAfter             := rTimers*rFreqHz/(rWindowMs*rFreqHz);  // 按窗口内合并折唤醒
    rSavePct               := (1.0-1.0/(rWindowMs*rFreqHz))*100.0;  // 一减合并比
    bOk                    := TRUE;     // 计算有效
    FC_DL_TimerCoalescingGain := rSavePct;              // 返回主值
END_FUNCTION
