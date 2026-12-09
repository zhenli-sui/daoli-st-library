(*==============================================================================
 * 组件名称 (Component)  : CONSTANTS_LANGUAGE
 * 所属子库 (Sublibrary) : DL_Types ｜ 类型 (Type) : DUT
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ License OSCAT-Custom
 *                         来源文件：OSCAT_BASIC_LIB/ARCHIVE/rel336/oscat_basic_336.lib
 * 适配范围 (Scope)      : 类型声明；结构与维度按上游权威定义，oscat_ 前缀别名为长度/维度特化
 * 质量 (Quality)        : T2（定义与上游一致；已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
TYPE CONSTANTS_LANGUAGE :
STRUCT
	DEFAULT : INT := 1;
	LMAX : INT := 3;
	WEEKDAYS : ARRAY[1..3, 1..7] OF STRING[10];
	WEEKDAYS2 : ARRAY[1..3, 1..7] OF STRING[2];
	MONTHS : ARRAY[1..3, 1..12] OF STRING[10];
	MONTHS3 : ARRAY[1..3, 1..12] OF STRING[3];
	DIRS : ARRAY[1..3, 0..15] OF STRING[3];
END_STRUCT
END_TYPE
