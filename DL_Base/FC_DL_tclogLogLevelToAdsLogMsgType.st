(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tclogLogLevelToAdsLogMsgType
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/bengeisler/TcLog ｜ 原 POU LogLevelToAdsLogMsgType ｜ License MIT
 *                         来源文件：src/TcLogProj/TcLog/Logger/LogLevelToAdsLogMsgType.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(2) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tclog
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
/// This is the error type used in this library.
TYPE Error :
STRUCT
  /// `TRUE` signals an active error
	Active : BOOL;
  /// Error code of type `ErrorCodes`
	Code : INT;
  /// Plain text error message
	Info : Tc2_System.T_MaxString;
END_STRUCT
END_TYPE

/// Log level of message to be logged.
{attribute 'qualified_only'}
{attribute 'strict'}
{attribute 'to_string'}
TYPE LogLevels :
(
	Debug := 0,
	Information,
	Warning,
	Error,
	Fatal
);
END_TYPE

// Converts TcLog.LogLevels into Tc2_System.ADSLOG_MSGTYPEs.

FUNCTION INTERNAL LogLevelToAdsLogMsgType : DWORD
VAR_INPUT
  logLevel : LogLevels;
END_VAR
VAR
  _retVal : DWORD;
END_VAR
CASE logLevel OF
  LogLevels.Debug, LogLevels.Information:
    _retVal := Tc2_System.ADSLOG_MSGTYPE_HINT;
  LogLevels.Warning:
    _retVal := Tc2_System.ADSLOG_MSGTYPE_WARN;
  LogLevels.Error, LogLevels.Fatal:
    _retVal := Tc2_System.ADSLOG_MSGTYPE_ERROR;
  ELSE
    _retVal := Tc2_System.ADSLOG_MSGTYPE_HINT;
END_CASE

LogLevelToAdsLogMsgType := _retVal;
END_FUNCTION
