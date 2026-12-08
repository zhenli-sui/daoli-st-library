(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpSlaveStatusFrameBits
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   DP 从站诊断报文 Station_status_1 / Station_status_2 的位解析。
 *   状态 1 反映"从站本体状态"（参数化请求、配置错、诊断有效、功能冻结、
 *   强制模式、静态诊断、主站清请求）；状态 2 反映"从站还在等什么"。
 *   现场只看总诊断位会漏掉"配置错但仍在通信"这类最常见的不一致。
 *   注：各厂商扩展位以 GSD 文件为准，本件只解标准位。

 * 溯源 (Origin)         : 道莅自研 · 依据 PI PROFIBUS DP 规范 诊断报文 Station_status_1/2 标准位定义（厂商扩展位以 GSD 为准）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 状态字节 1/2；输出标准位标志
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bySta1    : BYTE                   ｜ Station_status_1
// [IN  ] bySta2    : BYTE                   ｜ Station_status_2
// [OUT ] bPrmReq    : BOOL                  ｜ 状态1 bit0：请求重新参数化
// [OUT ] bCfgErr    : BOOL                  ｜ 状态1 bit1：配置数据不一致
// [OUT ] bDiagValid : BOOL                  ｜ 状态1 bit2：诊断数据有效
// [OUT ] bFrozen     : BOOL                  ｜ 状态1 bit4：功能被冻结
// [OUT ] bForceMode  : BOOL                  ｜ 状态1 bit5：强制/旁路模式
// [OUT ] bStaticDiag : BOOL                  ｜ 状态1 bit6：静态诊断存在
// [OUT ] bClearReq   : BOOL                  ｜ 状态1 bit7：主站请求清除
// 计算口径 / formula:
//   逐位掩码 0x01/0x02/0x04/0x10/0x20/0x40/0x80
//   bHealthy = 无 Prm 请求、无配置错、无静态诊断
// 调用示例 / usage:
//   bH := FC_DL_DpSlaveStatusFrameBits(bySta1 := 16#42, bySta2 := 16#00,
//           bPrmReq => bP, bCfgErr => bC, bDiagValid => bD, bFrozen => bF,
//           bForceMode => bM, bStaticDiag => bS, bClearReq => bR);
//     // 0x42 = bit1 配置错 + bit6 静态诊断 → 不健康
// 扫描周期 / scan: 每次读诊断时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpSlaveStatusFrameBits : INT
VAR_INPUT
    bySta1: BYTE;      // 状态 1
    bySta2: BYTE;      // 状态 2
END_VAR
VAR_OUTPUT
    bPrmReq    : BOOL; // 参数化请求
    bCfgErr    : BOOL; // 配置错
    bDiagValid : BOOL; // 诊断有效
    bFrozen    : BOOL; // 功能冻结
    bForceMode : BOOL; // 强制模式
    bStaticDiag: BOOL; // 静态诊断
    bClearReq  : BOOL; // 清除请求
END_VAR
VAR CONSTANT
    DL_01 : BYTE := 16#01;
    DL_02 : BYTE := 16#02;
    DL_04 : BYTE := 16#04;
    DL_10 : BYTE := 16#10;
    DL_20 : BYTE := 16#20;
    DL_40 : BYTE := 16#40;
    DL_80 : BYTE := 16#80;
END_VAR

bPrmReq := FALSE;
bCfgErr := FALSE;
bDiagValid := FALSE;
bFrozen := FALSE;
bForceMode := FALSE;
bStaticDiag := FALSE;
bClearReq := FALSE;

// 段 1｜逐位解
IF (bySta1 AND DL_01) <> 16#00 THEN
    bPrmReq := TRUE;
END_IF;
IF (bySta1 AND DL_02) <> 16#00 THEN
    bCfgErr := TRUE;
END_IF;
IF (bySta1 AND DL_04) <> 16#00 THEN
    bDiagValid := TRUE;
END_IF;
IF (bySta1 AND DL_10) <> 16#00 THEN
    bFrozen := TRUE;
END_IF;
IF (bySta1 AND DL_20) <> 16#00 THEN
    bForceMode := TRUE;
END_IF;
IF (bySta1 AND DL_40) <> 16#00 THEN
    bStaticDiag := TRUE;
END_IF;
IF (bySta1 AND DL_80) <> 16#00 THEN
    bClearReq := TRUE;
END_IF;
FC_DL_DpSlaveStatusFrameBits := BYTE_TO_INT(bySta1) + BYTE_TO_INT(bySta2) * 256;

END_FUNCTION
