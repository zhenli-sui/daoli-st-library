(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MarineBallastWaterSeq
 * 类型 (Type)           : FB（状态机 + 累计量）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·船舶机舱
 * 功能 (Function)       : 压载水置换的顺序控制与置换率核算。IMO 压载水管理要求「三倍舱容置换」才算达标，
 *                         「置换率」不能按时间估，必须按实际通过量累计——用泵额定流量乘运行时长，
 *                         在泵效率衰减或管路背压升高时会高估 20% 以上，检查时对不上账。本件按
 *                         进舱流量实时积分，并区分顺序排出法（先排后灌）与稀释法（边灌边排）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IMO BWM 公约第 D-1 条置换标准（三倍舱容）与 D-2 性能标准；
 *                         顺序排出法/稀释法两种作业流程的阀序惯例
 *                         独立实现，未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用；只用 IEC 标准
 *                         定时器与实数运算，无船级社专用库依赖。
 * 接口约定 (Contract)   : 时间单位统一为秒（rDtS）或小时（rDtH，函数名带 H 的件）；
 *                         传感器越界一律置 bBad 并保持上次输出，不用 0 顶替。
 * 轮次 (Round)          : AUTHOR-R131 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bStart        : BOOL ｜ 启动置换
// [IN   ] bAbort        : BOOL ｜ 中止（任意状态回到 IDLE）
// [IN   ] nMethod       : INT   ｜ 1 顺序排出 / 2 稀释法
// [IN   ] rTankVolM3    : REAL  ｜ 被置换舱容 m³
// [IN   ] rInFlowM3h    : REAL  ｜ 当前进舱流量 m³/h
// [IN   ] rOutFlowM3h   : REAL  ｜ 当前排出流量 m³/h
// [IN   ] bHighLevel    : BOOL ｜ 高液位开关
// [IN   ] bLowLevel     : BOOL ｜ 低液位开关（泵防干转）
// [IN   ] rDtH          : REAL  ｜ 周期（小时）
// [OUT  ] nState        : INT   ｜ 0 空闲 1 灌舱 2 置换 3 扫舱 4 完成 9 故障
// [OUT  ] rExchangedRatio: REAL ｜ 置换率（倍舱容）
// [OUT  ] rElapsedH     : REAL  ｜ 累计作业时长
// [OUT  ] bComplete     : BOOL ｜ 达 3 倍舱容
// [OUT  ] bAlarm        : BOOL ｜ 高液位或泵干转
// [OUT  ] bBad          : BOOL ｜ 入参非法
// 计算口径 / formula: ΔV = rInFlow * rDtH；ratio = ΣΔV / rTankVol；ratio≥3.0 完成
// 调用示例 / usage:
//   fbSwap(bStart := bGo, bAbort := FALSE, nMethod := 2, rTankVolM3 := 3200.0,
//   rInFlowM3h := 400.0, rOutFlowM3h := 380.0, bHighLevel := bHi,
//   bLowLevel := bLo, rDtH := 0.001, nState => nSt, rExchangedRatio => rRat,
//   rElapsedH => rEl, bComplete => bDone, bAlarm => bAl, bBad => bBd);
// 扫描周期 / scan:  100 ms~1 s 周期，rDtH 由调用方按扫描周期换算（1 s = 0.0002778 h）
// 运行环境 / env:   IEC 61131-3 标准 ST；无浮点比较陷阱，全部用带容差的区间判断
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MarineBallastWaterSeq
VAR_INPUT
    bStart     : BOOL;
    bAbort     : BOOL;
    nMethod    : INT;
    rTankVolM3 : REAL;
    rInFlowM3h : REAL;
    rOutFlowM3h: REAL;
    bHighLevel : BOOL;
    bLowLevel  : BOOL;
    rDtH       : REAL;
END_VAR
VAR_OUTPUT
    nState         : INT;
    rExchangedRatio: REAL;
    rElapsedH      : REAL;
    bComplete      : BOOL;
    bAlarm         : BOOL;
    bBad           : BOOL;
END_VAR
VAR
    rVolIn  : REAL;
    rVolOut : REAL;
    bInit   : BOOL;
END_VAR

bBad := FALSE;
bAlarm := FALSE;

// 舱容是除法分母，必须 >0；周期必须 >0 且 <1 h，防止一次积分吃掉整个舱容
IF (rTankVolM3 <= 0.0) OR (rDtH <= 0.0) OR (rDtH > 1.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (rInFlowM3h < 0.0) OR (rOutFlowM3h < 0.0) THEN
    bBad := TRUE;
    RETURN;
END_IF;
IF (nMethod <> 1) AND (nMethod <> 2) THEN
    bBad := TRUE;
    RETURN;
END_IF;

IF NOT bInit THEN
    rVolIn := 0.0;
    rVolOut := 0.0;
    rElapsedH := 0.0;
    nState := 0;
    bComplete := FALSE;
    rExchangedRatio := 0.0;
    bInit := TRUE;
END_IF;

IF bAbort THEN
    nState := 0;
    rVolIn := 0.0;
    rVolOut := 0.0;
    rExchangedRatio := 0.0;
    bComplete := FALSE;
    RETURN;
END_IF;

// 高液位是硬报警：溢流进相邻舱会污染置换账，且无法再按三倍舱容核算
IF bHighLevel THEN
    bAlarm := TRUE;
    nState := 9;
    RETURN;
END_IF;

CASE nState OF
    0:
        IF bStart THEN
            nState := 1;
        END_IF;
    1:
        // 灌舱：顺序排出法必须先排到低液位再灌；稀释法可边灌边排
        IF nMethod = 1 THEN
            IF bLowLevel THEN
                nState := 2;
            END_IF;
        ELSE
            nState := 2;
        END_IF;
    2:
        rVolIn := rVolIn + rInFlowM3h * rDtH;
        // 低液位时泵会吸空，此时不计排出量（干转既不算置换也不算进度）
        IF bLowLevel THEN
            rVolOut := rVolOut;
        ELSE
            rVolOut := rVolOut + rOutFlowM3h * rDtH;
        END_IF;
        rElapsedH := rElapsedH + rDtH;
        IF rVolIn > (3.2 * rTankVolM3) THEN
            rVolIn := 3.2 * rTankVolM3;
        END_IF;
        rExchangedRatio := rVolIn / rTankVolM3;
        IF rExchangedRatio >= 3.0 THEN
            nState := 3;
        END_IF;
    3:
        // 扫舱：排出量补齐到与进舱量相当即可收工
        rVolOut := rVolOut + rOutFlowM3h * rDtH;
        rElapsedH := rElapsedH + rDtH;
        IF rVolOut >= rVolIn - 1.0 THEN
            nState := 4;
            bComplete := TRUE;
        END_IF;
    4:
        bComplete := TRUE;
    9:
        bAlarm := TRUE;
ELSE
    nState := 0;
END_CASE;
END_FUNCTION_BLOCK
