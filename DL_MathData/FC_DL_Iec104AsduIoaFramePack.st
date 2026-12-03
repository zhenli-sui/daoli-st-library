(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec104AsduIoaFramePack
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·IEC 60870-5-104
 * 功能 (Function)       : 信息对象地址（IOA）三字节小端打包。IOA 在 IEC 104 中固定 3 字节、
 *                         低字节在前，取值 1~16777215（0 保留为"全部对象"）。用 4 字节
 *                         大端或 2 字节 IOA 都会导致对方解析出完全不同的对象地址，
 *                         且不会报错（只表现为"点了另一个点"），属静默错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-104 第 5.4 节
 *                         信息对象地址定义（3 字节，LSB first）；独立实现。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；DWORD 移位与字节截取。
 * 接口约定 (Contract)   : 入参 IOA 1~16777215；输出三字节线序 b0(LSB)~b2(MSB)。
 * 轮次 (Round)          : AUTHOR-R132 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nIoa     : DINT ｜ 信息对象地址 1~16777215
// [OUT  ] b0       : BYTE ｜ 低字节（先发）
// [OUT  ] b1       : BYTE ｜ 中字节
// [OUT  ] b2       : BYTE ｜ 高字节
// [OUT  ] bBad     : BOOL ｜ 入参非法（0 或越界）
// [RET  ] 打包成功 : BOOL
// 计算口径 / formula: b0 = ioa AND 16#FF；b1 = (ioa>>8) AND 16#FF；b2 = (ioa>>16) AND 16#FF
// 调用示例 / usage:
//   bOk := FC_DL_Iec104AsduIoaFramePack(nIoa := 16385, b0 => nB0, b1 => nB1,
//   b2 => nB2, bBad => bB);   // 16385 → 16#01 16#40 16#00
// 扫描周期 / scan:  事件触发（每帧组包时调用）
// 运行环境 / env:   IEC 61131-3 标准 ST；IOA=0 判非法（标准保留给全部对象）
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期核对）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec104AsduIoaFramePack : BOOL
VAR_INPUT
    nIoa : DINT;    // 信息对象地址 / Information object address
END_VAR
VAR_OUTPUT
    b0   : BYTE;    // 低字节 / Low byte
    b1   : BYTE;    // 中字节 / Middle byte
    b2   : BYTE;    // 高字节 / High byte
    bBad : BOOL;    // 入参非法 / Bad input
END_VAR
VAR
    dwIoa : DWORD;  // 地址转无符号 / Address as unsigned
END_VAR
VAR CONSTANT
    DL_IOA_MAX : DINT := 16777215;   // 3 字节上限 / 3-byte ceiling
END_VAR

FC_DL_Iec104AsduIoaFramePack := FALSE;
b0 := 0;
b1 := 0;
b2 := 0;
bBad := FALSE;

IF (nIoa <= 0) OR (nIoa > DL_IOA_MAX) THEN
    bBad := TRUE;
    RETURN;
END_IF;

dwIoa := DINT_TO_DWORD(nIoa);
b0 := DWORD_TO_BYTE(dwIoa);
b1 := DWORD_TO_BYTE(SHR(dwIoa, 8));
b2 := DWORD_TO_BYTE(SHR(dwIoa, 16));

FC_DL_Iec104AsduIoaFramePack := TRUE;
END_FUNCTION
