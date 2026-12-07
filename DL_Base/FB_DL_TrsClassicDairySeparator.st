(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicDairySeparator
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicDairySeparator ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/dairy_separator_adapter_state/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic dairy separator, one function block called once per 50 ms scan. Its states: idle (0),
   spin-up (10), production (20) with the feed valve open, discharge (30) with the discharge valve
   open, cleaning in place (40) with the CIP valve open, and fault (90). The drive runs the bowl in
   spin-up, production, discharge and cleaning: a separator is cleaned at full speed.
   The drive reports in its status word, the ABB Drives profile or, with UseSiemens, the PROFIdrive
   status word ZSW1. In both, bit 2 is running (RDY_REF, operation enabled) and bit 3 a fault
   (TRIPPED, fault present). The bowl is at speed while the drive runs and the speed sensor reads at
   least 6000 rpm.
   A press of start spins the bowl up; at speed it produces, or cleans when cleaning is selected. A
   discharge request in production discharges, cleaning selected in production cleans, and the start
   command off stops. A loss of speed, a drive fault or a vibration above 8 mm/s is a fault: the
   drive stops, the valves close, and the fault code keeps the cause until a reset once the cause
   has gone. A reset never restarts the bowl; that takes a new press of start. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] StartCommand       : BOOL ｜ 原文无注
// [IN   ] DischargeRequest   : BOOL ｜ 原文无注
// [IN   ] CipMode            : BOOL ｜ 原文无注
// [IN   ] FaultReset         : BOOL ｜ 原文无注
// [IN   ] UseSiemens         : BOOL ｜ 原文无注
// [IN   ] StatusWord         : WORD ｜ 原文无注
// [IN   ] SpeedFeedbackRpm   : REAL ｜ 原文无注
// [IN   ] VibrationMmS       : REAL ｜ 原文无注
// [IN   ] FaultRaw           : WORD ｜ 原文无注
// [OUT  ] StateId            : INT ｜ 原文无注
// [OUT  ] DriveRun           : BOOL ｜ 原文无注
// [OUT  ] DriveRunning       : BOOL ｜ 原文无注
// [OUT  ] FeedValveOpen      : BOOL ｜ 原文无注
// [OUT  ] DischargeValveOpen : BOOL ｜ 原文无注
// [OUT  ] CipValveOpen       : BOOL ｜ 原文无注
// [OUT  ] FaultCode          : DWORD ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicDairySeparator(StartCommand := TRUE, DischargeRequest := TRUE, CipMode := TRUE, FaultReset := TRUE, UseSiemens := TRUE, StatusWord := 16#01);
//   输出 StateId、DriveRun、DriveRunning、FeedValveOpen、DischargeValveOpen、CipValveOpen、FaultCode 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicDairySeparator
VAR_INPUT
    StartCommand : BOOL;
    DischargeRequest : BOOL;
    CipMode : BOOL;
    FaultReset : BOOL;
    UseSiemens : BOOL;
    StatusWord : WORD;
    SpeedFeedbackRpm : REAL;
    VibrationMmS : REAL;
    FaultRaw : WORD;
END_VAR
VAR_OUTPUT
    StateId : INT;
    DriveRun : BOOL;
    DriveRunning : BOOL;
    FeedValveOpen : BOOL;
    DischargeValveOpen : BOOL;
    CipValveOpen : BOOL;
    FaultCode : DWORD;
END_VAR
VAR
    StartPressed : R_TRIG;
    DriveFault : BOOL;
    VibrationHigh : BOOL;
    AtSpeed : BOOL;
    VendorTag : DWORD;
END_VAR

DriveRunning := (StatusWord AND WORD#16#0004) <> WORD#0;
DriveFault := (StatusWord AND WORD#16#0008) <> WORD#0;
VibrationHigh := VibrationMmS > REAL#8.0;
AtSpeed := DriveRunning AND (SpeedFeedbackRpm >= REAL#6000.0);
StartPressed(CLK := StartCommand);
IF UseSiemens THEN
    VendorTag := DWORD#16#50000000;
ELSE
    VendorTag := DWORD#16#D0000000;
END_IF;
IF (DriveFault OR VibrationHigh) AND (StateId <> INT#90) THEN
    StateId := INT#90;
    IF DriveFault THEN
        FaultCode := VendorTag OR WORD_TO_DWORD(FaultRaw);
    ELSE
        FaultCode := VendorTag OR DWORD#16#F1;
    END_IF;
ELSE
    CASE StateId OF
        0:
            IF StartPressed.Q THEN
                StateId := INT#10;
            END_IF;
        10:
            IF NOT StartCommand THEN
                StateId := INT#0;
            ELSIF AtSpeed AND CipMode THEN
                StateId := INT#40;
            ELSIF AtSpeed THEN
                StateId := INT#20;
            END_IF;
        20:
            IF NOT StartCommand THEN
                StateId := INT#0;
            ELSIF NOT AtSpeed THEN
                StateId := INT#90;
                FaultCode := VendorTag OR DWORD#16#F2;
            ELSIF CipMode THEN
                StateId := INT#40;
            ELSIF DischargeRequest THEN
                StateId := INT#30;
            END_IF;
        30:
            IF NOT StartCommand THEN
                StateId := INT#0;
            ELSIF NOT AtSpeed THEN
                StateId := INT#90;
                FaultCode := VendorTag OR DWORD#16#F2;
            ELSIF NOT DischargeRequest THEN
                StateId := INT#20;
            END_IF;
        40:
            IF NOT StartCommand THEN
                StateId := INT#0;
            ELSIF NOT AtSpeed THEN
                StateId := INT#90;
                FaultCode := VendorTag OR DWORD#16#F2;
            ELSIF NOT CipMode THEN
                StateId := INT#20;
            END_IF;
        90:
            IF FaultReset AND NOT DriveFault AND NOT VibrationHigh THEN
                StateId := INT#0;
                FaultCode := DWORD#0;
            END_IF;
    END_CASE;
END_IF;
DriveRun := (StateId = INT#10) OR (StateId = INT#20) OR (StateId = INT#30) OR (StateId = INT#40);
FeedValveOpen := StateId = INT#20;
DischargeValveOpen := StateId = INT#30;
CipValveOpen := StateId = INT#40;

END_FUNCTION_BLOCK
