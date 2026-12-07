(*==============================================================================
 * 组件名称 (Component)  : FB_DL_TrsClassicPalletizer
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU ClassicPalletizer ｜ License Apache-2.0
 *                         来源文件：examples/OSCAT/robotic_palletizer_command_state/non-oop/src/Main.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The classic palletizer, one function block called once per 20 ms scan. The robot picks each box
   from the infeed, job 1, and places it on the pallet, job 2; after the fourth box the pallet conveyor
   exchanges the full pallet for an empty one. The robot works by a handshake: the PLC gives the job
   number and a start, the robot reports done, the start drops, and a new job starts only once the
   robot has dropped its done again, so that the done of one job never finishes the next. A pick that
   ends without vacuum on the gripper has the box pushed off the infeed instead. A robot that is not
   healthy during a job is a fault, which holds until a reset with the robot healthy again.
   States: wait for a box 0, pick 10, place 20, exchange the pallet 30, reject the box 40, fault 90. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] BoxPresent         : BOOL ｜ 原文无注
// [IN   ] PalletReady        : BOOL ｜ 原文无注
// [IN   ] RobotHealthy       : BOOL ｜ 原文无注
// [IN   ] PickVacuumOk       : BOOL ｜ 原文无注
// [IN   ] RobotDone          : BOOL ｜ 原文无注
// [IN   ] FaultReset         : BOOL ｜ 原文无注
// [OUT  ] StateId            : INT ｜ 原文无注
// [OUT  ] RobotJob           : INT ｜ 原文无注
// [OUT  ] RobotStart         : BOOL ｜ 原文无注
// [OUT  ] Reject             : BOOL ｜ 原文无注
// [OUT  ] PalletIndex        : BOOL ｜ 原文无注
// [OUT  ] BoxesOnPallet      : INT ｜ 原文无注
// [OUT  ] CompletedPallets   : DINT ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/johannesPettersson80/trust-platform（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ClassicPalletizer(BoxPresent := TRUE, PalletReady := TRUE, RobotHealthy := TRUE, PickVacuumOk := TRUE, RobotDone := TRUE, FaultReset := TRUE);
//   输出 StateId、RobotJob、RobotStart、Reject、PalletIndex、BoxesOnPallet、CompletedPallets 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK ClassicPalletizer
VAR_INPUT
    BoxPresent : BOOL;
    PalletReady : BOOL;
    RobotHealthy : BOOL;
    PickVacuumOk : BOOL;
    RobotDone : BOOL;
    FaultReset : BOOL;
END_VAR
VAR_OUTPUT
    StateId : INT;
    RobotJob : INT;
    RobotStart : BOOL;
    Reject : BOOL;
    PalletIndex : BOOL;
    BoxesOnPallet : INT;
    CompletedPallets : DINT;
END_VAR
VAR
    Started : BOOL;
    JobDone : BOOL;
    PalletLeft : BOOL;
END_VAR

CASE StateId OF
    0:
        IF BoxPresent AND PalletReady AND RobotHealthy THEN
            StateId := INT#10;
        END_IF;
    10, 20:
        IF NOT RobotHealthy THEN
            StateId := INT#90;
            Started := FALSE;
            JobDone := FALSE;
        ELSE
            IF NOT Started THEN
                Started := NOT RobotDone;
            ELSIF RobotDone THEN
                JobDone := TRUE;
            END_IF;
            IF JobDone THEN
                IF StateId = INT#20 THEN
                    BoxesOnPallet := BoxesOnPallet + INT#1;
                    IF BoxesOnPallet >= INT#4 THEN
                        StateId := INT#30;
                    ELSE
                        StateId := INT#0;
                    END_IF;
                ELSIF PickVacuumOk THEN
                    StateId := INT#20;
                ELSE
                    StateId := INT#40;
                END_IF;
                Started := FALSE;
                JobDone := FALSE;
            END_IF;
        END_IF;
    30:
        IF NOT PalletReady THEN
            PalletLeft := TRUE;
        ELSIF PalletLeft THEN
            PalletLeft := FALSE;
            CompletedPallets := CompletedPallets + DINT#1;
            BoxesOnPallet := INT#0;
            StateId := INT#0;
        END_IF;
    40:
        IF NOT BoxPresent THEN
            StateId := INT#0;
        END_IF;
    90:
        IF FaultReset AND RobotHealthy THEN
            StateId := INT#0;
        END_IF;
END_CASE;
RobotStart := ((StateId = INT#10) OR (StateId = INT#20)) AND Started AND NOT JobDone;
IF StateId = INT#10 THEN
    RobotJob := INT#1;
ELSIF StateId = INT#20 THEN
    RobotJob := INT#2;
ELSE
    RobotJob := INT#0;
END_IF;
Reject := StateId = INT#40;
PalletIndex := StateId = INT#30;

END_FUNCTION_BLOCK
