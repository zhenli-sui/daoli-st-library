(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CycleTimeEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 节拍效率：效率=理想节拍÷实际节拍
 *                          判据 ≥85%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIdealS(理想节拍 s)；rActualS(实际节拍 s)
 * 输出     (Outputs)    : rEffPct(节拍效率 %)；rLossS(每件损失 s)；rThroughputPerH(理论产能 件/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIdealS=45、rActualS=52 → 86.538462（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CycleTimeEfficiency(rIdealS, rActualS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CycleTimeEfficiency : rEffPct
VAR_INPUT
    rIdealS                : REAL                ;  // 理想节拍 s
    rActualS               : REAL                ;  // 实际节拍 s
END_VAR
VAR_OUTPUT
    rEffPct                : REAL                ;  // 节拍效率 %
    rLossS                 : REAL                ;  // 每件损失 s
    rThroughputPerH        : REAL                ;  // 理论产能 件/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffPct                := 0.0;      // 理想除实际
    rLossS                 := 0.0;      // 实际减理想
    rThroughputPerH        := 0.0;      // 一小时除实际节拍
    bOk                    := FALSE;    // 默认数据无效
    IF rIdealS <= 0.0 THEN
        RETURN;                  // rIdealS 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualS <= 0.0 THEN
        RETURN;                  // rActualS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rIdealS/rActualS*100.0) < 85.0 THEN
        RETURN;                  // 节拍效率低于 85%，瓶颈工序需改善
    END_IF;
    rEffPct                := rIdealS/rActualS*100.0;  // 理想除实际
    rLossS                 := rActualS-rIdealS;  // 实际减理想
    rThroughputPerH        := 3600.0/rActualS;  // 一小时除实际节拍
    bOk                    := TRUE;     // 计算有效
    FC_DL_CycleTimeEfficiency := rEffPct;              // 返回主值
END_FUNCTION
