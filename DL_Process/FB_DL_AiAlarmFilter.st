(*==============================================================================
 * 组件名称 (Component)  : FB_DL_AiAlarmFilter
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（模拟量报警滤波）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；过程与楼宇；单位由调用方统一（工程量、%、s）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_AiAlarmFilter
VAR_INPUT
    rValue       : REAL;   // 模拟量工程值
    rHiLimit     : REAL;   // 高报限
    rLoLimit     : REAL;   // 低报限
    rHyst        : REAL;   // 回差（防抖）
    rDelay       : REAL;   // 报警延时 s
    rDt          : REAL;   // 采样周期 s
    bEnable      : BOOL;   // 使能
    bReset       : BOOL;   // 复位
END_VAR
VAR_OUTPUT
    bHiAlarm     : BOOL;   // 高报
    bLoAlarm     : BOOL;   // 低报
    bAnyAlarm    : BOOL;   // 任一报警
    rHiTimer     : REAL;   // 高报延时计时 s
    rLoTimer     : REAL;   // 低报延时计时 s
END_VAR
VAR
    rHiT         : REAL;   // 高报计时器
    rLoT         : REAL;   // 低报计时器
    bHi          : BOOL;   // 高报锁存
    bLo          : BOOL;   // 低报锁存
END_VAR
    IF bReset THEN
        rHiT := 0.0;
        rLoT := 0.0;
        bHi := FALSE;
        bLo := FALSE;
    END_IF;
    IF bEnable THEN
        // 高报：越限后持续延时才置位；回落需超回差才清除
        IF NOT bHi THEN
            IF rValue > rHiLimit THEN
                rHiT := rHiT + rDt;
                IF rHiT >= rDelay THEN
                    bHi := TRUE;
                END_IF;
            ELSE
                rHiT := 0.0;
            END_IF;
        ELSE
            IF rValue < rHiLimit - rHyst THEN
                bHi := FALSE;
                rHiT := 0.0;
            END_IF;
        END_IF;
        // 低报：对称处理
        IF NOT bLo THEN
            IF rValue < rLoLimit THEN
                rLoT := rLoT + rDt;
                IF rLoT >= rDelay THEN
                    bLo := TRUE;
                END_IF;
            ELSE
                rLoT := 0.0;
            END_IF;
        ELSE
            IF rValue > rLoLimit + rHyst THEN
                bLo := FALSE;
                rLoT := 0.0;
            END_IF;
        END_IF;
    END_IF;
    bHiAlarm := bHi;
    bLoAlarm := bLo;
    bAnyAlarm := bHi OR bLo;
    rHiTimer := rHiT;
    rLoTimer := rLoT;
END_FUNCTION_BLOCK
