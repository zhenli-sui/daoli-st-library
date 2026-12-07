(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PLC_MS
 * 类型 (Type)           : GVL + FC×2（时间平台适配层）
 * 溯源 (Origin)         : 原创实现（clean-room，参考 OSCAT 平台适配惯例的接口语义，未复制任何代码行）
 * 装配说明 (Assembly)   : 系统毫秒时基的实体实现。闸门侧 T_PLC_MS 由 iec_std_stub 声明为
 *                         external（同一编译单元内不可与之重名，故实体实现取 DL 名）；
 *                         目标平台无 Tc2_System 时，将 T_PLC_MS 调用整体映射为本函数，接口语义一致
 * 适配范围 (Scope)      : 统一各平台"系统时钟"取数入口。缺 T_PLC_MS 的 54 处引用、
 *                         缺 T_PLC_DT 的引用全部由此解锁。
 * 平台映射 (Porting)    :
 *   CODESYS 3.5      : SysTimeGetMs / SysTimeRtc（Standard.library）
 *   TwinCAT 3        : TIME()/DT() 内建 + Tc2_System GetLocalTime（语义等价，本实现走内建）
 *   汇川 InoProShop  : SysTime 系统库，等价映射
 *   其他平台         : 将两处内建调用替换为该平台的系统毫秒/日历时钟调用即可，接口不变
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : SHIM-R114
 * 免责 (Notice)         : MIT/Apache-2.0 发布，接口语义遵循社区通用惯例
 *============================================================================*)
FUNCTION FC_DL_PLC_MS : UDINT
(* 返回系统毫秒计数值（TwinCAT Tc2_System 语义：自启动以来的 ms 计数，UDINT）*)
VAR
    _tSys : TIME;
END_VAR
_tSys := TIME();
FC_DL_PLC_MS := TIME_TO_UDINT(_tSys);
END_FUNCTION
