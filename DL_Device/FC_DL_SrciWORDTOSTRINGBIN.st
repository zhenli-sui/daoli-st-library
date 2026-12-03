(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciWORDTOSTRINGBIN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU WORD_TO_STRING_BIN ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/TO_STRING/WORD_TO_STRING_BIN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION WORD_TO_STRING_BIN : STRING
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      WORD_TO_STRING_BIN                                       
//  Author:      Thorsten Brach                                                
//  Date:        2025-02-03
//
//  Description:                                              
//    Converts a BYTE to a STRING with binary notation  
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
 /// Value to convert
 Value : WORD; 
END_VAR

  WORD_TO_STRING_BIN := '2#';
  
  IF (Value.15)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.14)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.13)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.12)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1_');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0_');
  END_IF
  
  IF (Value.11)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.10)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.09)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.08)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1_');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0_');
  END_IF
  
  IF (Value.7)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.6)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.5)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.4)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1_');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0_');
  END_IF
  
  IF (Value.3)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.2)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  IF (Value.1)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  
  IF (Value.0)
  THEN
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '1');
  ELSE
    WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, '0');
  END_IF
  
  
  WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, ' (');
  WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, WORD_TO_STRING(Value));
  WORD_TO_STRING_BIN := CONCAT(WORD_TO_STRING_BIN, ')');

END_FUNCTION
