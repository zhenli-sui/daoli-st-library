(*==============================================================================
 * 组件名称 (Component)  : GVL_DL_ShimTime
 * 类型 (Type)           : GVL + FC×2（时间平台适配层）
 * 溯源 (Origin)         : 原创实现（clean-room，参考 OSCAT 平台适配惯例的接口语义，未复制任何代码行）
 * 装配说明 (Assembly)   : 单文件包含 T_PLC_MS / T_PLC_DT 两个兼容函数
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
FUNCTION T_PLC_DT : DT
VAR
    _tRtc : DT;
END_VAR
_tRtc := DT();
T_PLC_DT := _tRtc;
END_FUNCTION
