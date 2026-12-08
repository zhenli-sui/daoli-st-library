(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartLongFrameAddr
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 长帧地址字节解析：bit7 方向（1=主→从）、bit6 突发、低 6 位为
 *   从站轮询地址（0~63，其中 0 为广播）。主→从时低 4 位是从站地址、
 *   高 2 位（bit4/5）是主站号；从→主时低 6 位即从站地址。方向判错会把
 *   "主机号"当成"从站号"，现场表现为"能通但总读错表"。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 通信协议（HCF_SPEC-13）长帧地址字节位定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 地址字节 1 字节；输出方向、主站号、从站地址、广播标志
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byAddr    : BYTE                   ｜ 长帧地址字节
// [OUT ] bFromMaster: BOOL                  ｜ TRUE = 主→从
// [OUT ] bBurst     : BOOL                  ｜ 突发标志（bit6）
// [OUT ] nMasterNo  : INT                   ｜ 主站号 [0~15]（主→从才有效）
// [OUT ] nSlaveAddr : INT                   ｜ 从站/轮询地址 [0~63]
// [OUT ] bBroadcast : BOOL                  ｜ TRUE = 广播地址 0
// 计算口径 / formula:
//   主→从(bit7=1)：从站 = bit0..3，主站 = bit4..5
//   从→主(bit7=0)：从站 = bit0..5
//   广播：从站地址 = 0
// 调用示例 / usage:
//   nS := FC_DL_HartLongFrameAddr(byAddr := 16#85,
//           bFromMaster => bM, bBurst => bB, nMasterNo => nM, nSlaveAddr => nS, bBroadcast => bC);
//     // bit7=1 主→从，从站 5，主站 0
// 扫描周期 / scan: 每收到长帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartLongFrameAddr : INT
VAR_INPUT
    byAddr: BYTE;      // 地址字节
END_VAR
VAR_OUTPUT
    bFromMaster : BOOL; // 方向
    bBurst      : BOOL; // 突发
    nMasterNo   : INT;  // 主站号
    nSlaveAddr  : INT;  // 从站地址
    bBroadcast  : BOOL; // 广播
END_VAR
VAR CONSTANT
    DL_B7  : BYTE := 16#80;
    DL_B6  : BYTE := 16#40;
    DL_M0F : BYTE := 16#0F;
    DL_M3F : BYTE := 16#3F;
    DL_M30 : BYTE := 16#30;
END_VAR
VAR
    nRaw : INT;
END_VAR

bFromMaster := FALSE;
bBurst := FALSE;
nMasterNo := 0;
nSlaveAddr := 0;
bBroadcast := FALSE;
nRaw := BYTE_TO_INT(byAddr);

// 段 1｜方向与突发位
IF (byAddr AND DL_B7) <> 16#00 THEN
    bFromMaster := TRUE;
END_IF;
IF (byAddr AND DL_B6) <> 16#00 THEN
    bBurst := TRUE;
END_IF;

// 段 2｜地址拆分
IF bFromMaster THEN
    nSlaveAddr := BYTE_TO_INT(byAddr AND DL_M0F);
    nMasterNo := BYTE_TO_INT((byAddr AND DL_M30) / 16);
ELSE
    nSlaveAddr := BYTE_TO_INT(byAddr AND DL_M3F);
END_IF;

// 段 3｜广播
IF nSlaveAddr = 0 THEN
    bBroadcast := TRUE;
END_IF;
FC_DL_HartLongFrameAddr := nSlaveAddr;

END_FUNCTION
