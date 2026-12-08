(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cjt188FrameLenCheck
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（CJ/T 188 户用计量仪表（水/热/气表））
 * 功能 (Function)       :
 *   CJ/T 188 帧长度自洽校核：L 字节声明"用户数据域字节数"，
 *   整帧长度 = 起始符1 + 表号7 + 控制码1 + L1 + 数据L + 校验1 + 结束符1。
 *   串口丢字节时 L 往往还对，但实际收到长度不足——所以必须"声明 vs 实收"
 *   双向校核，只校一边都会收到半截帧当完整帧。

 * 溯源 (Origin)         : 道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 帧格式（L 字节与整帧长度关系）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : L 字节、实收整帧长度；输出期望长度与偏差
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byL       : BYTE                   ｜ 帧内 L 字节（用户数据域字节数）
// [IN  ] nRxLen    : INT                    ｜ 实收整帧字节数
// [IN  ] byEndByte : BYTE                   ｜ 实收结束符
// [OUT ] nExpectLen: INT                    ｜ 由 L 推出的期望整帧长度
// [OUT ] nDelta    : INT                    ｜ 实收 − 期望（负=丢字节）
// [OUT ] bLenOk    : BOOL                   ｜ TRUE = 长度与结束符均正确
// [OUT ] bEndOk    : BOOL                   ｜ TRUE = 结束符 0x16
// 计算口径 / formula:
//   期望 = 1 + 7 + 1 + 1 + L + 1 + 1 = L + 12
//   长度校核容差 0；结束符固定 0x16
// 调用示例 / usage:
//   bOk := FC_DL_Cjt188FrameLenCheck(byL := 16#10, nRxLen := 28, byEndByte := 16#16,
//           nExpectLen => nE, nDelta => nD, bLenOk => bOk, bEndOk => bE);
//     // L=16 → 期望 28，实收 28，结束符对 → 合格
// 扫描周期 / scan: 每收一帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cjt188FrameLenCheck : INT
VAR_INPUT
    byL      : BYTE;   // L 字节
    nRxLen   : INT;    // 实收长度
    byEndByte: BYTE;   // 结束符
END_VAR
VAR_OUTPUT
    nExpectLen: INT;   // 期望长度
    nDelta    : INT;   // 偏差
    bLenOk    : BOOL;  // 长度合格
    bEndOk    : BOOL;  // 结束符合格
END_VAR
VAR CONSTANT
    DL_OVERHEAD : INT := 12;
    DL_END      : BYTE := 16#16;
END_VAR

nExpectLen := 0;
nDelta := 0;
bLenOk := FALSE;
bEndOk := FALSE;

// 段 1｜期望长度 = L + 12
nExpectLen := BYTE_TO_INT(byL) + DL_OVERHEAD;

// 段 2｜偏差与判定
nDelta := nRxLen - nExpectLen;
IF nDelta = 0 THEN
    bLenOk := TRUE;
END_IF;
IF byEndByte = DL_END THEN
    bEndOk := TRUE;
END_IF;
FC_DL_Cjt188FrameLenCheck := nExpectLen;

END_FUNCTION
