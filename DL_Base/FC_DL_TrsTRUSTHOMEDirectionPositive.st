(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsTRUSTHOMEDirectionPositive
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU TRUST_HOME_DirectionPositive ｜ License Apache-2.0
 *                         来源文件：libraries/plcopen_motion/homing/src/plcopen_motion_homing_support.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION TRUST_HOME_DirectionPositive : BOOL
VAR_INPUT
    Direction : MC_HOME_DIRECTION;
    SignalActive : BOOL;
END_VAR
CASE Direction OF
    MC_HOME_DIRECTION#mcPositiveDirection:
        TRUST_HOME_DirectionPositive := TRUE;
    MC_HOME_DIRECTION#mcNegativeDirection:
        TRUST_HOME_DirectionPositive := FALSE;
    MC_HOME_DIRECTION#mcSwitchPositive:
        TRUST_HOME_DirectionPositive := NOT SignalActive;
    MC_HOME_DIRECTION#mcSwitchNegative:
        TRUST_HOME_DirectionPositive := SignalActive;
ELSE
    TRUST_HOME_DirectionPositive := TRUE;
END_CASE;

END_FUNCTION
