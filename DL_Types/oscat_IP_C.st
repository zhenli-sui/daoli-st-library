(*==============================================================================
 * 组件名称 (Component)  : oscat_IP_C
 * 所属子库 (Sublibrary) : DL_Types ｜ 类型 (Type) : DUT
 * 溯源 (Origin)         : 开源导入 · https://github.com/eclipse-oscat/oscat-libs-archive ｜ License OSCAT-Custom
 *                         来源文件：oscat_basic_336.lib / codesys_network_135.lib 权威定义 IP_C
 * 适配范围 (Scope)      : 类型声明；权威定义逐字展开（RuSTy 下「别名指向具名类型」会致字段解析失败）
 * 质量 (Quality)        : T2（已随 R172 闭包联编验证）
 * 轮次 (Round)          : R172-OSCATDUT ｜ 免责 (Notice) : 版权归上游作者，按 OSCAT-Custom 条款使用
 *============================================================================*)
(* OSCAT 署名（许可 1.2 强制）：本件源自 OSCAT 库，OSCAT - www.oscat.de ；再分发须免费并保留本署名。 *)
TYPE oscat_IP_C :
STRUCT
	C_MODE : BYTE;
	C_PORT : WORD;
	C_IP : DWORD;
	C_STATE : BYTE;
	C_ENABLE : BOOL;
	R_OBSERVE : BOOL;
	TIME_RESET : BOOL;
	ERROR : DWORD;
	ERROR_COUNT : BYTE;
	S_BUF : NETWORK_BUFFER;
	R_BUF : NETWORK_BUFFER;
	TIMER : TIME;
	DATA_RECEIVED : BOOL;
	DATA_SENT : BOOL;
	S_DATA_SIZE : UINT;
	R_DATA_SIZE : UINT;
	S_COUNT : UDINT;
	R_COUNT : UDINT;
	S_TIMEOUT : TIME;
	R_TIMEOUT : TIME;
	S_RESET : BOOL;
	R_RESET : BOOL;
END_STRUCT
END_TYPE
