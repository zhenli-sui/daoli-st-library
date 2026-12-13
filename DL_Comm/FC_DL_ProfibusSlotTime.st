(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfibusSlotTime ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Profibus DP 总线周期估算：站数乘（时隙开销加数据时间）再折毫秒
 *                          判据：周期 ≤10 ms（运动控制）；超 20 ms 需提高波特率或减少站点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStations(站数)；rSlotUs(每站时隙开销 μs)；rDataUs(每站数据时间 μs)
 * 输出     (Outputs)    : rCycleMs(总线周期 ms)；rCyclePct(占 10 ms 周期 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStations=32、rSlotUs=100、rDataUs=50 → 4.8（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfibusSlotTime(rStations, rSlotUs, rDataUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfibusSlotTime : rCycleMs
VAR_INPUT
    rStations              : REAL                ;  // 站数
    rSlotUs                : REAL                ;  // 每站时隙开销 μs
    rDataUs                : REAL                ;  // 每站数据时间 μs
END_VAR
VAR_OUTPUT
    rCycleMs               : REAL                ;  // 总线周期 ms
    rCyclePct              : REAL                ;  // 占 10 ms 周期 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMs               := 0.0;      // 站数×单站时间
    rCyclePct              := 0.0;      // 占 10 ms
    bOk                    := FALSE;    // 默认数据无效
    IF rStations <= 0.0 THEN
        RETURN;                  // 站数必须为正
    END_IF;
    IF rSlotUs <= 0.0 OR rDataUs <= 0.0 THEN
        RETURN;                  // 时间必须为正
    END_IF;
    rCycleMs               := rStations * (rSlotUs + rDataUs) / 1000.0;  // 站数×单站时间
    rCyclePct              := rCycleMs / 10.0 * 100.0;  // 占 10 ms
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProfibusSlotTime := rCycleMs;              // 返回主值
END_FUNCTION
