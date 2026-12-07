(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagSensorResponseTimeCheck
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_Device ｜ 桶 B5 报警·诊断·维护（传感器响应时间）
 * 功能 (Function)       :
 *   由阶跃测试的两个采样点反算传感器的一阶时间常数与 T63/T90 响应时间，并判定是否达标。
 *   为什么要算：热电阻装在有套管的保护管里，T90 可能 40 s；而控制回路按 1 s 采样、
 *   联锁按 2 s 动作——用这种表做超温联锁，等于把保护时间悄悄放宽了 40 秒。
 *   一阶模型从两点就能反推 τ，不必等测试跑完整个稳态。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60751（铂电阻温度计响应时间
 *                         T63/T90 的定义与浸入式测量）、IEC 60584-2 热电偶允差与响应、
 *                         ISA-51.1 热电偶响应时间；两点反推 τ 的推导自写（一阶阶跃响应）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；只用 LN/四则
 * 接口约定 (Contract)   : 阶跃前后值 rBefore / rAfter（同一工程量），中间两个采样点 (t,v)；
 *                         两个采样点必须都处于过渡段（0.1~0.9 之间），否则 τ 不可辨识，
 *                         此时 bIdentifiable=FALSE，只回线性插值的时间；
 *                         时间单位秒
 * 轮次 (Round)          : AUTHOR-R155 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// 计算口径 / formula（一阶阶跃：v(t) = A - (A - v0)·exp(-t/τ)）:
//   x1 = (v1 - v0)/(A - v0)，x2 同理          归一化进程 0~1
//   τ  = (t2 - t1) / ln((1 - x1)/(1 - x2))
//   T63 = τ·(-ln(1-0.632)) = τ ；T90 = τ·(-ln(1-0.90)) ≈ 2.303·τ
//   判据：T90 <= rT90LimitS → 达标
// 调用示例 / usage:
//   bOk := FC_DL_DiagSensorResponseTimeCheck(rBefore := 25.0, rAfter := 85.0,
//           rV1 := 40.0, rT1 := 6.0, rV2 := 70.0, rT2 := 21.0, rT90LimitS := 30.0,
//           rTauS => rTau, rT63S => rT63, rT90S => rT90, bOk => bOk,
//           bIdentifiable => bId);
// 扫描周期 / 100 ms（阶跃测试期间的采样；测试完成后停用）
// 运行环境 / env: CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；IEC 61131-3 标准 ST
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DiagSensorResponseTimeCheck : BOOL
VAR_INPUT
    rBefore    : REAL;  // 阶跃前稳定值
    rAfter     : REAL;  // 阶跃后目标值（可用最终稳态）
    rV1        : REAL;  // 采样点 1 值
    rT1        : REAL;  // 采样点 1 时刻 [s]
    rV2        : REAL;  // 采样点 2 值
    rT2        : REAL;  // 采样点 2 时刻 [s]
    rT90LimitS : REAL;  // T90 允许值 [s]
END_VAR
VAR_OUTPUT
    rTauS          : REAL;  // 时间常数 τ [s]
    rT63S          : REAL;  // T63 [s]
    rT90S          : REAL;  // T90 [s]
    bIdentifiable  : BOOL;  // TRUE = 两采样点都在过渡段，τ 可信
    bOk            : BOOL;  // TRUE = T90 达标
END_VAR
VAR CONSTANT
    DL_LN10 : REAL := 2.3025851;   // -ln(0.1)
    DL_EPS  : REAL := 0.000001;
    DL_LO   : REAL := 0.10;        // 进程下限
    DL_HI   : REAL := 0.90;        // 进程上限
END_VAR
VAR
    rSpan : REAL;
    rX1   : REAL;
    rX2   : REAL;
    rNum  : REAL;
    rDen  : REAL;
    rDt   : REAL;
END_VAR

// 段 1｜预置
rTauS := 0.0;
rT63S := 0.0;
rT90S := 0.0;
bIdentifiable := FALSE;
bOk := FALSE;

rSpan := rAfter - rBefore;
rDt := rT2 - rT1;
IF (ABS(rSpan) > DL_EPS) AND (rDt > DL_EPS) THEN
    // 段 2｜归一化进程（用绝对值，允许下降阶跃）
    rX1 := (rV1 - rBefore) / rSpan;
    rX2 := (rV2 - rBefore) / rSpan;
    IF rSpan < 0.0 THEN
        rX1 := (rBefore - rV1) / ABS(rSpan);
        rX2 := (rBefore - rV2) / ABS(rSpan);
    END_IF;

    IF (rX1 >= DL_LO) AND (rX1 <= DL_HI) AND (rX2 >= DL_LO) AND (rX2 <= DL_HI) THEN
        // 段 3｜两点反推 τ：ln((1-x1)/(1-x2)) = (t2-t1)/τ
        rNum := (1.0 - rX1) / (1.0 - rX2);
        IF rNum > DL_EPS THEN
            rDen := LN(rNum);
            IF ABS(rDen) > DL_EPS THEN
                rTauS := rDt / rDen;
                bIdentifiable := TRUE;
            END_IF;
        END_IF;
    END_IF;

    // 段 4｜T63 / T90 与判据
    IF bIdentifiable AND (rTauS > 0.0) THEN
        rT63S := rTauS;
        rT90S := DL_LN10 * rTauS;
        bOk := rT90S <= rT90LimitS;
    END_IF;
END_IF;

FC_DL_DiagSensorResponseTimeCheck := bOk;
END_FUNCTION
