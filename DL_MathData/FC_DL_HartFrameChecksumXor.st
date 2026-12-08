(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartFrameChecksumXor
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 纵向校验（XOR）：从定界符起、到校验字节前一字节，全部逐字节异或。
 *   短帧 6 字节、长帧 20~24 字节都适用。干扰常把数据位翻一位而校验恰好
 *   也能自洽的概率很低，所以 XOR 虽弱，仍是 HART 唯一可用的帧完整性判据。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 通信协议（HCF_SPEC-13）纵向校验和（XOR）定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 最多 6 个输入字节（短帧足用；长帧由上层分段累加后传 byAcc）
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byB0..byB5 : BYTE                  ｜ 帧字节序列（未用字节置 0）
// [IN  ] nLen       : INT                   ｜ 参与异或的字节数 [1~6]
// [IN  ] byAcc      : BYTE                  ｜ 已累加的中间结果（长帧分段用）
// [IN  ] byRx       : BYTE                  ｜ 收到的校验字节
// [OUT ] byCalc     : BYTE                  ｜ 计算出的校验字节
// [OUT ] bMatch     : BOOL                  ｜ TRUE = 与收到的一致
// 计算口径 / formula:
//   acc = byAcc XOR b0 XOR ... XOR b(nLen−1) ；byCalc = acc
//   比较 byCalc 与 byRx；长帧把前段结果回填 byAcc 再算后段
// 调用示例 / usage:
//   bOk := FC_DL_HartFrameChecksumXor(byB0 := 16#02, byB1 := 16#80, byB2 := 16#00,
//           byB3 := 16#00, byB4 := 16#00, byB5 := 16#00, nLen := 3, byAcc := 16#00,
//           byRx := 16#82, byCalc => byC, bMatch => bOk);
//     // 0x02^0x80^0x00 = 0x82，与收到一致
// 扫描周期 / scan: 每收一帧时一次（长帧分 4 段累加）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartFrameChecksumXor : INT
VAR_INPUT
    byB0 : BYTE;       // 字节 0
    byB1 : BYTE;       // 字节 1
    byB2 : BYTE;       // 字节 2
    byB3 : BYTE;       // 字节 3
    byB4 : BYTE;       // 字节 4
    byB5 : BYTE;       // 字节 5
    nLen : INT;        // 参与字节数
    byAcc: BYTE;       // 中间累加
    byRx : BYTE;       // 收到校验
END_VAR
VAR_OUTPUT
    byCalc : BYTE;     // 计算校验
    bMatch : BOOL;     // 一致
END_VAR
VAR
    bySum : BYTE;
END_VAR

bySum := byAcc;
byCalc := byAcc;
bMatch := FALSE;

// 段 1｜逐字节异或（按长度屏蔽未用字节）
IF nLen >= 1 THEN
    bySum := bySum XOR byB0;
END_IF;
IF nLen >= 2 THEN
    bySum := bySum XOR byB1;
END_IF;
IF nLen >= 3 THEN
    bySum := bySum XOR byB2;
END_IF;
IF nLen >= 4 THEN
    bySum := bySum XOR byB3;
END_IF;
IF nLen >= 5 THEN
    bySum := bySum XOR byB4;
END_IF;
IF nLen >= 6 THEN
    bySum := bySum XOR byB5;
END_IF;

// 段 2｜比较
byCalc := bySum;
IF byCalc = byRx THEN
    bMatch := TRUE;
END_IF;
FC_DL_HartFrameChecksumXor := BYTE_TO_INT(byCalc);

END_FUNCTION
