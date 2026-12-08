(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BasgCHTTPMESSAGE
 * 所属子库 (Sublibrary) : DL_Device ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/BASG-Support/TwinCAT_3_Lib ｜ 原 POU C_HTTP_MESSAGE ｜ License MIT
 *                         来源文件：TwinCAT_3_Lib-master/TwinCAT 3/TwinCAT 3/Stream_lib/Base Component/Class/HTTP/Message/Base/C_HTTP_MESSAGE.TcPOU
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 1 个（已改名）；依赖件：-
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE E_HTTP_CONNECTION :
(
	E_CONNECTION_CLOSE := 0,
	E_CONNECTION_KEEP_ALIVE
);
END_TYPE


FUNCTION_BLOCK FB_DL_BasgCHTTPMESSAGE
VAR_INPUT
END_VAR
VAR_OUTPUT
END_VAR
VAR
	//General header
		_CONNECTION 		: E_HTTP_CONNECTION;
	(*
		_CACHE_CONTROL		: STRING(255);
		_DATE 				: STRING(255);
		_PRAGMA				: STRING(255);
		_TRAILER 			: STRING(255);
		_TRANSFER_ENCODING	: STRING(255);
		_UPGRADE 			: STRING(255);
		_VIA 				: STRING(255);
		_WARNING 			: STRING(255);
	*)
	//Entity header
		_CONTENT_LENGTH		: UDINT;
	(*
		_ALLOW				: STRING(255);
		_CONTENT_ENCODING 	: STRING(255);
		_CONTENT_LANGUAGE 	: STRING(255);
		_CONTENT_MD5		: STRING(255);
		_CONTENT_TYPE		: STRING(255);
		_EXPIRES			: STRING(255);
		_LAST_MODIFIED		: STRING(255);
	*)
END_VAR

END_FUNCTION_BLOCK

