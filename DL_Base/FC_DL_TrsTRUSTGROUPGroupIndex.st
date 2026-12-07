(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsTRUSTGROUPGroupIndex
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU TRUST_GROUP_GroupIndex ｜ License Apache-2.0
 *                         来源文件：libraries/plcopen_motion/coordinated_motion/src/plcopen_motion_coordinated_motion_support.
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION TRUST_GROUP_GroupIndex : UINT
VAR_INPUT
    Group : AXES_GROUP_REF;
END_VAR
TRUST_GROUP_GroupIndex := Group.InternalIndex;

END_FUNCTION
