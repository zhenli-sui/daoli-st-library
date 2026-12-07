(*==============================================================================
 * 组件名称 (Component)  : FC_DL_l4tcFFUN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/mbc-engineering/log4TC ｜ 原 POU F_FUN ｜ License Apache-2.0
 *                         来源文件：source/TwinCat_Lib/log4tc/log4tc/log4Tc_Tester/POUs/F_FUN.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-l4tc
 * 免责 (Notice)         : 版权归上游作者，按 Apache-2.0 条款使用
 *============================================================================*)
FUNCTION F_FUN : BOOL
VAR_INPUT
END_VAR
VAR
	var1			: __SYSTEM.VAR_INFO;
	var2			: __SYSTEM.VAR_INFO;
	fbLog			: FB_Logger('F_FUN (Inst)');
END_VAR
VAR_STAT
	fbLog2			: FB_Logger('F_FUN (Stat)');
END_VAR
fbLog();
fbLog2();
var1 := __VARINFO(fbLog);
var2 := __VARINFO(fbLog2);

END_FUNCTION
