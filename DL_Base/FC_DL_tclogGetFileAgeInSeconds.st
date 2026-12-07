(*==============================================================================
 * 组件名称 (Component)  : FC_DL_tclogGetFileAgeInSeconds
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/bengeisler/TcLog ｜ 原 POU GetFileAgeInSeconds ｜ License MIT
 *                         来源文件：src/TcLogProj/TcLog/Utils/GetFileAgeInSeconds.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-tclog
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION INTERNAL GetFileAgeInSeconds : DINT
VAR_INPUT
  currentUtcTime : Tc2_Utilities.T_FILETIME;
  findFileEntry : Tc2_Utilities.ST_FindFileEntry;
END_VAR
VAR
  _timeLastWriteAccess : Tc2_Utilities.T_ULARGE_INTEGER;
  _fileTimeAsULINT : Tc2_Utilities.T_ULARGE_INTEGER;
  _fileTimeDifference : Tc2_Utilities.T_ULARGE_INTEGER;
END_VAR
VAR CONSTANT
  OneSecondInOneHundredNanoSecondsIntervals : LREAL := 1000*1000*10;
END_VAR
// Local file time
_fileTimeAsULINT.dwLowPart := currentUtcTime.dwLowDateTime;
_fileTimeAsULINT.dwHighPart := currentUtcTime.dwHighDateTime;

// Write access is UTC
_timeLastWriteAccess.dwLowPart := findFileEntry.lastWriteTime.dwLowDateTime;
_timeLastWriteAccess.dwHighPart := findFileEntry.lastWriteTime.dwHighDateTime;
_fileTimeDifference := UInt64Sub64(_fileTimeAsULINT, _timeLastWriteAccess);

GetFileAgeInSeconds := LREAL_TO_DINT(UINT64_TO_LREAL(_fileTimeDifference)/(OneSecondInOneHundredNanoSecondsIntervals));
END_FUNCTION
