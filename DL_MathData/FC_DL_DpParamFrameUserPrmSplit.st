(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DpParamFrameUserPrmSplit
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（PROFIBUS DP（电报帧与 SAP））
 * 功能 (Function)       :
 *   DP 参数化报文（SAP 55）的 8 字节用户参数域拆分：
 *   字节 0/1 为看门狗因子 WD_Fact_1/2，字节 2 为最小站响应时间 Tsdr，
 *   字节 3~5 为 Ident 号，字节 6 为组标识，字节 7 为厂商特定。
 *   其中 WD_Fact_1 × WD_Fact_2 决定从站看门狗时间——这对因子填 0 会让从站
 *   立刻掉出数据交换，是调试期最容易踩的坑。

 * 溯源 (Origin)         : 道莅自研 · 依据 PI PROFIBUS DP 规范 Set_Prm 用户参数域（WD_Fact/Min_Tsdr/Ident_Number）定义
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 8 字节用户参数；输出看门狗因子、Tsdr、Ident 号
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] byP0..byP7 : BYTE                  ｜ 用户参数域 8 字节
// [OUT ] nWdgFact1  : INT                   ｜ WD_Fact_1
// [OUT ] nWdgFact2  : INT                   ｜ WD_Fact_2
// [OUT ] nMinTsdr   : INT                   ｜ 最小 Tsdr [tbit]
// [OUT ] nIdentNo   : DINT                  ｜ 设备 Ident 号（3 字节大端）
// [OUT ] nGroupId   : INT                   ｜ 组标识
// [OUT ] bWdgValid  : BOOL                  ｜ TRUE = 两个因子均 > 0
// 计算口径 / formula:
//   Ident = P3×65536 + P4×256 + P5 ；WD 时间 ≈ (Fact1 × Fact2) × 10 ms 量级
//   bWdgValid 只判因子非零（时间为 0 必掉站）
// 调用示例 / usage:
//   bV := FC_DL_DpParamFrameUserPrmSplit(byP0 := 10, byP1 := 12, byP2 := 11,
//           byP3 := 16#00, byP4 := 16#0A, byP5 := 16#C5, byP6 := 16#01, byP7 := 16#00,
//           nWdgFact1 => n1, nWdgFact2 => n2, nMinTsdr => nT, nIdentNo => nId,
//           nGroupId => nG, bWdgValid => bV);
//     // 因子 10/12 → 看门狗有效
// 扫描周期 / scan: 每次收到参数化报文时一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_DpParamFrameUserPrmSplit : INT
VAR_INPUT
    byP0: BYTE;        // 用户参数 0
    byP1: BYTE;        // 用户参数 1
    byP2: BYTE;        // 用户参数 2
    byP3: BYTE;        // 用户参数 3
    byP4: BYTE;        // 用户参数 4
    byP5: BYTE;        // 用户参数 5
    byP6: BYTE;        // 用户参数 6
    byP7: BYTE;        // 用户参数 7
END_VAR
VAR_OUTPUT
    nWdgFact1: INT;    // 看门狗因子 1
    nWdgFact2: INT;    // 看门狗因子 2
    nMinTsdr : INT;    // 最小 Tsdr
    nIdentNo : DINT;   // Ident 号
    nGroupId : INT;    // 组标识
    bWdgValid: BOOL;   // 因子有效
END_VAR
VAR
    nTmp : DINT;
END_VAR

nWdgFact1 := 0;
nWdgFact2 := 0;
nMinTsdr := 0;
nIdentNo := 0;
nGroupId := 0;
bWdgValid := FALSE;

// 段 1｜看门狗因子与 Tsdr
nWdgFact1 := BYTE_TO_INT(byP0);
nWdgFact2 := BYTE_TO_INT(byP1);
nMinTsdr := BYTE_TO_INT(byP2);

// 段 2｜Ident 号（3 字节大端）
nTmp := BYTE_TO_DINT(byP3) * 65536;
nTmp := nTmp + BYTE_TO_DINT(byP4) * 256;
nTmp := nTmp + BYTE_TO_DINT(byP5);
nIdentNo := nTmp;

// 段 3｜组标识与因子有效性
nGroupId := BYTE_TO_INT(byP6);
IF nWdgFact1 > 0 AND nWdgFact2 > 0 THEN
    bWdgValid := TRUE;
END_IF;
FC_DL_DpParamFrameUserPrmSplit := nWdgFact1 * 256 + nWdgFact2;

END_FUNCTION
