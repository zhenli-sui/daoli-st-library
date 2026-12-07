(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsConvertPIDForm
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ConvertPIDForm ｜ License Apache-2.0
 *                         来源文件：libraries/control/src/advanced_control.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)

TYPE SmithPredictorParameters :
STRUCT
    ProcessGain : LREAL;
    TimeConstant : LREAL;
    DeadTime : LREAL;
    OperatingInput : LREAL;
    OperatingOutput : LREAL;
    MaximumCorrection : LREAL;
END_STRUCT
END_TYPE

TYPE SmithPredictorInitialState :
STRUCT
    ModelOutput : LREAL;
    ProcessValue : LREAL;
END_STRUCT
END_TYPE

TYPE SmithPredictorInput :
STRUCT
    ManipulatedValue : LREAL;
    ProcessValue : LREAL;
    CycleTime : LREAL;
    Enabled : BOOL;
END_STRUCT
END_TYPE

TYPE SmithPredictorOutput :
STRUCT
    PredictedProcessValue : LREAL;
    DelayFreeModel : LREAL;
    DelayedModel : LREAL;
    Correction : LREAL;
    Active : BOOL;
    HistoryComplete : BOOL;
END_STRUCT
END_TYPE

TYPE PIDTuning :
STRUCT
    ProportionalGain : LREAL;
    IntegralGain : LREAL;
    DerivativeGain : LREAL;
    ProportionalSetpointWeight : LREAL;
    DerivativeSetpointWeight : LREAL;
    TrackingTime : LREAL;
END_STRUCT
END_TYPE

TYPE PIDGainSchedulePoint :
STRUCT
    OperatingPoint : LREAL;
    Tuning : PIDTuning;
END_STRUCT
END_TYPE

TYPE PIDGainSchedulePoints : ARRAY[0..7] OF PIDGainSchedulePoint; END_TYPE

TYPE PIDGainScheduleParameters :
STRUCT
    Points : PIDGainSchedulePoints;
    PointCount : DINT;
    CommonParameters : PIDParameters;
    FilterTimeConstant : LREAL;
END_STRUCT
END_TYPE

TYPE PIDGainScheduleOutput :
STRUCT
    Parameters : PIDParameters;
    FilteredOperatingPoint : LREAL;
    LowerIndex : DINT;
    UpperIndex : DINT;
    Fraction : LREAL;
    Clamped : BOOL;
    Valid : BOOL;
END_STRUCT
END_TYPE

TYPE ControlVector2 :
STRUCT
    First : LREAL;
    Second : LREAL;
END_STRUCT
END_TYPE

TYPE ProcessGainMatrix2x2 :
STRUCT
    G11 : LREAL;
    G12 : LREAL;
    G21 : LREAL;
    G22 : LREAL;
END_STRUCT
END_TYPE

TYPE StaticDecoupler2x2Parameters :
STRUCT
    GainMatrix : ProcessGainMatrix2x2;
    ActuatorBias : ControlVector2;
    SingularityTolerance : LREAL;
END_STRUCT
END_TYPE

TYPE StaticDecoupler2x2Status :
STRUCT
    Configured : BOOL;
    Determinant : LREAL;
    Inverse11 : LREAL;
    Inverse12 : LREAL;
    Inverse21 : LREAL;
    Inverse22 : LREAL;
END_STRUCT
END_TYPE

TYPE PIDParameterForm :
(
    Parallel := 0,
    Ideal := 1,
    Series := 2
);
END_TYPE

TYPE PIDFormParameters :
STRUCT
    Form : PIDParameterForm;
    Proportional : LREAL;
    Integral : LREAL;
    Derivative : LREAL;
END_STRUCT
END_TYPE

TYPE PIDFormConversionStatus :
(
    Valid := 0,
    InvalidDomain := 1,
    NonRepresentable := 2
);
END_TYPE

TYPE PIDFormConversionResult :
STRUCT
    Parameters : PIDFormParameters;
    Status : PIDFormConversionStatus;
END_STRUCT
END_TYPE

FUNCTION ConvertPIDForm : PIDFormConversionResult
VAR_INPUT
    Input : PIDFormParameters;
    Target : PIDParameterForm;
END_VAR
VAR
    Result : PIDFormConversionResult;
    Kp : LREAL;
    Ki : LREAL;
    Kd : LREAL;
    Discriminant : LREAL;
    ControllerGain : LREAL;
    SourceValid : BOOL;
    ParallelValid : BOOL;
END_VAR
Result.Status := PIDFormConversionStatus#InvalidDomain;

IF Input.Form = PIDParameterForm#Parallel THEN
    Kp := Input.Proportional;
    Ki := Input.Integral;
    Kd := Input.Derivative;
    SourceValid := (Kp = Kp) AND (Ki = Ki) AND (Kd = Kd)
        AND (ABS(Kp) <= LREAL#1.0e100)
        AND (ABS(Ki) <= LREAL#1.0e100)
        AND (ABS(Kd) <= LREAL#1.0e100)
        AND (((Kp > LREAL#0.0) AND (Ki > LREAL#0.0)
                AND (Kd >= LREAL#0.0))
            OR ((Kp < LREAL#0.0) AND (Ki < LREAL#0.0)
                AND (Kd <= LREAL#0.0)));
ELSIF (Input.Form = PIDParameterForm#Ideal)
    OR (Input.Form = PIDParameterForm#Series)
THEN
    SourceValid := (Input.Proportional = Input.Proportional)
        AND (Input.Integral = Input.Integral)
        AND (Input.Derivative = Input.Derivative)
        AND (ABS(Input.Proportional) <= LREAL#1.0e100)
        AND (Input.Integral <= LREAL#1.0e100)
        AND (Input.Derivative <= LREAL#1.0e100)
        AND (Input.Proportional <> LREAL#0.0)
        AND (Input.Integral > LREAL#0.0)
        AND (Input.Derivative >= LREAL#0.0);
    IF SourceValid THEN
        Ki := Input.Proportional / Input.Integral;
        Kd := Input.Proportional * Input.Derivative;
        IF Input.Form = PIDParameterForm#Series THEN
            Kp := Input.Proportional
                * (LREAL#1.0 + Input.Derivative / Input.Integral);
        ELSE
            Kp := Input.Proportional;
        END_IF;
    END_IF;
END_IF;

ParallelValid := SourceValid
    AND (Kp = Kp) AND (Ki = Ki) AND (Kd = Kd)
    AND (ABS(Kp) <= LREAL#1.0e100)
    AND (ABS(Ki) <= LREAL#1.0e100)
    AND (ABS(Kd) <= LREAL#1.0e100)
    AND (((Kp > LREAL#0.0) AND (Ki > LREAL#0.0)
            AND (Kd >= LREAL#0.0))
        OR ((Kp < LREAL#0.0) AND (Ki < LREAL#0.0)
            AND (Kd <= LREAL#0.0)));

IF ParallelValid THEN
    Result.Parameters.Form := Target;
    IF Target = PIDParameterForm#Parallel THEN
        Result.Parameters.Proportional := Kp;
        Result.Parameters.Integral := Ki;
        Result.Parameters.Derivative := Kd;
        Result.Status := PIDFormConversionStatus#Valid;
    ELSIF Target = PIDParameterForm#Ideal THEN
        Result.Parameters.Proportional := Kp;
        Result.Parameters.Integral := Kp / Ki;
        Result.Parameters.Derivative := Kd / Kp;
        Result.Status := PIDFormConversionStatus#Valid;
    ELSIF Target = PIDParameterForm#Series THEN
        Discriminant := Kp * Kp - LREAL#4.0 * Ki * Kd;
        IF Discriminant >= LREAL#0.0 THEN
            IF Kp > LREAL#0.0 THEN
                ControllerGain := (Kp + SQRT(Discriminant)) * LREAL#0.5;
            ELSE
                ControllerGain := (Kp - SQRT(Discriminant)) * LREAL#0.5;
            END_IF;
            Result.Parameters.Proportional := ControllerGain;
            Result.Parameters.Integral := ControllerGain / Ki;
            Result.Parameters.Derivative := Kd / ControllerGain;
            Result.Status := PIDFormConversionStatus#Valid;
        ELSE
            Result.Parameters.Proportional := LREAL#0.0;
            Result.Parameters.Integral := LREAL#0.0;
            Result.Parameters.Derivative := LREAL#0.0;
            Result.Status := PIDFormConversionStatus#NonRepresentable;
        END_IF;
    END_IF;
END_IF;
ConvertPIDForm := Result;

END_FUNCTION
