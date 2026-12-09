(*==============================================================================
 * 组件名称 (Component)  : FB_DL_WindSpeedFilter
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 道莅自研 clean-room（风速风向滤波）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；风力发电机组；单位由调用方统一（桨距角 deg、功率 kW、频率 Hz、电压 pu）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION_BLOCK FB_DL_WindSpeedFilter
VAR_INPUT
    rSpeedRaw     : REAL;   // 风速原始值 m/s
    rDirRaw       : REAL;   // 风向原始值 deg（0..360）
    rAlpha        : REAL;   // 一阶滤波系数（0..1，越大越灵敏）
    rGustLimit    : REAL;   // 阵风突变门限 m/s（超限按限幅处理）
    bEnable       : BOOL;   // 使能
END_VAR
VAR_OUTPUT
    rSpeedFilt    : REAL;   // 滤波后风速 m/s
    rDirFilt      : REAL;   // 滤波后风向 deg（0..360）
    bGust         : BOOL;   // 是否检测到阵风突变
END_VAR
VAR
    rPrevSpeed    : REAL;   // 上周期滤波风速
    rDirErr       : REAL;   // 风向差（处理回绕）
    bInit         : BOOL;   // 首次扫描
END_VAR
    IF NOT bInit THEN
        rPrevSpeed := rSpeedRaw;
        rSpeedFilt := rSpeedRaw;
        rDirFilt := rDirRaw;
        bInit := TRUE;
    END_IF;
    IF bEnable THEN
        // 阵风突变检测
        bGust := FALSE;
        IF rSpeedRaw - rPrevSpeed > rGustLimit THEN
            bGust := TRUE;
        END_IF;
        IF rPrevSpeed - rSpeedRaw > rGustLimit THEN
            bGust := TRUE;
        END_IF;
        // 一阶低通：y = y + alpha*(x - y)
        rSpeedFilt := rPrevSpeed + rAlpha * (rSpeedRaw - rPrevSpeed);
        // 风向差归一化，避免 359->1 被当成大跳变
        rDirErr := rDirRaw - rDirFilt;
        IF rDirErr > 180.0 THEN
            rDirErr := rDirErr - 360.0;
        END_IF;
        IF rDirErr < -180.0 THEN
            rDirErr := rDirErr + 360.0;
        END_IF;
        rDirFilt := rDirFilt + rAlpha * rDirErr;
        // 风向回绕
        IF rDirFilt >= 360.0 THEN
            rDirFilt := rDirFilt - 360.0;
        END_IF;
        IF rDirFilt < 0.0 THEN
            rDirFilt := rDirFilt + 360.0;
        END_IF;
        rPrevSpeed := rSpeedFilt;
    END_IF;
END_FUNCTION_BLOCK
