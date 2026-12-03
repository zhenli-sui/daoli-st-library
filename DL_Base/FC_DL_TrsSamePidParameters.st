(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsSamePidParameters
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU SamePidParameters ｜ License Apache-2.0
 *                         来源文件：examples/control-pid-commissioning/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)

FUNCTION SamePidParameters : BOOL
VAR_INPUT
    Left : Control.PIDParameters;
    Right : Control.PIDParameters;
END_VAR
SamePidParameters :=
    Left.ProportionalGain = Right.ProportionalGain
    AND     Left.IntegralGain = Right.IntegralGain
    AND     Left.DerivativeGain = Right.DerivativeGain
    AND     Left.ProportionalSetpointWeight = Right.ProportionalSetpointWeight
    AND     Left.DerivativeSetpointWeight = Right.DerivativeSetpointWeight
    AND     Left.Bias = Right.Bias
    AND     Left.OutputMinimum = Right.OutputMinimum
    AND     Left.OutputMaximum = Right.OutputMaximum
    AND     Left.RateMinimum = Right.RateMinimum
    AND     Left.RateMaximum = Right.RateMaximum
    AND     Left.TrackingTime = Right.TrackingTime
    AND     Left.AntiWindup = Right.AntiWindup;

END_FUNCTION
