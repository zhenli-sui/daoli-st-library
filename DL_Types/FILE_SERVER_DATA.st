(*==============================================================================
 * 组件名称 (Component)  : FILE_SERVER_DATA
 * 所属子库 (Sublibrary) : DL_Types ｜ 类型 (Type) : DUT
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ License OSCAT-Custom
 *                         来源文件：OSCAT_NETWORK_LIB/Archive/net135/codesys_network_135.lib
 * 适配范围 (Scope)      : 类型声明；结构与维度按上游权威定义，oscat_ 前缀别名为长度/维度特化
 * 质量 (Quality)        : T2（定义与上游一致；已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
TYPE FILE_SERVER_DATA :
STRUCT
	FSD : FILE_PATH_DATA;
	FILE_SIZE : UDINT;
	FILE_OPEN : BOOL;
	FILE_DATA : STRING[250];
	FILE_ERR : BOOL;
	FILE_EOF : BOOL;
END_STRUCT
END_TYPE
