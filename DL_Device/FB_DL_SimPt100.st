(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimPt100
 * 类型 (Type)           : FB（PT100 热电阻传感器仿真：正演 R(T) 与反解 T(R)）
 * 目录 (Category)       : DL_Device ｜ 桶 B8 设备工艺测试仿真
 * 功能 (Function)       : 按 IEC 60751 的 Callendar-Van Dusen 关系正演铂电阻值，
 *                         并用解析式（T≥0）/ 牛顿迭代（T<0）反解温度。用于验证
 *                         温度采集通道的换算系数、断线判据与低温段误差。
 *                         现场价值：PT100 的负温段（-50~0℃）必须带 C 系数项，
 *                         只按线性 R=100(1+αT) 算，-40℃ 会差 0.8℃ 以上，
 *                         冷库与冬季户外测点会系统偏。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60751:2008（工业铂
 *                         电阻温度计：R0=100Ω、A/B/C 系数、允差分级）独立实现；
 *                         系数取标准值，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；
 *                         仅用 SQRT + 四则，无查表依赖。
 * 接口约定 (Contract)   : 反解在 R∈[18.5, 390]Ω（约 -200~+850℃）内有效；越界报
 *                         bOpen（断线/短路）而不外推。三线制引线电阻由调用方在
 *                         输入 rOhm 前扣除，本件不建模引线。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rTempTrue : REAL ｜ 真实温度（℃），用于正演
// [IN   ] rOhmMeas  : REAL ｜ 实测电阻（Ω），用于反解；≤0 视为未接
// [IN   ] bUseMeas  : BOOL｜ TRUE=走反解（模拟采集），FALSE=走正演（模拟理想）
// [IN   ] bInjectOpen : BOOL ｜ 注入断线（电阻无穷大 → 报开路）
// [OUT  ] rOhmOut   : REAL ｜ 正演输出的电阻（Ω）
// [OUT  ] rTempOut  : REAL ｜ 反解输出的温度（℃）
// [OUT  ] bOpen     : BOOL ｜ 开路/短路/超范围
// [OUT  ] bInRange  : BOOL ｜ 反解结果在标准量程内
// 调用示例 / usage: fbPt(rTempTrue := -35.0, rOhmMeas := 0.0, bUseMeas := FALSE,
//   bInjectOpen := FALSE, rOhmOut => rR, rTempOut => rT, bOpen => bOpen);
//   (* 期望 rR ≈ 86.0Ω，rT ≈ -35.0℃ *)
// 扫描周期 / scan:   状态保持型但无内部积分；按采集周期（建议 200~500ms）调用，
//                     牛顿迭代固定 4 次，耗时恒定，不随值跳变
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimPt100
VAR_INPUT
    rTempTrue   : REAL;
    rOhmMeas    : REAL;
    bUseMeas    : BOOL;
    bInjectOpen : BOOL;
END_VAR
VAR_OUTPUT
    rOhmOut  : REAL;
    rTempOut : REAL;
    bOpen    : BOOL;
    bInRange : BOOL;
END_VAR
VAR
    rA  : REAL := 3.9083E-3;
    rB  : REAL := -5.775E-7;
    rC  : REAL := -4.183E-12;
    rR0 : REAL := 100.0;
    rT  : REAL;
    rU  : REAL;
    rDisc : REAL;
    rF  : REAL;
    rDf : REAL;
    k   : INT;
    rT3 : REAL;
    rT2 : REAL;
END_VAR

rOhmOut := 0.0;
rTempOut := 0.0;
bOpen := FALSE;
bInRange := FALSE;

IF bInjectOpen THEN
    rOhmOut := 0.0;
    bOpen := TRUE;
    rTempOut := 0.0;
ELSE
    IF NOT bUseMeas THEN
        (* ---------- 正演 R(T) ---------- *)
        rT := rTempTrue;
        rT2 := rT * rT;
        rT3 := rT2 * rT;
        IF rT >= 0.0 THEN
            rOhmOut := rR0 * (1.0 + rA * rT + rB * rT2);
        ELSE
            (* 负温段带 C 项：C*(T-100)*T^3 *)
            rOhmOut := rR0 * (1.0 + rA * rT + rB * rT2 + rC * (rT - 100.0) * rT3);
        END_IF
        rTempOut := rT;
        bInRange := (rT >= -200.0) AND (rT <= 850.0);
    ELSE
        (* ---------- 反解 T(R) ---------- *)
        IF (rOhmMeas < 18.0) OR (rOhmMeas > 400.0) THEN
            bOpen := TRUE;
            rTempOut := 0.0;
        ELSE
            rU := rOhmMeas / rR0;
            IF rOhmMeas >= rR0 THEN
                (* T≥0：二次方程 B*T^2 + A*T + (1-u) = 0 的解析解 *)
                rDisc := rA * rA - 4.0 * rB * (1.0 - rU);
                IF rDisc < 0.0 THEN
                    bOpen := TRUE;
                ELSE
                    rT := (-rA + SQRT(rDisc)) / (2.0 * rB);
                    rTempOut := rT;
                    bInRange := (rT >= 0.0) AND (rT <= 850.0);
                END_IF
            ELSE
                (* T<0：解析式不适用，牛顿迭代（初值 -40℃） *)
                rT := -40.0;
                FOR k := 1 TO 4 DO
                    rT2 := rT * rT;
                    rT3 := rT2 * rT;
                    rF := rR0 * (1.0 + rA * rT + rB * rT2 + rC * (rT - 100.0) * rT3) - rOhmMeas;
                    rDf := rR0 * (rA + 2.0 * rB * rT + rC * (4.0 * rT3 - 300.0 * rT2));
                    IF ABS(rDf) > 1.0E-6 THEN
                        rT := rT - rF / rDf;
                    END_IF
                END_FOR
                IF rT > 0.0 THEN
                    rT := 0.0;      // 负温段迭代越界，钳到 0（物理上不会出现）
                END_IF
                rTempOut := rT;
                bInRange := (rT >= -200.0) AND (rT <= 0.0);
            END_IF
        END_IF
    END_IF
END_IF
END_FUNCTION_BLOCK
