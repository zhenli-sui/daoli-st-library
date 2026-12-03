(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SrciTIMETOIECTIME
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU TIME_TO_IEC_TIME ｜ License MIT
 *                         来源文件：RobotLibrary/Library/Functions/Convert/DT/TIME_TO_IEC_TIME.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION TIME_TO_IEC_TIME : IEC_TIME
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      TIME_TO_IEC_TIME                                       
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
  Value : TOD;
END_VAR

  TIME_TO_IEC_TIME := Value;

END_FUNCTION
