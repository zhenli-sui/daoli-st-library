(*==============================================================================
 * 组件名称 (Component)  : FB_DL_CFSTConveyorDrive
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/ControlForge-Systems/controlforge-structured-text ｜ 原 POU ConveyorDrive ｜ License MIT
 *                         来源文件：manual-tests/rename/cross-file-rename-fb.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-CFST
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
(* Manual test: Cross-file rename — FB definition file
   Pair with cross-file-rename-main.st in the same folder.

   SETUP
   -----
   1. Open BOTH this file and cross-file-rename-main.st in VS Code.
   2. The workspace indexer will index both on open.

   TEST A — Rename the FB type from its definition
   ------------------------------------------------
   1. Place cursor on "ConveyorDrive" below (line: FUNCTION_BLOCK ConveyorDrive).
   2. Press F2.
   3. Type "ConveyorMotor" and confirm.
   EXPECTED
   - This file: "ConveyorDrive" is renamed in the FUNCTION_BLOCK header.
   - cross-file-rename-main.st: the VAR declaration "drive : ConveyorDrive;"
     and any other occurrences of ConveyorDrive are also renamed.

   TEST B — Rename the FB type from its usage in main file
   --------------------------------------------------------
   1. Open cross-file-rename-main.st.
   2. Place cursor on "ConveyorDrive" in the VAR block.
   3. Press F2, type "ConveyorMotor".
   EXPECTED — same as TEST A. *)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] enable             : BOOL ｜ 原文无注
// [IN   ] setSpeed           : REAL ｜ 原文无注
// [OUT  ] running            : BOOL ｜ 原文无注
// [OUT  ] fault              : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/ControlForge-Systems/controlforge-structured-text（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  ConveyorDrive(enable := TRUE, setSpeed := 1.0);
//   输出 running、fault 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK ConveyorDrive
VAR_INPUT
    enable  : BOOL;
    setSpeed : REAL;
END_VAR
VAR_OUTPUT
    running : BOOL;
    fault   : BOOL;
END_VAR
VAR
    _speed : REAL;
END_VAR
    IF enable THEN
        _speed  := setSpeed;
        running := TRUE;
        fault   := FALSE;
    ELSE
        running := FALSE;
    END_IF

END_FUNCTION_BLOCK
