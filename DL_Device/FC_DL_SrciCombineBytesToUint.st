(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciCombineBytesToUint
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU CombineBytesToUint ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/Misc/CombineBytesToUint.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CombineBytesToUint : UINT
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      CombineBytes                                       
//  Author:      Thorsten Brach                                                
//  Date:        2024-09-03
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
  /// Byte to add as high byte
  HiByte : BYTE;
  /// Byte to add as low byte
  LoByte : BYTE;
END_VAR

  CombineBytesToUint.0  := LoByte.0;
  CombineBytesToUint.1  := LoByte.1;
  CombineBytesToUint.2  := LoByte.2;
  CombineBytesToUint.3  := LoByte.3;
  CombineBytesToUint.4  := LoByte.4;
  CombineBytesToUint.5  := LoByte.5;
  CombineBytesToUint.6  := LoByte.6;
  CombineBytesToUint.7  := LoByte.7;
  
  CombineBytesToUint.8  := HiByte.0;
  CombineBytesToUint.9  := HiByte.1;
  CombineBytesToUint.10 := HiByte.2;
  CombineBytesToUint.11 := HiByte.3;
  CombineBytesToUint.12 := HiByte.4;
  CombineBytesToUint.13 := HiByte.5;
  CombineBytesToUint.14 := HiByte.6;
  CombineBytesToUint.15 := HiByte.7;

END_FUNCTION
