(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SafetyChainMon
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（安全链）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_SafetyChainMon
VAR_INPUT
    bEStopOk      : BOOL;   // 急停回路正常（TRUE=闭合正常）
    bVibrationOk  : BOOL;   // 振动超限回路正常
    bOverspeedOk  : BOOL;   // 超速保护回路正常
    bPitchOk      : BOOL;   // 变桨系统正常
    bGridOk       : BOOL;   // 并网回路正常
    bReset        : BOOL;   // 复位（需全部回路恢复后才生效）
    bAck          : BOOL;   // 确认
END_VAR
VAR_OUTPUT
    bChainOk      : BOOL;   // 安全链是否全部正常
    bTripped      : BOOL;   // 是否已跳闸锁存
    iFirstFault   : DINT;   // 首出故障码（0=无，1..5 对应输入顺序）
    iFaultMask    : DINT;   // 当前故障位掩码（bit0..bit4）
END_VAR
VAR
    bAll          : BOOL;   // 全部正常
END_VAR
    // 故障位掩码
    iFaultMask := 0;
    IF NOT bEStopOk THEN
        iFaultMask := iFaultMask + 1;
    END_IF;
    IF NOT bVibrationOk THEN
        iFaultMask := iFaultMask + 2;
    END_IF;
    IF NOT bOverspeedOk THEN
        iFaultMask := iFaultMask + 4;
    END_IF;
    IF NOT bPitchOk THEN
        iFaultMask := iFaultMask + 8;
    END_IF;
    IF NOT bGridOk THEN
        iFaultMask := iFaultMask + 16;
    END_IF;
    bAll := (iFaultMask = 0);
    bChainOk := bAll;
    // 跳闸锁存：任一回路断开即锁存
    IF NOT bAll THEN
        bTripped := TRUE;
    END_IF;
    // 首出故障码：仅在未锁存时记录，避免被后续故障覆盖
    IF NOT bTripped THEN
        iFirstFault := 0;
    ELSIF iFirstFault = 0 THEN
        IF NOT bEStopOk THEN
            iFirstFault := 1;
        ELSIF NOT bVibrationOk THEN
            iFirstFault := 2;
        ELSIF NOT bOverspeedOk THEN
            iFirstFault := 3;
        ELSIF NOT bPitchOk THEN
            iFirstFault := 4;
        ELSIF NOT bGridOk THEN
            iFirstFault := 5;
        END_IF;
    END_IF;
    // 复位：必须全部回路恢复 + 确认，才解除锁存
    IF bReset AND bAck AND bAll THEN
        bTripped := FALSE;
        iFirstFault := 0;
    END_IF;
END_FUNCTION_BLOCK
