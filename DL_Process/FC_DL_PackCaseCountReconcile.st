(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackCaseCountReconcile
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·包装·计数对账
 * 功能 (Function)       :
 *   瓶-箱-托三级计数对账：按 (每箱瓶数, 箱数, 每托箱数, 托数) 算出应有瓶数，与实点瓶数比。
 *   允许尾箱：尾箱不满是常态，所以判定分两级——bMatch（严格相等）与 bTailOk（差在一个箱以内）。
 *   为什么要分两级而不是给个容差百分比：2 % 容差在 10 万瓶上是 2000 瓶，等于没对账；
 *   尾箱差是真实且有限的，用“一个箱容量”作容差才既严格又可用。
 *   差额为负说明多包（瓶数比理论多），这与少包同样是事故，不能只判正差。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 18354 第 5 章（计数与交接）、ISA-95 物流作业计量
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 每箱/每托容量≥1；差值按 实点−理论 输出（可为负）
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nBottleCnt    : INT                      ｜ 实点瓶数
// [IN  ] nPerCase      : INT                      ｜ 每箱瓶数（≥1）
// [IN  ] nCaseCnt      : INT                      ｜ 实点箱数
// [IN  ] nPerPallet    : INT                      ｜ 每托箱数（≥1）
// [IN  ] nPalletCnt    : INT                      ｜ 托数
// [OUT ] nExpect       : INT                      ｜ 理论瓶数
// [OUT ] nDiff         : INT                      ｜ 实点−理论
// [OUT ] bMatch        : BOOL                     ｜ 完全一致
// [OUT ] bTailOk       : BOOL                     ｜ 差额在 ±一个箱容量内
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: expect = (pallets×perPallet + cases)×perCase；diff = counted − expect
// 调用示例 / usage:
//   bOk := FC_DL_PackCaseCountReconcile(nBottleCnt := 11988, nPerCase := 24, nCaseCnt := 500,
//            nPerPallet := 40, nPalletCnt := 12,
//            nExpect => nE, nDiff => nD, bMatch => bM, bTailOk => bT, bOk => bV);
//   // (12×40+500)×24 = 23,040 瓶；实点 11,988 差 −11,052 → 不符，且超出尾箱
// 扫描周期 / scan:  每托下线或每班交接时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackCaseCountReconcile : BOOL
VAR_INPUT
    nBottleCnt     : INT;
    nPerCase       : INT;
    nCaseCnt       : INT;
    nPerPallet     : INT;
    nPalletCnt     : INT;
END_VAR
VAR_OUTPUT
    nExpect        : INT;
    nDiff          : INT;
    bMatch         : BOOL;
    bTailOk        : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    nC             : INT;
END_VAR
bOk := FALSE; nExpect := 0; nDiff := 0; bMatch := FALSE; bTailOk := FALSE;
IF (nPerCase < 1) OR (nPerPallet < 1) OR (nBottleCnt < 0) OR (nCaseCnt < 0) OR (nPalletCnt < 0) THEN
    FC_DL_PackCaseCountReconcile := FALSE;
    RETURN;
END_IF;

nC := nPalletCnt * nPerPallet + nCaseCnt;
nExpect := nC * nPerCase;
nDiff := nBottleCnt - nExpect;

bMatch := (nDiff = 0);
bTailOk := (nDiff >= -nPerCase) AND (nDiff <= nPerCase);
bOk := TRUE;
FC_DL_PackCaseCountReconcile := bOk;
END_FUNCTION
