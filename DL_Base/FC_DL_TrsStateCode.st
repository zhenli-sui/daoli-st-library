(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsStateCode
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU StateCode ｜ License Apache-2.0
 *                         来源文件：examples/vat_pasteurizer/src/panel.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* The operator panel's texts, built in the slow panel task from the values the control task gives
   the panel: the state of the batch with its live values, the most important alarm, and a report
   line for the last batch. *)

(* The number of a state in the panel's register map. *)
FUNCTION StateCode : INT
VAR_INPUT
    State : VatState;
END_VAR
CASE State OF
    VatState#Idle: StateCode := 0;
    VatState#Filling: StateCode := 1;
    VatState#Heating: StateCode := 2;
    VatState#Holding: StateCode := 3;
    VatState#Cooling: StateCode := 4;
    VatState#Draining: StateCode := 5;
    VatState#Done: StateCode := 6;
    VatState#Stopped: StateCode := 7;
    VatState#Aborted: StateCode := 8;
END_CASE;

END_FUNCTION
