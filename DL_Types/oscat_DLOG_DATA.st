(*==============================================================================
 * 组件名称 (Component)  : oscat_DLOG_DATA
 * 所属子库 (Sublibrary) : DL_Types ｜ 类型 (Type) : DUT
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ License OSCAT-Custom
 *                         来源文件：oscat_basic_336.lib / codesys_network_135.lib 权威定义 DLOG_DATA
 * 适配范围 (Scope)      : 类型声明；权威定义逐字展开（RuSTy 下「别名指向具名类型」会致字段解析失败）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
TYPE oscat_DLOG_DATA :
STRUCT
	STORE_TYPE : BYTE;
	ADD_COM : INT;
	ADD_DATA_REQ : BOOL;
	CLOCK_TRIG : BOOL;
	ID_MAX : USINT;
	DTI : DT;
	UCB : UNI_CIRCULAR_BUFFER_DATA;
	LOAD_TIME_MAX : TIME;
	NEW_FILE : STRING[250];
	NEW_FILE_SIZE : UDINT;
	NEW_FILE_RTRIG : BOOL;
END_STRUCT
END_TYPE
