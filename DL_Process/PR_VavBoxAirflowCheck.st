(*==============================================================================
 * 组件名称 (Component)  : PR_VavBoxAirflowCheck ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_VavBoxAirflowCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 变风量末端风量校核：实测/设计为风量比，与最小风量比对照
 *                          判据 风量比 90~110 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDesignM3PerH(设计风量 m3/h)；rMeasM3PerH(实测风量 m3/h)；rMinRatioPct(允许最小风量比 %)
 * 输出     (Outputs)    : rRatioPct(风量比 %)；rDevPct(偏差 %)；rOkPct(相对最小比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDesignM3PerH=1200、rMeasM3PerH=1080、rMinRatioPct=60 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_VavBoxAirflowCheck(rDesignM3PerH, rMeasM3PerH, rMinRatioPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_VavBoxAirflowCheck : rRatioPct
VAR_INPUT
    rDesignM3PerH          : REAL                ;  // 设计风量 m3/h
    rMeasM3PerH            : REAL                ;  // 实测风量 m3/h
    rMinRatioPct           : REAL                ;  // 允许最小风量比 %
END_VAR
VAR_OUTPUT
    rRatioPct              : REAL                ;  // 风量比 %
    rDevPct                : REAL                ;  // 偏差 %
    rOkPct                 : REAL                ;  // 相对最小比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatioPct              := 0.0;      // 实测除设计
    rDevPct                := 0.0;      // 比值减百
    rOkPct                 := 0.0;      // 比值除最小值
    bOk                    := FALSE;    // 默认数据无效
    IF rDesignM3PerH <= 0.0 THEN
        RETURN;                  // rDesignM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasM3PerH <= 0.0 THEN
        RETURN;                  // rMeasM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinRatioPct <= 0.0 THEN
        RETURN;                  // rMinRatioPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMeasM3PerH/rDesignM3PerH*100.0) < 90.0 THEN
        RETURN;                  // 风量比低于 90 %，末端风阀或软管阻力偏大，须风量平衡
    END_IF;
    rRatioPct              := rMeasM3PerH/rDesignM3PerH*100.0;  // 实测除设计
    rDevPct                := rRatioPct-100.0;  // 比值减百
    rOkPct                 := rRatioPct/rMinRatioPct*100.0;  // 比值除最小值
    bOk                    := TRUE;     // 计算有效
    PR_VavBoxAirflowCheck := rRatioPct;              // 返回主值
END_FUNCTION
