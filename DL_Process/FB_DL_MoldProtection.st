(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MoldProtection
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（锁模保护）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_MoldProtection
VAR_INPUT
    rClampForceSet : REAL;   // 锁模力设定 kN
    rClampForceFb  : REAL;   // 锁模力实测 kN
    rMoldPosFb     : REAL;   // 动模板位置 mm
    rMoldClosedPos : REAL;   // 合模到位位置 mm
    rForceTolPct   : REAL;   // 锁模力容差 %
    bCommandClose  : BOOL;   // 合模指令
    bCommandOpen   : BOOL;   // 开模指令
    bEStop         : BOOL;   // 急停
END_VAR
VAR_OUTPUT
    bAllowClose    : BOOL;   // 是否允许合模
    bForceOk       : BOOL;   // 锁模力是否在容差内
    bPosOk         : BOOL;   // 位置是否到位
    bFault         : BOOL;   // 保护触发
    iFaultCode     : DINT;   // 故障码（0=无，1=力偏差，2=位置未到位，3=急停）
END_VAR
VAR
    rLo            : REAL;   // 力下限
    rHi            : REAL;   // 力上限
END_VAR
    bFault := FALSE;
    iFaultCode := 0;
    // 急停最高优先
    IF bEStop THEN
        bFault := TRUE;
        iFaultCode := 3;
    END_IF;
    // 锁模力容差带
    rLo := rClampForceSet * (1.0 - rForceTolPct / 100.0);
    rHi := rClampForceSet * (1.0 + rForceTolPct / 100.0);
    bForceOk := (rClampForceFb >= rLo) AND (rClampForceFb <= rHi);
    // 位置到位判定（留 0.05 mm 间隙）
    bPosOk := (rMoldPosFb >= rMoldClosedPos - 0.05) AND (rMoldPosFb <= rMoldClosedPos + 0.05);
    // 力偏差且已下合模指令 -> 报力偏差
    IF NOT bFault AND bCommandClose AND (NOT bForceOk) AND (rClampForceFb > 0.0) THEN
        bFault := TRUE;
        iFaultCode := 1;
    END_IF;
    // 合模指令但位置未到位 -> 报位置故障
    IF NOT bFault AND bCommandClose AND (NOT bPosOk) THEN
        bFault := TRUE;
        iFaultCode := 2;
    END_IF;
    // 开模指令与合模指令同时为真视为非法
    IF bCommandClose AND bCommandOpen THEN
        bFault := TRUE;
        iFaultCode := 2;
    END_IF;
    // 仅在无故障且有合模指令时允许合模
    bAllowClose := bCommandClose AND (NOT bFault) AND (NOT bEStop);
END_FUNCTION_BLOCK
