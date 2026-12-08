(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciCombineHalfSints
 * 所属子库 (Sublibrary) : DL_Motion ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU COMBINEHALFSINTS ｜ License MIT
 *                         来源文件：SRCI_CLIENT_PLC-main/RobotLibrary/Library/Functions/Convert/Misc/CombineHalfSints.st
 * 装配说明 (Assembly)   : 声明+实现体合一；内联所需 DUT 0 个（已改名）；依赖件：TURN_TO_SIGN_MAGNITUDE
 * 适配范围 (Scope)      : 仅命名规范化、去 {attribute}、去 CONSTANT；算法体保持上游原样
 * 质量 (Quality)        : T1（溯源+参数名可读；参数说明与示例待 MAINTAIN 班补）
 * 轮次 (Round)          : IMPORT-v2 ｜ 免责 (Notice) : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_SrciCombineHalfSints : USINT
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      FC_DL_SrciCombineHalfSints                                       
//  Author:      Thorsten Brach                                                
//  Date:        2025-02-02
//
//  Description:                                              
//   
//                                                                           
//  Copyright: 
//    (C) 2025 Thorsten Brach. All rights reserved                                                                                                                                            
//             Licensed under the MIT License.
//                                                                           
//  Disclaimer:                                                                           
//    This project is provided without any guarantee and can be used for   
//    private and commercial purposes. Any use is at the user’s 
//    own risk and responsibility.
//
// -------------------------------------------------------------------------
VAR_INPUT
  /// Half-Sint to add to the upper 4 Bit
  HalfSintHi : SINT;
  /// Half-Sint to add to the lower 4 Bit
  HalfSintLo : SINT;
END_VAR

  // ST-FIX F60: sign + magnitude nibbles (bits 0..2 value, bit 3 sign), HalfSintHi in bits 4..7
  FC_DL_SrciCombineHalfSints := BYTE_TO_USINT( SHL(TURN_TO_SIGN_MAGNITUDE(Turns := HalfSintHi, Bits := 3), 4)
                                  OR     TURN_TO_SIGN_MAGNITUDE(Turns := HalfSintLo, Bits := 3) );

END_FUNCTION
