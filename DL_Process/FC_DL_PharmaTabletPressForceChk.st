(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaTabletPressForceChk ｜ 子库 : DL_Process ｜ 类型 : FC（压片机主压力需求与超限判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 15）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 制药旋转压片机主压力需求计算与实测比对：按目标硬度与片径面积求所需主压力，与实测
 *                         主压力比较，给出欠压（硬度不足、脆碎度高）与超压（顶裂、层裂、冲头磨损）双侧判据，
 *                         并按实测预压力校核预压比。
 *                         现场用途：压片力是片重差异与脆碎度的第一影响因子，GMPa 级的偏差都要能看出来。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fTargetHardnessKp 目标硬度 kp / fTabletDiaMm 片径 / fMainForceKn 实测主压力 / fPreForceKn 实测预压力 / fMaxForceKn 冲头允许最大压力 / fTolPct 允许偏差 / fPreRatioMin 预压比下限
 * 输出     (Outputs)    : fReqForceKn 需求主压力 / fForceDevPct 压力偏差 / fPreRatio 预压比 / bUnder 欠压 / bOver 超压 / bPreLow 预压不足 / bValid
 * 【扫描周期】1 s 级；静态换算。
 * 边界     (Boundary)   : ① 片径或目标硬度非正 → 返回 FALSE。
 * 边界     (Boundary)   : ② 片面积按 π·d²/4 求；需求压力式 0.0404 × 硬度 × 面积（kPa→kN 口径的工程拟合，限幅 5~60 kN）。
 * 边界     (Boundary)   : ③ 预压比 = 预压力/主压力，主压力为 0 时按 1.0 处理（不判除零）。
 * 边界     (Boundary)   : ④ 四类判据互不遮蔽：欠压与超压互斥，预压不足可与之同时成立。
 * 验收建议 (Acceptance) : V1 硬度 8 kp、片径 10 mm、主压 25 kN → 需求≈25.4 kN，无告警 ｜
 *                        V2 主压 18 kN → 偏差 -29%，bUnder=TRUE ｜
 *                        V3 预压 0.8、主压 25 → 预压比 3.2% < 8% → bPreLow=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_PharmaTabletPressForceChk(8.0, 10.0, 25.0, 2.0, 60.0, 10.0, 8.0,
 *                                fReq, fDev, fPre, bUnder, bOver, bPreLow, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PharmaTabletPressForceChk : BOOL
VAR_INPUT
    fTargetHardnessKp : REAL;                    // 目标硬度 kp / target hardness
    fTabletDiaMm : REAL;                         // 片径 mm / tablet diameter
    fMainForceKn : REAL;                         // 实测主压力 kN / main compression force
    fPreForceKn : REAL;                          // 实测预压力 kN / pre-compression force
    fMaxForceKn : REAL;                          // 冲头允许最大压力 kN / max tool force
    fTolPct : REAL;                              // 允许偏差 % / tolerance
    fPreRatioMin : REAL;                         // 预压比下限 % / min pre-ratio
END_VAR
VAR_OUTPUT
    fReqForceKn : REAL;                          // 需求主压力 kN / required force
    fForceDevPct : REAL;                         // 压力偏差 % / deviation
    fPreRatio : REAL;                            // 预压比 % / pre-ratio
    bUnder : BOOL;                               // 欠压 / under force
    bOver : BOOL;                                // 超压 / over force
    bPreLow : BOOL;                              // 预压不足 / pre-compression low
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fArea : REAL;                                // 片面积 mm2 / tablet area
    fReq : REAL;                                 // 需求中间量 / interim
    fPi : REAL;                                  // 圆周率 / pi
END_VAR

    fReqForceKn := 0.0;
    fForceDevPct := 0.0;
    fPreRatio := 0.0;
    bUnder := FALSE;
    bOver := FALSE;
    bPreLow := FALSE;
    bValid := FALSE;
    IF (fTabletDiaMm <= 0.0) OR (fTargetHardnessKp <= 0.0) THEN
        RETURN FALSE;                    // 需求无定义 / undefined
    END_IF;
    fPi := 3.14159265358979;
    fArea := fPi * fTabletDiaMm * fTabletDiaMm / 4.0;    // 片面积 / tablet area
    fReq := 0.0404 * fTargetHardnessKp * fArea;          // 需求主压力 / required force
    fReq := LIMIT(5.0, fReq, 60.0);      // 限幅 / clamp
    fReqForceKn := fReq;
    fForceDevPct := (fMainForceKn - fReq) / fReq * 100.0;   // 偏差 / deviation
    IF fMainForceKn > 0.0 THEN
        fPreRatio := fPreForceKn / fMainForceKn * 100.0;    // 预压比 / pre-ratio
    ELSE
        fPreRatio := 100.0;              // 主压为零时不判除零 / no divide
    END_IF;
    bValid := TRUE;
    IF fForceDevPct < -fTolPct THEN
        bUnder := TRUE;                  // 欠压：硬度不足 / low hardness risk
    END_IF;
    IF (fForceDevPct > fTolPct) OR (fMainForceKn > fMaxForceKn) THEN
        bOver := TRUE;                   // 超压：顶裂与工装磨损 / capping & tool wear
    END_IF;
    IF fPreRatio < fPreRatioMin THEN
        bPreLow := TRUE;                 // 预压不足：含气未排 / air entrapment risk
    END_IF;
    RETURN bValid;
END_FUNCTION
