(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusRegBlockMerge
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : 两段寄存器请求区间能否合并为一次批量读的判定与合并计算。现场
 *                         站表常见「A 段 40001..40010、B 段 40014..40020」这种近邻碎片，
 *                         合并成一次读可把事务数减半；本函数给出合并后的起始与数量，以及
 *                         为合并而多读的填充字数量。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 6.3/6.4 节「一次请求最多 125 个寄存器」
 *                         与批量读的事务成本模型（一次事务固定开销远大于单字传输开销）；
 *                         未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / S7-1500 直接可用；
 *                         纯整数比较与加减，零厂商方言。
 * 接口约定 (Contract)   : 任一段数量 ≤0 视为非法（bErr，原样返回 A 段）；两段端点交叠时
 *                         bOverlap=TRUE 但仍给出并集（交叠本身是站表配置缺陷，由
 *                         FC_DL_ModbusAddrRangeCheck 另行判定）；合并后数量超过 125 时
 *                         不合并（bTooLarge=TRUE），符合 Modbus 单帧上限。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nStartA : INT ｜ A 段起始偏移（PDU 内 0 基）
// [IN   ] nQtyA   : INT ｜ A 段寄存器个数，≥1
// [IN   ] nStartB : INT ｜ B 段起始偏移
// [IN   ] nQtyB   : INT ｜ B 段寄存器个数，≥1
// [IN   ] nMaxGap : INT ｜ 允许的间隙（中间可多读的填充字数），0 = 必须紧邻
// [OUT  ] nStart  : INT ｜ 合并后起始偏移
// [OUT  ] nQty    : INT ｜ 合并后寄存器个数（含填充字）
// [OUT  ] nPad    : INT ｜ 因合并而多读的填充字个数（诊断/带宽核算用）
// [OUT  ] bMerged : BOOL ｜ TRUE = 已合并为一段
// [OUT  ] bOverlap : BOOL ｜ TRUE = 两段端点交叠（站表配置疑似重复）
// [OUT  ] bTooLarge : BOOL ｜ TRUE = 合并后超 125 字上限，未合并
// [OUT  ] bErr    : BOOL ｜ TRUE = 入参非法
// [RET  ] 结果码  : INT  ｜ 0 已合并 / 1 未合并（间隙过大）/ 2 超上限未合并 / -1 入参非法
// 计算口径 / formula: lo = min(A,B) 起点，hi = max(两端终点)；可合并条件
//   hi - lo + 1 ≤ 125 且 两段间空隙 ≤ nMaxGap；nPad = 合并长度 - (qtyA + qtyB)
// 调用示例 / usage: nRc := FC_DL_ModbusRegBlockMerge(nStartA := 0, nQtyA := 10,
//   nStartB := 14, nQtyB := 7, nMaxGap := 5, nStart => nS, nQty => nQ, nPad => nP,
//   bMerged => bM);   // 返回 0，nS=0，nQ=21，nP=4
// 扫描周期 / scan:  FUNCTION 无内部状态；在站表编译期（配置装载）一次性调用并缓存结果
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusRegBlockMerge : INT
VAR_INPUT
    nStartA : INT;
    nQtyA   : INT;
    nStartB : INT;
    nQtyB   : INT;
    nMaxGap : INT;
END_VAR
VAR_OUTPUT
    nStart    : INT;
    nQty      : INT;
    nPad      : INT;
    bMerged   : BOOL;
    bOverlap  : BOOL;
    bTooLarge : BOOL;
    bErr      : BOOL;
END_VAR
VAR
    nEndA   : INT;
    nEndB   : INT;
    nLo     : INT;
    nHi     : INT;
    nGap    : INT;
    nSpan   : INT;
END_VAR

FC_DL_ModbusRegBlockMerge := -1;
nStart := nStartA;
nQty := nQtyA;
nPad := 0;
bMerged := FALSE;
bOverlap := FALSE;
bTooLarge := FALSE;
bErr := FALSE;

IF (nQtyA < 1) OR (nQtyB < 1) OR (nMaxGap < 0) THEN
    bErr := TRUE;
    RETURN;
END_IF;
IF (nStartA < 0) OR (nStartB < 0) THEN
    bErr := TRUE;
    RETURN;
END_IF;

nEndA := nStartA + nQtyA - 1;
nEndB := nStartB + nQtyB - 1;

IF nStartA <= nStartB THEN
    nLo := nStartA;
    nGap := nStartB - nEndA - 1;
ELSE
    nLo := nStartB;
    nGap := nStartA - nEndB - 1;
END_IF;

IF nEndA >= nEndB THEN
    nHi := nEndA;
ELSE
    nHi := nEndB;
END_IF;

IF (nStartB <= nEndA) AND (nStartA <= nEndB) THEN
    bOverlap := TRUE;                            (* 端点交叠：仍按并集处理 *)
END_IF;

IF nGap > nMaxGap THEN
    FC_DL_ModbusRegBlockMerge := 1;              (* 间隙过大：保持 A 段 *)
    RETURN;
END_IF;

nSpan := nHi - nLo + 1;
IF nSpan > 125 THEN
    bTooLarge := TRUE;
    FC_DL_ModbusRegBlockMerge := 2;              (* 超单帧上限：不合并 *)
    RETURN;
END_IF;

nStart := nLo;
nQty := nSpan;
nPad := nSpan - nQtyA - nQtyB;
IF nPad < 0 THEN
    nPad := 0;                                   (* 交叠时并集可能小于两段之和 *)
END_IF;
bMerged := TRUE;
FC_DL_ModbusRegBlockMerge := 0;

END_FUNCTION
