(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciCombineHalfBytes
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU CombineHalfBytes ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/Misc/CombineHalfBytes.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION CombineHalfBytes : USINT
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      CombineHalfBytes                                       
//  Author:      Thorsten Brach                                                
//  Date:        2024-06-01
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
  /// Half-Byte to add to the upper 4 Bit
  HalfByteHi : BYTE;
  /// Half-Byte to add to the lower 4 Bit
  HalfByteLo : BYTE;
END_VAR

  // merage ParSeq and Priority to combined variable
  CombineHalfBytes.0 := HalfByteLo.0;
  CombineHalfBytes.1 := HalfByteLo.1;
  CombineHalfBytes.2 := HalfByteLo.2;
  CombineHalfBytes.3 := HalfByteLo.3;
  
  CombineHalfBytes.4 := HalfByteHi.0;
  CombineHalfBytes.5 := HalfByteHi.1;
  CombineHalfBytes.6 := HalfByteHi.2;
  CombineHalfBytes.7 := HalfByteHi.3;

END_FUNCTION
