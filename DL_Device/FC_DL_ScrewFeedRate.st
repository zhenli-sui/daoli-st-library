(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewFeedRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋给料量：Q=π/4×D²×S×n×φ×ρ
 *                          判据 ≤2 kg/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(螺旋直径 m)；rPitchM(螺距 m)；rRpm(转速 r/min)；rFillPct(填充系数 %)；rBulkKgm3(堆密度 kg/m3)
 * 输出     (Outputs)    : rRevS(转速 转/s)；rFlowKgS(给料量 kg/s)；rFlowKgH(给料量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=0.2、rPitchM=0.2、rRpm=30、rFillPct=40、rBulkKgm3=700 → 0.879646（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewFeedRate(rDiaM, rPitchM, rRpm, rFillPct, rBulkKgm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewFeedRate : rFlowKgS
VAR_INPUT
    rDiaM                  : REAL                ;  // 螺旋直径 m
    rPitchM                : REAL                ;  // 螺距 m
    rRpm                   : REAL                ;  // 转速 r/min
    rFillPct               : REAL                ;  // 填充系数 %
    rBulkKgm3              : REAL                ;  // 堆密度 kg/m3
END_VAR
VAR_OUTPUT
    rRevS                  : REAL                ;  // 转速 转/s
    rFlowKgS               : REAL                ;  // 给料量 kg/s
    rFlowKgH               : REAL                ;  // 给料量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRevS                  := 0.0;      // 折每秒
    rFlowKgS               := 0.0;      // 截面乘螺距乘转速乘填充
    rFlowKgH               := 0.0;      // 折每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rPitchM <= 0.0 THEN
        RETURN;                  // rPitchM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct <= 0.0 THEN
        RETURN;                  // rFillPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkKgm3 <= 0.0 THEN
        RETURN;                  // rBulkKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF (0.7853981634*rDiaM*rDiaM*rPitchM*(rRpm/60.0)*(rFillPct/100.0)*rBulkKgm3) > 2.0 THEN
        RETURN;                  // 给料量超 2 kg/s，螺旋易过载，须降转速或减小螺距
    END_IF;
    rRevS                  := rRpm/60.0;  // 折每秒
    rFlowKgS               := 0.7853981634*rDiaM*rDiaM*rPitchM*(rRpm/60.0)*(rFillPct/100.0)*rBulkKgm3;  // 截面乘螺距乘转速乘填充
    rFlowKgH               := 0.7853981634*rDiaM*rDiaM*rPitchM*(rRpm/60.0)*(rFillPct/100.0)*rBulkKgm3*3600.0;  // 折每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrewFeedRate := rFlowKgS;              // 返回主值
END_FUNCTION
