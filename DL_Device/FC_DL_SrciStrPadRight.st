(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciStrPadRight
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU StrPadRight ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/String/StrPadRight.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
/// Returns the given string, filled up on the right side to the given total length with the given substring
FUNCTION StrPadRight : STRING(255)
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      SwapBytes                                       
//  Author:      Thorsten Brach                                                
//  Date:        2024-12-18
//
//  Description:                                              
//   
//                                                                           
//  Copyright: 
//    (C) 2024 Thorsten Brach. All rights reserved                                                                                                                                            
//             Licensed under the MIT License.
//                                                                           
//  Disclaimer:                                                                           
//    This project is provided without any guarantee and can be used for   
//    private and commercial purposes. Any use is at the user’s 
//    own risk and responsibility.
//
// -------------------------------------------------------------------------
VAR_INPUT
  /// content string
  Str    : STRING(255);
  /// sub string
  SubStr : STRING(255);
  /// Length
  Length : INT; 
END_VAR

  WHILE(LEN(Str) < Length)
  DO
   Str := CONCAT(Str, SubStr);
  END_WHILE
  
  StrPadRight := Str;

END_FUNCTION
