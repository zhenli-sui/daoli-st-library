(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicMotorCell
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicMotorCell ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/mixed_vendor_vfd_adapter/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic motor cell, one function block called once per 100 ms scan: three conveyor drives of
   three makers run together. Each drive reports in its maker's status word whether it runs and
   whether it has tripped:
   - ABB Drives profile: bit 2 RDY_REF, operation enabled, and bit 3 TRIPPED;
   - Danfoss FC profile: bit 11, in operation, and bit 3, trip;
   - Siemens PROFIdrive ZSW1: bit 2, operation enabled, and bit 3, fault present.
   A tripped drive counts as a fault whether the cell runs or not, so that a drive that tripped at
   rest is seen before the next start. The drives run while the run command is on, the pull cord is
   intact and no drive has tripped. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] RunCommand         : BOOL ｜ 原文无注
// [IN   ] PullCordOk         : BOOL ｜ 原文无注
// [IN   ] AbbStatus          : WORD ｜ 原文无注
// [IN   ] DanfossStatus      : WORD ｜ 原文无注
// [IN   ] SiemensStatus      : WORD ｜ 原文无注
// [OUT  ] RunDrives          : BOOL ｜ 原文无注
// [OUT  ] AbbRunning         : BOOL ｜ 原文无注
// [OUT  ] DanfossRunning     : BOOL ｜ 原文无注
// [OUT  ] SiemensRunning     : BOOL ｜ 原文无注
// [OUT  ] RunningCount       : INT ｜ 原文无注
// [OUT  ] FaultCount         : INT ｜ 原文无注
// [OUT  ] LastFaultCode      : DWORD ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicMotorCell(RunCommand := TRUE, PullCordOk := TRUE, AbbStatus := 16#01, DanfossStatus := 16#01, SiemensStatus := 16#01);
//   输出 RunDrives、AbbRunning、DanfossRunning、SiemensRunning、RunningCount、FaultCount、LastFaultCode 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicMotorCell
VAR_INPUT
    RunCommand : BOOL;
    PullCordOk : BOOL;
    AbbStatus : WORD;
    DanfossStatus : WORD;
    SiemensStatus : WORD;
END_VAR
VAR_OUTPUT
    RunDrives : BOOL;
    AbbRunning : BOOL;
    DanfossRunning : BOOL;
    SiemensRunning : BOOL;
    RunningCount : INT;
    FaultCount : INT;
    LastFaultCode : DWORD;
END_VAR
VAR
    AbbFault : BOOL;
    DanfossFault : BOOL;
    SiemensFault : BOOL;
END_VAR

AbbRunning := (AbbStatus AND WORD#16#0004) <> WORD#0;
AbbFault := (AbbStatus AND WORD#16#0008) <> WORD#0;
DanfossRunning := (DanfossStatus AND WORD#16#0800) <> WORD#0;
DanfossFault := (DanfossStatus AND WORD#16#0008) <> WORD#0;
SiemensRunning := (SiemensStatus AND WORD#16#0004) <> WORD#0;
SiemensFault := (SiemensStatus AND WORD#16#0008) <> WORD#0;
RunningCount := BOOL_TO_INT(AbbRunning) + BOOL_TO_INT(DanfossRunning) + BOOL_TO_INT(SiemensRunning);
FaultCount := BOOL_TO_INT(AbbFault) + BOOL_TO_INT(DanfossFault) + BOOL_TO_INT(SiemensFault);
LastFaultCode := DWORD#0;
IF AbbFault THEN
    LastFaultCode := DWORD#16#10000000;
END_IF;
IF DanfossFault THEN
    LastFaultCode := DWORD#16#20000000;
END_IF;
IF SiemensFault THEN
    LastFaultCode := DWORD#16#30000000;
END_IF;
RunDrives := RunCommand AND PullCordOk AND FaultCount = INT#0;

END_FUNCTION_BLOCK
