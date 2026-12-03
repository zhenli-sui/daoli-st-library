(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FclFLerp
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/fisothemes/FisoThemes-Common-Library-for-TwinCAT ｜ 原 POU F_Lerp ｜ License MIT
 *                         来源文件：src/FsCommon/POUs/F_Lerp.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Fcl
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// Linearly interpolates between two values based on a given percentage.
FUNCTION F_Lerp : LREAL // The interpolated value.
VAR_INPUT
    fStartValue : LREAL; // The starting value.
    fEndValue   : LREAL; // The ending value.
    fPercentage : LREAL; // The interpolation factor (0.0 to 1.0).
END_VAR
F_Lerp := fStartValue + (fEndValue - fStartValue) * fPercentage;
END_FUNCTION
