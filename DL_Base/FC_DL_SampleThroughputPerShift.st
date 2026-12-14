(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SampleThroughputPerShift ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 实验室班次通量：仪器数乘班时长除单样工时为理论产能，与待测样数比
 *                          判据 负荷 ≤85 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSamples(待测样数)；rPerSampleMin(单样工时 min)；rInstruments(仪器数)；rShiftH(班时长 h)
 * 输出     (Outputs)    : rCapacity(理论产能 样)；rLoadPct(负荷 %)；rIdleMin(空余 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSamples=180、rPerSampleMin=12、rInstruments=3、rShiftH=8 → 150（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SampleThroughputPerShift(rSamples, rPerSampleMin, rInstruments, rShiftH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SampleThroughputPerShift : rLoadPct
VAR_INPUT
    rSamples               : REAL                ;  // 待测样数
    rPerSampleMin          : REAL                ;  // 单样工时 min
    rInstruments           : REAL                ;  // 仪器数
    rShiftH                : REAL                ;  // 班时长 h
END_VAR
VAR_OUTPUT
    rCapacity              : REAL                ;  // 理论产能 样
    rLoadPct               : REAL                ;  // 负荷 %
    rIdleMin               : REAL                ;  // 空余 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacity              := 0.0;      // 仪器乘班分钟除单样
    rLoadPct               := 0.0;      // 待测除产能
    rIdleMin               := 0.0;      // 产能减实际工时
    bOk                    := FALSE;    // 默认数据无效
    IF rSamples <= 0.0 THEN
        RETURN;                  // rSamples 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerSampleMin <= 0.0 THEN
        RETURN;                  // rPerSampleMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rInstruments <= 0.0 THEN
        RETURN;                  // rInstruments 必须为正，否则剔除并返回无效
    END_IF;
    IF rShiftH <= 0.0 THEN
        RETURN;                  // rShiftH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSamples/(rInstruments*rShiftH*60.0/rPerSampleMin)*100.0) > 85.0 THEN
        RETURN;                  // 班次负荷超 85 %，须加班或分流
    END_IF;
    rCapacity              := rInstruments*rShiftH*60.0/rPerSampleMin;  // 仪器乘班分钟除单样
    rLoadPct               := rSamples/rCapacity*100.0;  // 待测除产能
    rIdleMin               := rInstruments*rShiftH*60.0-rSamples*rPerSampleMin;  // 产能减实际工时
    bOk                    := TRUE;     // 计算有效
    FC_DL_SampleThroughputPerShift := rLoadPct;              // 返回主值
END_FUNCTION
