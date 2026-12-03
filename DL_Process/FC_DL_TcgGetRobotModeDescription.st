(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TcgGetRobotModeDescription
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/TcOpenGroup/TcOpen ｜ 原 POU GetRobotModeDescription ｜ License MIT
 *                         来源文件：src/TcoUrRobotics/src/XaeTcoUrRobotics/TcoUrRobotics/POUs/GetRobotModeDescription.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(1) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Tcg
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
{attribute 'qualified_only'}
{attribute 'strict'}
TYPE
    eTcoUrRoboticsRobotMode :
    (

        DISCONNECTED := 0,
        SAFETY := 1,
        BOOTING := 2,
        POWER_OFF := 3,
       	POWER_ON := 4,
        IDLE := 5,
        BACKDRIVE := 6,
        RUNNING := 7,
        UPDATING_FIRMWARE := 8
    );
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] inMode             : USINT ｜ 原文无注
// [RET  ] <return>           : eTcoUrRoboticsRobotMode
// 依据 / source: 上游文档 https://github.com/TcOpenGroup/TcOpen（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  r := GetRobotModeDescription(inMode := 1);
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION GetRobotModeDescription : eTcoUrRoboticsRobotMode
VAR_INPUT
	inMode:USINT;
END_VAR
VAR
	retVal: eTcoUrRoboticsRobotMode;
END_VAR
CASE inMode OF
    0: retVal := eTcoUrRoboticsRobotMode.DISCONNECTED;
    1: retVal := eTcoUrRoboticsRobotMode.SAFETY;
    2: retVal := eTcoUrRoboticsRobotMode.BOOTING;
    3: retVal := eTcoUrRoboticsRobotMode.POWER_OFF;
    4: retVal := eTcoUrRoboticsRobotMode.POWER_ON;
    5: retVal := eTcoUrRoboticsRobotMode.IDLE;
    6: retVal := eTcoUrRoboticsRobotMode.BACKDRIVE;
    7: retVal := eTcoUrRoboticsRobotMode.RUNNING;
	8: retVal:=eTcoUrRoboticsRobotMode.UPDATING_FIRMWARE;
END_CASE
GetRobotModeDescription:=retVal;
END_FUNCTION
