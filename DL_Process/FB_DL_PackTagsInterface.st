(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PackTagsInterface
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（PackTags）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PackTagsInterface
VAR_INPUT
    iState        : DINT;   // PackML 状态码（0=Stopped，1=Resetting，2=Idle，3=Starting，
                            //   4=Execute，5=Completing，6=Complete，7=Holding，
                            //   8=Held，9=Unholding，10=Suspending，11=Suspended，
                            //   12=Unsuspending，13=Aborting，14=Aborted，15=Clearing，
                            //   16=Stopping）
    iMode         : DINT;   // 模式码（0=Invalid，1=Production，2=Maintenance，3=Manual）
    bStateComplete: BOOL;   // 状态完成标志
    rSpeed        : REAL;   // 当前速度（产线速率）
    rOee          : REAL;   // OEE 百分比
    rTotalCount   : REAL;   // 累计产量
    rScrapCount   : REAL;   // 累计废品数
END_VAR
VAR_OUTPUT
    sStateName    : STRING[32];   // 状态名
    sModeName     : STRING[32];   // 模式名
    bActing       : BOOL;   // 是否处于动作态（Starting/Execute/Completing 等）
    bStopped      : BOOL;   // 是否处于停止类状态
    rYieldPct     : REAL;   // 良品率 %
    rScrapPct     : REAL;   // 废品率 %
    bTagValid     : BOOL;   // 状态/模式码是否合法
END_VAR
VAR
    rTotal        : REAL;   // 总计数
END_VAR
    bTagValid := TRUE;
    bActing := FALSE;
    bStopped := FALSE;
    // 状态名映射
    IF iState = 0 THEN
        sStateName := 'Stopped';
        bStopped := TRUE;
    ELSIF iState = 1 THEN
        sStateName := 'Resetting';
        bActing := TRUE;
    ELSIF iState = 2 THEN
        sStateName := 'Idle';
    ELSIF iState = 3 THEN
        sStateName := 'Starting';
        bActing := TRUE;
    ELSIF iState = 4 THEN
        sStateName := 'Execute';
        bActing := TRUE;
    ELSIF iState = 5 THEN
        sStateName := 'Completing';
        bActing := TRUE;
    ELSIF iState = 6 THEN
        sStateName := 'Complete';
    ELSIF iState = 7 THEN
        sStateName := 'Holding';
        bActing := TRUE;
    ELSIF iState = 8 THEN
        sStateName := 'Held';
    ELSIF iState = 9 THEN
        sStateName := 'Unholding';
        bActing := TRUE;
    ELSIF iState = 10 THEN
        sStateName := 'Suspending';
        bActing := TRUE;
    ELSIF iState = 11 THEN
        sStateName := 'Suspended';
    ELSIF iState = 12 THEN
        sStateName := 'Unsuspending';
        bActing := TRUE;
    ELSIF iState = 13 THEN
        sStateName := 'Aborting';
        bActing := TRUE;
        bStopped := TRUE;
    ELSIF iState = 14 THEN
        sStateName := 'Aborted';
        bStopped := TRUE;
    ELSIF iState = 15 THEN
        sStateName := 'Clearing';
        bActing := TRUE;
    ELSIF iState = 16 THEN
        sStateName := 'Stopping';
        bActing := TRUE;
    ELSE
        sStateName := 'Unknown';
        bTagValid := FALSE;
    END_IF;
    // 模式名映射
    IF iMode = 0 THEN
        sModeName := 'Invalid';
    ELSIF iMode = 1 THEN
        sModeName := 'Production';
    ELSIF iMode = 2 THEN
        sModeName := 'Maintenance';
    ELSIF iMode = 3 THEN
        sModeName := 'Manual';
    ELSE
        sModeName := 'Unknown';
        bTagValid := FALSE;
    END_IF;
    // 良品率与废品率
    rTotal := rTotalCount + rScrapCount;
    IF rTotal > 0.0 THEN
        rYieldPct := rTotalCount / rTotal * 100.0;
        rScrapPct := rScrapCount / rTotal * 100.0;
    ELSE
        rYieldPct := 0.0;
        rScrapPct := 0.0;
    END_IF;
END_FUNCTION_BLOCK
