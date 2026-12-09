(*==============================================================================
 * 组件名称 (Component)  : FB_DL_PumpValveCtrl
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（泵阀控制）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_PumpValveCtrl
VAR_INPUT
    bStartCmd    : BOOL;   // 启动指令
    bStopCmd     : BOOL;   // 停止指令
    bAutoMode    : BOOL;   // 自动模式（TRUE=自动；FALSE=手动）
    bManualStart : BOOL;   // 手动启动
    bLevelHigh   : BOOL;   // 液位高（联锁停泵）
    bLevelLow    : BOOL;   // 液位低（联锁启泵）
    bFault       : BOOL;   // 故障（泵/阀）
    bValveFbOpen : BOOL;   // 阀位反馈：已开
    bValveFbClose: BOOL;   // 阀位反馈：已关
END_VAR
VAR_OUTPUT
    bPumpCmd     : BOOL;   // 泵指令
    bValveCmdOpen: BOOL;   // 阀开指令
    bRunning     : BOOL;   // 运行中
    iState       : DINT;   // 状态（0=停，1=开阀中，2=运行，3=关阀中，4=故障）
END_VAR
VAR
    bRun         : BOOL;   // 运行锁存
END_VAR
    // 故障最高优先：立即停泵关阀
    IF bFault THEN
        bRun := FALSE;
        bPumpCmd := FALSE;
        bValveCmdOpen := FALSE;
        iState := 4;
    ELSE
        // 自动模式：液位联锁 + 启停指令
        IF bAutoMode THEN
            IF bStartCmd OR bLevelLow THEN
                bRun := TRUE;
            END_IF;
            IF bStopCmd OR bLevelHigh THEN
                bRun := FALSE;
            END_IF;
        ELSE
            // 手动模式：只看手动按钮
            IF bManualStart THEN
                bRun := TRUE;
            ELSE
                bRun := FALSE;
            END_IF;
        END_IF;
        // 先开阀后启泵：阀未开到位时泵不启
        IF bRun THEN
            bValveCmdOpen := TRUE;
            IF bValveFbOpen THEN
                bPumpCmd := TRUE;
                iState := 2;
            ELSE
                bPumpCmd := FALSE;
                iState := 1;
            END_IF;
        ELSE
            bPumpCmd := FALSE;
            bValveCmdOpen := FALSE;
            // 阀已关到位才算停稳
            IF bValveFbClose THEN
                iState := 0;
            ELSE
                iState := 3;
            END_IF;
        END_IF;
    END_IF;
    bRunning := bRun AND bPumpCmd;
END_FUNCTION_BLOCK
