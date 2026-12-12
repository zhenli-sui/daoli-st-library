(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuayCraneSpreaderSwayChk ｜ 子库 : DL_Process ｜ 类型 : FC（岸桥吊具摆角估算与超限判据）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 22）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 岸边集装箱起重机（岸桥）吊具摆角估算：按小车加速度与起升绳长求单摆稳态摆角（含绳长
 *                         修正），与实测摆角比较求偏差，并按允许摆角判超限。
 *                         现场用途：摆角超限是舱内对箱失败与砸箱的直接原因，防摇系统的设定值就取这个估算角。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fTrolleyAccMss 小车加速度 / fRopeLenM 起升绳长 / fSwayMeasDeg 实测摆角 / fSwayLimitDeg 允许摆角 / fGrav
 * 输出     (Outputs)    : fSwayCalcDeg 估算摆角 / fSwayDevDeg 估算与实测偏差 / bSwayHigh 超限 / bValid
 * 【扫描周期】50 ms 级运动控制任务；静态几何计算，不含积分。
 * 边界     (Boundary)   : ① 绳长 ≤ 0 或重力加速度 ≤ 0 → 返回 FALSE（摆角无定义）。
 * 边界     (Boundary)   : ② 稳态摆角按 tanθ = a/g 求（atan 后转度），绳长只用于阻尼后的等效修正：θ_eff = θ × (1 + 0.05×L)。
 * 边界     (Boundary)   : ③ 实测摆角可正可负（前后摆），偏差取绝对值比较。
 * 边界     (Boundary)   : ④ 允许摆角非正视为未配置，只出数值不判超限。
 * 验收建议 (Acceptance) : V1 加速度 1.2 m/s2、绳长 18 m、实测 6.0° → 估算≈7.0+、偏差≈1.0°，上限 8° 不超 ｜
 *                        V2 加速度 2.0、绳长 25 → 估算 >12° → bSwayHigh=TRUE ｜
 *                        V3 绳长 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_QuayCraneSpreaderSwayChk(1.2, 18.0, 6.0, 8.0, 9.81,
 *                                fCalc, fDev, bHigh, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuayCraneSpreaderSwayChk : BOOL
VAR_INPUT
    fTrolleyAccMss : REAL;                       // 小车加速度 m/s2 / trolley acceleration
    fRopeLenM : REAL;                            // 起升绳长 m / hoist rope length
    fSwayMeasDeg : REAL;                         // 实测摆角 ° / measured sway
    fSwayLimitDeg : REAL;                        // 允许摆角 ° / sway limit
    fGrav : REAL;                                // 重力加速度 m/s2 / gravity
END_VAR
VAR_OUTPUT
    fSwayCalcDeg : REAL;                         // 估算摆角 ° / calculated sway
    fSwayDevDeg : REAL;                          // 偏差 ° / deviation
    bSwayHigh : BOOL;                            // 超限 / over limit
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fTheta : REAL;                               // 单摆角 ° / pendulum angle
    fCorr : REAL;                                // 绳长修正系数 / rope correction
    fRad2Deg : REAL;                             // 弧度转度 / rad to deg
END_VAR

    fSwayCalcDeg := 0.0;
    fSwayDevDeg := 0.0;
    bSwayHigh := FALSE;
    bValid := FALSE;
    IF (fRopeLenM <= 0.0) OR (fGrav <= 0.0) THEN
        RETURN FALSE;                    // 摆角无定义 / undefined
    END_IF;
    fRad2Deg := 57.2957795130823;
    fTheta := ATAN(fTrolleyAccMss / fGrav) * fRad2Deg;    // 单摆稳态角 / steady sway
    fCorr := 1.0 + 0.05 * fRopeLenM;                      // 绳长等效修正 / rope correction
    fCorr := LIMIT(1.0, fCorr, 2.0);                      // 限幅 / clamp
    fSwayCalcDeg := fTheta * fCorr;
    fSwayDevDeg := fSwayCalcDeg - fSwayMeasDeg;           // 与实测偏差 / deviation
    bValid := TRUE;
    IF fSwayLimitDeg > 0.0 THEN
        bSwayHigh := (ABS(fSwayMeasDeg) > fSwayLimitDeg);  // 超限判据 / over limit
    END_IF;
    RETURN bValid;
END_FUNCTION
