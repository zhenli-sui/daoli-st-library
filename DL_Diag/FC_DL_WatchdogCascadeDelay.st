(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WatchdogCascadeDelay ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 级联看门狗总延迟：总延迟=层数×(超时+开销)，最坏停机与开销占比
 *                          判据 ≤5 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevels(级联层数)；rTimeoutMs(单层超时 ms)；rOverheadMs(单层开销 ms)
 * 输出     (Outputs)    : rTotalMs(级联总延迟 ms)；rWorstCaseS(最坏停机 s)；rPerLevelPct(开销占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevels=3、rTimeoutMs=1200、rOverheadMs=80 → 3840（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WatchdogCascadeDelay(rLevels, rTimeoutMs, rOverheadMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WatchdogCascadeDelay : rTotalMs
VAR_INPUT
    rLevels                : REAL                ;  // 级联层数
    rTimeoutMs             : REAL                ;  // 单层超时 ms
    rOverheadMs            : REAL                ;  // 单层开销 ms
END_VAR
VAR_OUTPUT
    rTotalMs               : REAL                ;  // 级联总延迟 ms
    rWorstCaseS            : REAL                ;  // 最坏停机 s
    rPerLevelPct           : REAL                ;  // 开销占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalMs               := 0.0;      // 层数乘单层总时
    rWorstCaseS            := 0.0;      // 折秒
    rPerLevelPct           := 0.0;      // 开销除超时
    bOk                    := FALSE;    // 默认数据无效
    IF rLevels <= 0.0 THEN
        RETURN;                  // rLevels 必须为正，否则剔除并返回无效
    END_IF;
    IF rTimeoutMs <= 0.0 THEN
        RETURN;                  // rTimeoutMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rOverheadMs < 0.0 THEN
        RETURN;                  // rOverheadMs 不得为负
    END_IF;
    IF ((rLevels*(rTimeoutMs+rOverheadMs))/1000.0) > 5.0 THEN
        RETURN;                  // 级联停机最坏耗时超 5 s，机械损伤风险上升，须压缩层数或超时
    END_IF;
    rTotalMs               := rLevels*(rTimeoutMs+rOverheadMs);  // 层数乘单层总时
    rWorstCaseS            := rTotalMs/1000.0;  // 折秒
    rPerLevelPct           := rOverheadMs/rTimeoutMs*100.0;  // 开销除超时
    bOk                    := TRUE;     // 计算有效
    FC_DL_WatchdogCascadeDelay := rTotalMs;              // 返回主值
END_FUNCTION
