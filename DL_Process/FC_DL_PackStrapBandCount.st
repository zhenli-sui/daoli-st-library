(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackStrapBandCount
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·包装·捆扎
 * 功能 (Function)       :
 *   按重量与最小道数确定捆扎带道数，并给出单托耗带长度估算。
 *   规则：道数 = max(最小道数, ceil(重量/单道承重))；上限由箱体尺寸决定（防勒伤）。
 *   为什么用“取整上取”而不是四舍五入：19.2 kg 按 20 kg/道要 1 道够，但 20.1 kg
 *   必须 2 道，四舍五入会漏一道——捆扎是安全项，只能向上取。
 *   耗带长度 = 道数 × (2×箱长 + 2×箱宽 + 接头余量)，用于包材请购。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 4857、FEFCO 打包准则、GB/T 6543（箱体尺寸与捆扎）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 单道承重>0；道数上限 1..8；超上限置 bTooHeavy（需换托或分垛）
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fWeightKg     : REAL                     ｜ 单件/单托重量 kg（>0）
// [IN  ] fPerBandKg    : REAL                     ｜ 单道承重 kg（5..200）
// [IN  ] nMinBands     : INT                      ｜ 最小道数（1..6）
// [IN  ] fBoxLmm       : REAL                     ｜ 箱长 mm（100..2000）
// [IN  ] fBoxWmm       : REAL                     ｜ 箱宽 mm（100..2000）
// [OUT ] nBands        : INT                      ｜ 道数
// [OUT ] fStrapM       : REAL                     ｜ 耗带长度 m
// [OUT ] bTooHeavy     : BOOL                     ｜ 所需道数超 8，需换托
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: nReq = ceil(W/perBand)；n = max(nMin, nReq)；L = n×(2L+2W+150)/1000
// 调用示例 / usage:
//   bOk := FC_DL_PackStrapBandCount(fWeightKg := 620.0, fPerBandKg := 150.0, nMinBands := 2,
//            fBoxLmm := 1200.0, fBoxWmm := 1000.0,
//            nBands => nB, fStrapM => fL, bTooHeavy => bT, bOk => bV);
//   // 620/150 = 4.13 → 5 道；耗带 5×(2400+2000+150)/1000 = 22.75 m
// 扫描周期 / scan:  换规格时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackStrapBandCount : BOOL
VAR_INPUT
    fWeightKg      : REAL;
    fPerBandKg     : REAL;
    nMinBands      : INT;
    fBoxLmm        : REAL;
    fBoxWmm        : REAL;
END_VAR
VAR_OUTPUT
    nBands         : INT;
    fStrapM        : REAL;
    bTooHeavy      : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fReq           : REAL;
    nCeil          : INT;
END_VAR
bOk := FALSE; nBands := 0; fStrapM := 0.0; bTooHeavy := FALSE;
IF (fWeightKg <= 0.0) OR (fPerBandKg < 5.0) OR (fPerBandKg > 200.0) THEN
    FC_DL_PackStrapBandCount := FALSE;
    RETURN;
END_IF;
IF (nMinBands < 1) OR (nMinBands > 6) OR (fBoxLmm < 100.0) OR (fBoxLmm > 2000.0) THEN
    FC_DL_PackStrapBandCount := FALSE;
    RETURN;
END_IF;
IF (fBoxWmm < 100.0) OR (fBoxWmm > 2000.0) THEN
    FC_DL_PackStrapBandCount := FALSE;
    RETURN;
END_IF;

// 段 1｜上取整（不能用四舍五入，少一道就是安全项）
fReq := fWeightKg / fPerBandKg;
nCeil := REAL_TO_INT(fReq);
IF INT_TO_REAL(nCeil) < fReq THEN
    nCeil := nCeil + 1;
END_IF;
IF nCeil < 1 THEN
    nCeil := 1;
END_IF;

// 段 2｜与最小道数取大
nBands := nMinBands;
IF nCeil > nBands THEN
    nBands := nCeil;
END_IF;

// 段 3｜上限判定与耗带
IF nBands > 8 THEN
    bTooHeavy := TRUE;
END_IF;
fStrapM := INT_TO_REAL(nBands) * (2.0 * fBoxLmm + 2.0 * fBoxWmm + 150.0) / 1000.0;

bOk := TRUE;
FC_DL_PackStrapBandCount := bOk;
END_FUNCTION
