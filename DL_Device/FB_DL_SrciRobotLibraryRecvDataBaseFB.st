(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SrciRobotLibraryRecvDataBaseFB
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/ThorstenBrach/SRCI_CLIENT_PLC ｜ 原 POU RobotLibraryRecvDataBaseFB ｜ License MIT
 *                         来源文件：RobotLibrary/Library/POUs/_internal/Recv/RobotLibraryRecvDataBaseFB.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Srci
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION_BLOCK RobotLibraryRecvDataBaseFB
// ------------------------------------------------------------------------- 
//  SRCI Robot Library                                                
// ------------------------------------------------------------------------- 
//                                                                           
//  Object:      RobotLibraryRecvDataFB                                       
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
  /// Payload length
  PayloadLen : UDINT;
  /// Payload pointer
  PayloadPtr : DINT;
END_VAR

VAR
  /// internal pointer to payload 
  pPayload : POINTER TO BYTE;
  /// Size of the payload buffer, set in UpdatePointer (ST-FIX F22)
  _payloadSize : UDINT;
END_VAR

END_FUNCTION_BLOCK
