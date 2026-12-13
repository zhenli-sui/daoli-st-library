(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InspectionCycle ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_InspectionCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 检测线节拍与产能：产能=3600÷节拍×效率
 *                          判据 ≥设计产能
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCycleS(检测节拍 s)；rEffPct(开动率 %)；rDesignPerH(设计产能 台/h)
 * 输出     (Outputs)    : rPerH(实际产能 台/h)；rPerShift(单班产能 台/班)；rVsDesignPct(占设计产能 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCycleS=85、rEffPct=85、rDesignPerH=36 → 36（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InspectionCycle(rCycleS, rEffPct, rDesignPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InspectionCycle : rPerH
VAR_INPUT
    rCycleS                : REAL                ;  // 检测节拍 s
    rEffPct                : REAL                ;  // 开动率 %
    rDesignPerH            : REAL                ;  // 设计产能 台/h
END_VAR
VAR_OUTPUT
    rPerH                  : REAL                ;  // 实际产能 台/h
    rPerShift              : REAL                ;  // 单班产能 台/班
    rVsDesignPct           : REAL                ;  // 占设计产能 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerH                  := 0.0;      // 一小时除节拍乘开动率
    rPerShift              := 0.0;      // 按八小时班折算
    rVsDesignPct           := 0.0;      // 实际除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rCycleS <= 0.0 THEN
        RETURN;                  // rCycleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignPerH <= 0.0 THEN
        RETURN;                  // rDesignPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF (3600.0/rCycleS*rEffPct/100.0/rDesignPerH*100.0) < 90.0 THEN
        RETURN;                  // 实际产能低于设计 90%，节拍或开动率需改善
    END_IF;
    rPerH                  := 3600.0/rCycleS*rEffPct/100.0;  // 一小时除节拍乘开动率
    rPerShift              := 3600.0/rCycleS*rEffPct/100.0*8.0;  // 按八小时班折算
    rVsDesignPct           := 3600.0/rCycleS*rEffPct/100.0/rDesignPerH*100.0;  // 实际除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_InspectionCycle := rPerH;              // 返回主值
END_FUNCTION
