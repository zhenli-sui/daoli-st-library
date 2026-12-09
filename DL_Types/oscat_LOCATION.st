(*==============================================================================
 * 组件名称 (Component)  : oscat_LOCATION
 * 所属子库 (Sublibrary) : DL_Types ｜ 类型 (Type) : DUT
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ License OSCAT-Custom
 *                         来源文件：oscat_basic_336.lib 权威 CONSTANTS_LOCATION + oscat_ 前缀别名规则
 * 适配范围 (Scope)      : 类型声明；成员与维度按上游权威定义（展开为完整 STRUCT，非类型别名——
 *                         RuSTy 对「别名指向结构体」的字段解析会失败）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
TYPE oscat_LOCATION :
STRUCT
	DEFAULT : INT := 1;
	LMAX : INT := 5;
	LANGUAGE : ARRAY[1..5] OF INT;
END_STRUCT
END_TYPE
