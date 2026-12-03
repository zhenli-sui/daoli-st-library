(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TOFWPrepareTimerTestForReuse
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/trofimich/TwinCAT.OpenFramework ｜ 原 POU PrepareTimerTestForReuse ｜ License MIT
 *                         来源文件：Sources/TwinCAT.OpenFramework.Tests/Tests/Tasks/Stopping/PrepareTimerTestForReuse.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-TOFW
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(*
SPDX-FileCopyrightText: © 2026 Oleksandr Tiutyk <trofimich@gmail.com>
SPDX-License-Identifier: MIT
License: https://opensource.org/license/mit
*)

(*!
<summary>Returns a resource-free timer fixture to READY.</summary>
<description>
Call after disabling any injected callback failure or stopping hold. Advances pending cancellation once.
Returns FALSE if the fixture still needs work or refuses Reset. Owns no resource or exception state.
</description>
<param name="timer">Live timer fixture owned by the calling test.</param>
*)
FUNCTION PrepareTimerTestForReuse : BOOL
VAR_INPUT
	timer : TOF_Tasks.ITask;
END_VAR
IF timer.State.Running THEN
	IF NOT timer.OriginalStopReason.ExternalCancel THEN
		timer.Cancel();
	END_IF

	timer.Execute();
END_IF

IF timer.State.Stopped THEN
	IF NOT timer.Reset() THEN
		RETURN;
	END_IF
END_IF

PrepareTimerTestForReuse := timer.State.Ready;
END_FUNCTION
