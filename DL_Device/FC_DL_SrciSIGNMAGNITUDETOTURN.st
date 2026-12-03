(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciSIGNMAGNITUDETOTURN
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU SIGN_MAGNITUDE_TO_TURN ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/Misc/SIGN_MAGNITUDE_TO_TURN.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION SIGN_MAGNITUDE_TO_TURN : SINT
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      SIGN_MAGNITUDE_TO_TURN
//  Author:      Thorsten Brach                                                
//  Date:        2026-10-09
//
//  Description:                                              
//    ST-FIX F3: sign + magnitude -> turn number (spec 5.5.4.4, tables 5-24..5-26)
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
  /// Coded value
  Value : BYTE;
  /// Number of value bits (3 for J1..J6, 7 for E1), the sign is the next bit
  Bits  : USINT;
END_VAR
VAR
  /// Sign bit
  _signBit : BYTE;
  /// Mask of the value bits
  _mask    : BYTE;
END_VAR

  _signBit := SHL(BYTE#1, Bits);
  _mask    := INT_TO_BYTE(BYTE_TO_INT(_signBit) - 1);
  
  SIGN_MAGNITUDE_TO_TURN := BYTE_TO_SINT(Value AND _mask);
  
  IF ( ( Value AND _signBit ) <> 0 )
  THEN
    SIGN_MAGNITUDE_TO_TURN := -1 * SIGN_MAGNITUDE_TO_TURN;
  END_IF

END_FUNCTION
