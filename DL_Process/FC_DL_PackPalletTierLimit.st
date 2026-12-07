(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackPalletTierLimit
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·包装·码垛
 * 功能 (Function)       :
 *   按限高反算最大码垛层数，并对计划层数给出超限判定与实堆高度。
 *   口径：可用高度 = 限高 − 托盘高 − 顶部预留（取放间隙）；层数 = floor(可用/层高)。
 *   为什么单独减顶部预留：机器人抓放要 30~50 mm 余量，只按限高算会撞货架横梁，
 *   这是现场最常见的“算得对但撞了”的原因。
 *   输出实堆高度而不是布尔：超限 5 mm 与超限 500 mm 处置不同（压一层 vs 换托）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 6543（瓦楞纸箱）、GB/T 4857 系列（运输包装件试验）、McKee 公式（纸箱抗压 BCT）、FEFCO 包装设计准则、GB/T 18354（物流术语）、GB 50072（冷库设计）、VDI 4472 / FEM 9.851（仓储与堆垛计算）、ISA-95 第 2 层（物流作业）；GB/T 4857、FEM 9.851（堆垛与货架净空）、GB 50072（冷库净高）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 层高>0、限高>托盘高；层数向下取整；计划层数超限置 bOver
 * 轮次 (Round)          : AUTHOR-R145 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fMaxHeightM   : REAL                     ｜ 可用限高 m（含托盘，0.5..6）
// [IN  ] fPalletH      : REAL                     ｜ 托盘高 m（0.1..0.3）
// [IN  ] fTierH        : REAL                     ｜ 单层货高 m（0.02..1.5）
// [IN  ] fClearM       : REAL                     ｜ 顶部取放预留 m（0.0..0.1）
// [IN  ] nTierPlan     : INT                      ｜ 计划层数（1..40）
// [OUT ] nTierMax      : INT                      ｜ 按限高允许的最大层数
// [OUT ] fStackH       : REAL                     ｜ 按计划层数的实堆高度 m
// [OUT ] bOver         : BOOL                     ｜ 计划层数超限
// [OUT ] bOk           : BOOL                     ｜ 输入在有效域内
// 计算口径 / formula: nMax = floor((H − h_pallet − clear)/h_tier)；stack = h_pallet + n×h_tier
// 调用示例 / usage:
//   bOk := FC_DL_PackPalletTierLimit(fMaxHeightM := 1.80, fPalletH := 0.15, fTierH := 0.22,
//            fClearM := 0.05, nTierPlan := 8,
//            nTierMax => nM, fStackH => fS, bOver => bO, bOk => bV);
//   // (1.80−0.15−0.05)/0.22 = 7.27 → 最多 7 层；计划 8 层超限，实堆 1.91 m
// 扫描周期 / scan:  换规格或改垛型时调用；纯函数
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PackPalletTierLimit : BOOL
VAR_INPUT
    fMaxHeightM    : REAL;
    fPalletH       : REAL;
    fTierH         : REAL;
    fClearM        : REAL;
    nTierPlan      : INT;
END_VAR
VAR_OUTPUT
    nTierMax       : INT;
    fStackH        : REAL;
    bOver          : BOOL;
    bOk            : BOOL;
END_VAR
VAR
    fAvail         : REAL;
    nF             : INT;
END_VAR
bOk := FALSE; nTierMax := 0; fStackH := 0.0; bOver := FALSE;
IF (fMaxHeightM < 0.5) OR (fMaxHeightM > 6.0) OR (fPalletH < 0.1) OR (fPalletH > 0.3) THEN
    FC_DL_PackPalletTierLimit := FALSE;
    RETURN;
END_IF;
IF (fTierH <= 0.0) OR (fTierH > 1.5) OR (fClearM < 0.0) OR (fClearM > 0.1) THEN
    FC_DL_PackPalletTierLimit := FALSE;
    RETURN;
END_IF;
IF (nTierPlan < 1) OR (nTierPlan > 40) THEN
    FC_DL_PackPalletTierLimit := FALSE;
    RETURN;
END_IF;

fAvail := fMaxHeightM - fPalletH - fClearM;
IF fAvail <= 0.0 THEN
    nTierMax := 0;
ELSE
    // 向下取整用 REAL_TO_INT（向零截断）+ 回退一步，避免依赖 FLOOR
    nF := REAL_TO_INT(fAvail / fTierH);
    IF INT_TO_REAL(nF) > (fAvail / fTierH) THEN
        nF := nF - 1;
    END_IF;
    nTierMax := nF;
END_IF;

fStackH := fPalletH + INT_TO_REAL(nTierPlan) * fTierH;
bOver := (nTierPlan > nTierMax);
bOk := TRUE;
FC_DL_PackPalletTierLimit := bOk;
END_FUNCTION
