(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Cjt188FrameChecksum
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（CJ/T 188 户用计量仪表（水/热/气表））
 * 功能 (Function)       :
 *   CJ/T 188 帧校验和：从起始符 0x68 起、到校验字节前一字节，逐字节累加
 *   后取模 256。与 HART 的 XOR 不同，这里是算术和——干扰导致"两字节同时
 *   一增一减"时算术和会抵消，所以本件同时输出与前一帧的差值，供上层做
 *   帧重复/粘连的辅助判断。

 * 溯源 (Origin)         : 道莅自研 · 依据 CJ/T 188.1 户用计量仪表数据传输技术条件 帧校验和（累加和取模 256）定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 累加和（分段传入）、实测校验字节、上一帧校验值
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] bySumPrev : BYTE                   ｜ 前段累加结果（首段置 0x68）
// [IN  ] byDataSum : BYTE                   ｜ 本段数据域累加（模 256 后）
// [IN  ] byRx      : BYTE                   ｜ 收到的校验字节
// [IN  ] byRxPrev  : BYTE                   ｜ 上一帧校验值（辅助判重）
// [OUT ] byCalc    : BYTE                   ｜ 计算校验和
// [OUT ] bMatch    : BOOL                   ｜ TRUE = 与收到一致
// [OUT ] bSameAsPrev: BOOL                  ｜ TRUE = 与上一帧校验相同（疑似重复帧）
// 计算口径 / formula:
//   byCalc = (bySumPrev + byDataSum) mod 256 ；比较 byCalc 与 byRx
//   判重只看校验值相同，仅作提示，不作结论
// 调用示例 / usage:
//   bM := FC_DL_Cjt188FrameChecksum(bySumPrev := 16#68, byDataSum := 16#20,
//           byRx := 16#88, byRxPrev := 16#88,
//           byCalc => byC, bMatch => bM, bSameAsPrev => bS);
//     // 0x68+0x20 = 0x88，一致；与上一帧同名 → 疑似重复
// 扫描周期 / scan: 每收一帧时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Cjt188FrameChecksum : INT
VAR_INPUT
    bySumPrev: BYTE;   // 前段累加
    byDataSum: BYTE;   // 本段累加
    byRx     : BYTE;   // 收到校验
    byRxPrev : BYTE;   // 上帧校验
END_VAR
VAR_OUTPUT
    byCalc     : BYTE; // 计算校验
    bMatch     : BOOL; // 一致
    bSameAsPrev: BOOL; // 疑似重复
END_VAR
VAR CONSTANT
    DL_256 : INT := 256;
END_VAR
VAR
    nSum : INT;
END_VAR

byCalc := 16#00;
bMatch := FALSE;
bSameAsPrev := FALSE;

// 段 1｜累加取模
nSum := BYTE_TO_INT(bySumPrev) + BYTE_TO_INT(byDataSum);
nSum := nSum - (nSum / DL_256) * DL_256;
byCalc := INT_TO_BYTE(nSum);

// 段 2｜比对与判重提示
IF byCalc = byRx THEN
    bMatch := TRUE;
END_IF;
IF byCalc = byRxPrev THEN
    bSameAsPrev := TRUE;
END_IF;
FC_DL_Cjt188FrameChecksum := BYTE_TO_INT(byCalc);

END_FUNCTION
