(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsTRUSTMOTIONAxisIndex
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU TRUST_MOTION_AxisIndex ｜ License Apache-2.0
 *                         来源文件：libraries/plcopen_motion/single_axis_core/src/plcopen_motion_single_axis_internal_kernel.s
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
TYPE TRUST_MOTION_COMMAND_KIND : (
    trustMotionNone,
    trustMotionHome,
    trustMotionStepAbsoluteSwitch,
    trustMotionStepLimitSwitch,
    trustMotionStepBlock,
    trustMotionStepReferencePulse,
    trustMotionStepDistanceCoded,
    trustMotionHomeDirect,
    trustMotionHomeAbsolute,
    trustMotionFinishHoming,
    trustMotionHalt,
    trustMotionMoveAbsolute,
    trustMotionMoveRelative,
    trustMotionMoveAdditive,
    trustMotionMoveVelocity,
    trustMotionMoveContinuousAbsolute,
    trustMotionMoveContinuousRelative,
    trustMotionSetPosition,
    trustMotionWriteParameter,
    trustMotionWriteBoolParameter
);
END_TYPE

FUNCTION TRUST_MOTION_AxisIndex : UINT
VAR_INPUT
    Axis : AXIS_REF;
END_VAR
TRUST_MOTION_AxisIndex := Axis.InternalIndex;

END_FUNCTION
