(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TrsTPLCMS
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/johannesPettersson80/trust-platform ｜ 原 POU T_PLC_MS ｜ License Apache-2.0
 *                         来源文件：libraries/oscat/src/21_measuring_modules/oscat_measuring_modules.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Trs
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
(* OSCAT BASIC 3.33 measuring-module helpers. *)

(* The PLC timer in milliseconds, a DWORD that wraps after 2^32 ms (about 49.7 days) as the
   upstream PLC timer does. TIME() does not wrap, so its whole periods of 2^32 ms are taken off
   first: TIME() / 2^32 holds one millisecond for each period. *)
FUNCTION T_PLC_MS : DWORD
VAR
    tx : TIME;
    periods : DWORD;
END_VAR
tx := TIME();
periods := TIME_TO_DWORD(tx / ULINT#4294967296);
tx := tx - T#4294967296ms * DWORD_TO_UDINT(periods);
T_PLC_MS := TIME_TO_DWORD(tx);

END_FUNCTION
