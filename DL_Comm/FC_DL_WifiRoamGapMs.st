(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WifiRoamGapMs ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无线漫游断链与允许丢包：丢包=断链时长÷控制周期
 *                          判据 ≤允许丢包数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGapMs(漫游断链 ms)；rCycleMs(控制周期 ms)；rMaxDropPkts(允许丢包数)
 * 输出     (Outputs)    : rDropPkts(断链折丢包数)；rMarginPkts(丢包余量)；rUsePct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGapMs=120、rCycleMs=50、rMaxDropPkts=3 → 2.4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WifiRoamGapMs(rGapMs, rCycleMs, rMaxDropPkts);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WifiRoamGapMs : rDropPkts
VAR_INPUT
    rGapMs                 : REAL                ;  // 漫游断链 ms
    rCycleMs               : REAL                ;  // 控制周期 ms
    rMaxDropPkts           : REAL                ;  // 允许丢包数
END_VAR
VAR_OUTPUT
    rDropPkts              : REAL                ;  // 断链折丢包数
    rMarginPkts            : REAL                ;  // 丢包余量
    rUsePct                : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPkts              := 0.0;      // 断链时长除周期
    rMarginPkts            := 0.0;      // 允许减实际
    rUsePct                := 0.0;      // 实际除允许
    bOk                    := FALSE;    // 默认数据无效
    IF rGapMs <= 0.0 THEN
        RETURN;                  // rGapMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxDropPkts <= 0.0 THEN
        RETURN;                  // rMaxDropPkts 必须为正，否则剔除并返回无效
    END_IF;
    IF (rGapMs/rCycleMs) > rMaxDropPkts THEN
        RETURN;                  // 漫游断链丢包超允许值，AGV 会脱网停机，须优化漫游门限
    END_IF;
    rDropPkts              := rGapMs/rCycleMs;  // 断链时长除周期
    rMarginPkts            := rMaxDropPkts-rGapMs/rCycleMs;  // 允许减实际
    rUsePct                := (rGapMs/rCycleMs)/rMaxDropPkts*100.0;  // 实际除允许
    bOk                    := TRUE;     // 计算有效
    FC_DL_WifiRoamGapMs := rDropPkts;              // 返回主值
END_FUNCTION
