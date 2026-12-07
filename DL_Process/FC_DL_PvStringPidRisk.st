(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PvStringPidRisk
 * 类型 (Type)           : FC（组串 PID 衰减风险评分）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·光伏
 * 功能 (Function)       : PID（电位诱发衰减）是组件长期处于"对地负偏压 + 高湿 +
 *                         高温"时的离子迁移失效，功率年衰减可达 30%，且不可逆。
 *                         本件把三个物理诱因量化成 0~100 分：负偏压暴露（夜间
 *                         组串对地电压为负且持续时间长）、湿度、组件温度，并
 *                         给出风险等级，用于排定"夜间接地/负极接地"改造顺序。
 *                         现场价值：PID 一旦发生只能换组件；评分能提前一个梅雨
 *                         季指出哪个方阵该先做负极接地。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC TS 62804-1（PID 耐受
 *                         试验方法与诱因）与 NREL 关于系统电压/湿度/温度对 PID
 *                         影响的研究结论独立实现；未复制源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : 输入为"统计窗口内"的量（日均湿度、日均夜温、累计负偏
 *                         压小时）；权重为工程标定值，可整组替换；评分只用于
 *                         排序，不作为寿命预测结论。
 * 轮次 (Round)          : AUTHOR-R126 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] rNightVoltV  : REAL ｜ 夜间组串对地电压（V；负值表示处于负偏压，PID 方向）
// [IN   ] rHumidityPct: REAL ｜ 统计窗平均相对湿度（%）
// [IN   ] rModuleTempC: REAL ｜ 统计窗平均组件温度（℃）
// [IN   ] rNegHours    : REAL ｜ 统计窗内负偏压累计小时（h）
// [IN   ] rWindowHours : REAL ｜ 统计窗总小时（h，用于归一）
// [OUT  ] rScore       : REAL ｜ 风险评分 0~100
// [OUT  ] nLevel       : INT  ｜ 0=低 1=中 2=高 3=很高
// [OUT  ] bNegBias     : BOOL ｜ 存在明显负偏压（|V|>100V 且为负）
// [OUT  ] bValid       : BOOL ｜ 入参合法
// 调用示例 / usage: FC_DL_PvStringPidRisk(rNightVoltV := -620.0, rHumidityPct := 82.0,
//   rModuleTempC := 31.0, rNegHours := 420.0, rWindowHours := 720.0,
//   rScore => rSc, nLevel => nLv, bNegBias => bNeg, bValid => bOk);
//   IF nLv >= 2 THEN 排入"负极接地/夜间断开"改造清单 END_IF
// 扫描周期 / scan:   纯函数；每日或每周统计窗结束调用一次（PID 是月级慢变量）
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 通用
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PvStringPidRisk : INT
VAR_INPUT
    rNightVoltV   : REAL;
    rHumidityPct  : REAL;
    rModuleTempC  : REAL;
    rNegHours     : REAL;
    rWindowHours  : REAL;
END_VAR
VAR_OUTPUT
    rScore   : REAL;
    nLevel   : INT;
    bNegBias : BOOL;
    bValid   : BOOL;
END_VAR
VAR
    rVoltP  : REAL;
    rHumP   : REAL;
    rTempP  : REAL;
    rTimeP  : REAL;
    rDuty   : REAL;
    rSum    : REAL;
END_VAR

FC_DL_PvStringPidRisk := 0;
rScore := 0.0;
nLevel := 0;
bNegBias := FALSE;
bValid := FALSE;

IF (rWindowHours > 0.0) AND (rNegHours >= 0.0) AND (rHumidityPct >= 0.0) AND (rHumidityPct <= 100.0) THEN
    bValid := TRUE;

    (* 1) 电压分量：负偏压越深越危险，-1000V 打满；正偏压为 0 *)
    IF rNightVoltV < 0.0 THEN
        bNegBias := (ABS(rNightVoltV) > 100.0);
        rVoltP := ABS(rNightVoltV) / 1000.0 * 100.0;
        IF rVoltP > 100.0 THEN
            rVoltP := 100.0;
        END_IF
    ELSE
        rVoltP := 0.0;
    END_IF

    (* 2) 湿度分量：60% 以下不显著，95% 打满（线性） *)
    IF rHumidityPct <= 60.0 THEN
        rHumP := 0.0;
    ELSE
        rHumP := (rHumidityPct - 60.0) / 35.0 * 100.0;
        IF rHumP > 100.0 THEN
            rHumP := 100.0;
        END_IF
    END_IF

    (* 3) 温度分量：25℃ 以下低，60℃ 打满 *)
    IF rModuleTempC <= 25.0 THEN
        rTempP := 0.0;
    ELSE
        rTempP := (rModuleTempC - 25.0) / 35.0 * 100.0;
        IF rTempP > 100.0 THEN
            rTempP := 100.0;
        END_IF
    END_IF

    (* 4) 时间分量：负偏压占空比 *)
    rDuty := rNegHours / rWindowHours;
    IF rDuty > 1.0 THEN
        rDuty := 1.0;
    END_IF
    rTimeP := rDuty * 100.0;

    (* 5) 加权：电压是主因（0.40），湿度 0.25，时间 0.20，温度 0.15 *)
    rSum := rVoltP * 0.40 + rHumP * 0.25 + rTimeP * 0.20 + rTempP * 0.15;
    IF rSum < 0.0 THEN
        rSum := 0.0;
    END_IF
    IF rSum > 100.0 THEN
        rSum := 100.0;
    END_IF
    rScore := rSum;

    IF rScore >= 70.0 THEN
        nLevel := 3;
    ELSIF rScore >= 50.0 THEN
        nLevel := 2;
    ELSIF rScore >= 30.0 THEN
        nLevel := 1;
    ELSE
        nLevel := 0;
    END_IF
END_IF

END_FUNCTION
