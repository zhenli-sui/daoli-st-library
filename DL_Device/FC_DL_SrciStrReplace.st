(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciStrReplace
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU StrReplace ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/String/StrReplace.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
/// Returns a given string where a given substing is replaced by another substring
FUNCTION StrReplace : STRING(255)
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
  Str      : STRING(255);
  /// sub string with the old characters
  SubStr1  : STRING(255);
  /// sub string with the new characters
  SubStr2  : STRING(255);
END_VAR

  WHILE (FIND(Str, SubStr1) > 0)
  DO  
    Str := Replace(Str, SubStr2, LEN(SubStr1), FIND(Str, SubStr1)); 
  END_WHILE
  
  StrReplace := Str;

END_FUNCTION
