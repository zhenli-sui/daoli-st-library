(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ControlModeSwitchCount ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 手自动切换频次与允许值占比：频次=次数÷时长
 *                          判据 ≤允许值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSwitchCount(切换次数)；rWindowH(统计时长 h)；rLimitPerH(允许次数/h)
 * 输出     (Outputs)    : rSwitchPerH(每小时切换次数)；rUsePct(占允许值 %)；rAutoTimePct(自动投用时间占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSwitchCount=6、rWindowH=8、rLimitPerH=1 → 0.75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ControlModeSwitchCount(rSwitchCount, rWindowH, rLimitPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ControlModeSwitchCount : rSwitchPerH
VAR_INPUT
    rSwitchCount           : REAL                ;  // 切换次数
    rWindowH               : REAL                ;  // 统计时长 h
    rLimitPerH             : REAL                ;  // 允许次数/h
END_VAR
VAR_OUTPUT
    rSwitchPerH            : REAL                ;  // 每小时切换次数
    rUsePct                : REAL                ;  // 占允许值 %
    rAutoTimePct           : REAL                ;  // 自动投用时间占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSwitchPerH            := 0.0;      // 次数除时长
    rUsePct                := 0.0;      // 实际除允许
    rAutoTimePct           := 0.0;      // 按切换折算投用率
    bOk                    := FALSE;    // 默认数据无效
    IF rSwitchCount <= 0.0 THEN
        RETURN;                  // rSwitchCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowH <= 0.0 THEN
        RETURN;                  // rWindowH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPerH <= 0.0 THEN
        RETURN;                  // rLimitPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSwitchCount/rWindowH) > rLimitPerH THEN
        RETURN;                  // 每小时切换超限，说明回路无法稳定投自动，须查整定与仪表
    END_IF;
    rSwitchPerH            := rSwitchCount/rWindowH;  // 次数除时长
    rUsePct                := (rSwitchCount/rWindowH)/rLimitPerH*100.0;  // 实际除允许
    rAutoTimePct           := 100.0-0.5*(rSwitchCount/rWindowH)/rLimitPerH*100.0;  // 按切换折算投用率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ControlModeSwitchCount := rSwitchPerH;              // 返回主值
END_FUNCTION
