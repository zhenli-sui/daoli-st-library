(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tctrlRemoveProjectName
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/rruiter87/TcControl ｜ 原 POU RemoveProjectName ｜ License MIT
 *                         来源文件：TcControl/TcControl/RemoveProjectName.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tctrl
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* Removes project name from string
Source: https://kassymdorsel.com/blog/2021-01-06-automatic-instance-path-for-error-log-identification
*)
FUNCTION RemoveProjectName : T_MaxString
VAR_INPUT
    path : T_MaxString;
END_VAR
RemoveProjectName := DELETE(
    path,
    LEN(TwinCAT_SystemInfoVarList._AppInfo.ProjectName) +
        FIND(path, TwinCAT_SystemInfoVarList._AppInfo.ProjectName),
    1
);

END_FUNCTION
