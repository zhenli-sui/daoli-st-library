(*==============================================================================
 * 组件名称 (Component)  : FB_DL_RecipeStepMgr
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（配方管理）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_RecipeStepMgr
VAR_INPUT
    iCmd          : DINT;   // 命令（0=无，1=加载，2=下一步，3=上一步，4=跳到指定步，5=重置）
    iTargetStep   : DINT;   // 跳转目标步号（iCmd=4 时用）
    iStepCount    : DINT;   // 配方总步数
    iStepId       : DINT;   // 当前步 ID（由外部按步号查表给出）
    rStepValue    : REAL;   // 当前步参数值（由外部查表给出）
    rStepTime     : REAL;   // 当前步时长 s（由外部查表给出）
    rDt           : REAL;   // 采样周期 s
    bStepDone     : BOOL;   // 外部步完成标志
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    iCurStep      : DINT;   // 当前步号（从 0 起）
    bRunning      : BOOL;   // 配方是否在执行
    bFinished     : BOOL;   // 是否已跑完
    bStepActive   : BOOL;   // 当前步是否在执行中
    rStepElapsed  : REAL;   // 当前步已用时间 s
    iLastCmd      : DINT;   // 最近一次被接受的命令
    bCmdRejected  : BOOL;   // 命令是否被拒绝
END_VAR
VAR
    rT            : REAL;   // 步计时
END_VAR
    bCmdRejected := FALSE;
    iLastCmd := iCmd;
    IF bEnable AND iStepCount > 0 THEN
        IF iCmd = 1 THEN
            // 加载：从第 0 步开始
            iCurStep := 0;
            bRunning := TRUE;
            bFinished := FALSE;
            rT := 0.0;
        ELSIF iCmd = 2 THEN
            // 下一步：越界则判完成
            IF bRunning AND iCurStep + 1 < iStepCount THEN
                iCurStep := iCurStep + 1;
                rT := 0.0;
            ELSIF bRunning THEN
                bRunning := FALSE;
                bFinished := TRUE;
            ELSE
                bCmdRejected := TRUE;
            END_IF;
        ELSIF iCmd = 3 THEN
            // 上一步
            IF bRunning AND iCurStep > 0 THEN
                iCurStep := iCurStep - 1;
                rT := 0.0;
            ELSE
                bCmdRejected := TRUE;
            END_IF;
        ELSIF iCmd = 4 THEN
            // 跳到指定步：越界拒绝
            IF iTargetStep >= 0 AND iTargetStep < iStepCount THEN
                iCurStep := iTargetStep;
                bRunning := TRUE;
                bFinished := FALSE;
                rT := 0.0;
            ELSE
                bCmdRejected := TRUE;
            END_IF;
        ELSIF iCmd = 5 THEN
            // 重置
            iCurStep := 0;
            bRunning := FALSE;
            bFinished := FALSE;
            rT := 0.0;
        END_IF;
        // 步执行计时
        IF bRunning THEN
            bStepActive := TRUE;
            rT := rT + rDt;
            // 超时或外部完成信号都推进
            IF bStepDone OR (rStepTime > 0.0 AND rT >= rStepTime) THEN
                IF iCurStep + 1 < iStepCount THEN
                    iCurStep := iCurStep + 1;
                    rT := 0.0;
                ELSE
                    bRunning := FALSE;
                    bFinished := TRUE;
                    bStepActive := FALSE;
                END_IF;
            END_IF;
        ELSE
            bStepActive := FALSE;
        END_IF;
    ELSE
        bCmdRejected := TRUE;
        bRunning := FALSE;
        bStepActive := FALSE;
    END_IF;
    rStepElapsed := rT;
END_FUNCTION_BLOCK
