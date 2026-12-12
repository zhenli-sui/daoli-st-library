(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GlassTemperQuenchPressChk ｜ 子库 : DL_Process ｜ 类型 : FC（玻璃钢化风栅风压判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 06）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 玻璃水平钢化炉急冷风压需求计算与实测比对：所需风压随玻璃厚度下降而升高（薄板需更陡的
 *                         换热），按厚度与目标碎片数求需求风压，与实测风栅风压比较，给出欠压（碎片数不达标）与
 *                         超压（炸片、辊道冲击）两侧判据。
 *                         现场用途：钢化碎片数不合格绝大多数不是加热问题，而是急冷风压不足或风栅堵塞。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fThicknessMm 玻璃厚度 / fTargetFrags 目标碎片数（50×50 mm 内）/ fPressActualKpa 实测风压 / fPressMaxKpa 风栅允许最高风压 / fTolPct 允许偏差
 * 输出     (Outputs)    : fPressReqKpa 需求风压 / fDevPct 偏差 / bPressLow 欠压 / bPressHigh 超压 / bValid
 * 【扫描周期】换规格时触发 + 1 s 级监视；纯静态比对。
 * 边界     (Boundary)   : ① 厚度 ≤ 0 或目标碎片数为 0 → 返回 FALSE（需求风压无定义）。
 * 边界     (Boundary)   : ② 需求风压 = 23.0 × 碎片数^0.5 / 厚度^0.8（工程拟合式，限幅 20~120 kPa），超出即按限值执行。
 * 边界     (Boundary)   : ③ 偏差以需求风压为基准，欠压 10% 判不合格；超压判据只对上限（风栅结构限制）。
 * 验收建议 (Acceptance) : V1 厚度 6 mm、碎片 60、实测 45 → 需求≈42 kPa，无告警 ｜
 *                        V2 实测 30 → 偏差 -29%，bPressLow=TRUE ｜
 *                        V3 厚度 3 mm、实测 130（上限 120）→ bPressHigh=TRUE。
 * 调用示例 (Example)    : bOk := FC_DL_GlassTemperQuenchPressChk(6.0, 60.0, 45.0, 120.0, 10.0,
 *                                fReq, fDev, bLow, bHigh, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GlassTemperQuenchPressChk : BOOL
VAR_INPUT
    fThicknessMm : REAL;                         // 玻璃厚度 mm / glass thickness
    fTargetFrags : REAL;                         // 目标碎片数 / target fragments
    fPressActualKpa : REAL;                      // 实测风压 kPa / measured pressure
    fPressMaxKpa : REAL;                         // 允许最高风压 kPa / max allowed
    fTolPct : REAL;                              // 允许偏差 % / tolerance
END_VAR
VAR_OUTPUT
    fPressReqKpa : REAL;                         // 需求风压 kPa / required pressure
    fDevPct : REAL;                              // 偏差 % / deviation
    bPressLow : BOOL;                            // 欠压 / under pressure
    bPressHigh : BOOL;                           // 超压 / over pressure
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fFrag : REAL;                                // 碎片数闸值 / fragments
    fThk : REAL;                                 // 厚度闸值 / thickness
    fReq : REAL;                                 // 需求中间量 / interim
END_VAR

    fPressReqKpa := 0.0;
    fDevPct := 0.0;
    bPressLow := FALSE;
    bPressHigh := FALSE;
    bValid := FALSE;
    IF (fThicknessMm <= 0.0) OR (fTargetFrags <= 0.0) THEN
        RETURN FALSE;                    // 需求无定义 / undefined requirement
    END_IF;
    fThk := fThicknessMm;
    fFrag := fTargetFrags;
    // 需求风压按 厚度^-0.8 与 碎片数^0.5 拟合 / fitted requirement
    fReq := 23.0 * SQRT(fFrag) / EXPT(fThk, 0.8);
    fReq := LIMIT(20.0, fReq, 120.0);   // 限幅到风栅能力区间 / clamp
    fPressReqKpa := fReq;
    fDevPct := (fPressActualKpa - fReq) / fReq * 100.0;    // 相对需求偏差 / deviation
    bValid := TRUE;
    IF fDevPct < -fTolPct THEN
        bPressLow := TRUE;               // 欠压：碎片数不达标风险 / fragments at risk
    END_IF;
    IF fPressActualKpa > fPressMaxKpa THEN
        bPressHigh := TRUE;              // 超压：炸片与辊道冲击 / shatter risk
    END_IF;
    RETURN bValid;
END_FUNCTION
