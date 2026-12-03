(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciTURNTOSIGNMAGNITUDE
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU TURN_TO_SIGN_MAGNITUDE ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/Misc/TURN_TO_SIGN_MAGNITUDE.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TURN_TO_SIGN_MAGNITUDE : BYTE
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      TURN_TO_SIGN_MAGNITUDE
//  Author:      Thorsten Brach                                                
//  Date:        2026-10-09
//
//  Description:                                              
//    ST-FIX F3: turn number -> sign + magnitude (spec 5.5.4.4, tables 5-24..5-26)
//                                                                           
//  Copyright: 
//    (C) 2026 Thorsten Brach. All rights reserved                                                                                                                                            
//             Licensed under the MIT License.
//                                                                           
//  Disclaimer:                                                                           
//    This project is provided without any guarantee and can be used for   
//    private and commercial purposes. Any use is at the user’s 
//    own risk and responsibility.
//
// -------------------------------------------------------------------------
VAR_INPUT
  /// Turn number
  Turns : SINT;
  /// Number of value bits (3 for J1..J6, 7 for E1), the sign is the next bit
  Bits  : USINT;
END_VAR
VAR
  /// Sign bit
  _signBit : BYTE;
  /// Largest magnitude
  _max     : INT;
  /// Magnitude
  _abs     : INT;
END_VAR

  _signBit := SHL(BYTE#1, Bits);
  _max     := BYTE_TO_INT(_signBit) - 1;
  _abs     := ABS(SINT_TO_INT(Turns));
  
  // out of range -> clamp
  IF ( _abs > _max )
  THEN
    _abs := _max;
  END_IF
  
  TURN_TO_SIGN_MAGNITUDE := INT_TO_BYTE(_abs);
  
  IF ( Turns < 0 )
  THEN
    TURN_TO_SIGN_MAGNITUDE := TURN_TO_SIGN_MAGNITUDE OR _signBit;
  END_IF

END_FUNCTION
