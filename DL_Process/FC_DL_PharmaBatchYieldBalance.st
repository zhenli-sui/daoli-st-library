(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBatchYieldBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·制药固体制剂与无菌工艺
 * 功能 (Function)       :
 *   批收率与物料平衡核算：投入侧各项求和、产出侧分合格品/废品/留样/取样/在制/
 *   损耗求和，给出收率与物料平衡偏差，并判断偏差是否在允许带内。
 *   收率与物料平衡是两个不同的数，不能互相替代：收率只算合格品/投入，会随废品率
 *   下降；物料平衡要求"投入=全部去向之和"，任何一项漏记都会让偏差超限。
 *   漏记留样是最常见的偏差来源——留样量虽小（通常 3 倍检验量），但不算进去
 *   就会出现 1~2% 的"凭空消失"，被审计直接判为数据不可信。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ICH Q7 第 6 章（物料平衡与收率核算）、GMP 2010 版 附录 2 第 9 章
 *                         （批记录与物料平衡）、中国药典 通则 0100 制剂通则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 投入/产出各项单位统一为 kg；产出侧第 1 项约定为合格品，其余为废品/留样/取样/在制/损耗
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   aIn      投入项（原料、辅料…），定长 6，按 nInN 取用
//   nInN     投入项数 [1..6]
//   aOut     产出去向，定长 6，按 nOutN 取用；aOut[1] 必须为合格品
//   nOutN    产出项数 [1..6]
//   rTolPct  物料平衡允许偏差 [%]，典型 2.0
// 计算口径 / formula:
//   投入合计 In；产出合计 Out；收率 = aOut[1]/In×100
//   物料平衡偏差 = (Out-In)/In×100；bBalanceOk = |偏差| <= rTolPct
//   损耗率 = (In - Out)/In×100（正为损耗，负为虚增，负值同样是错误信号）
// 调用示例 / usage:
//   bOk := FC_DL_PharmaBatchYieldBalance(aIn := aInputs, nInN := 3,
//           aOut := aOutputs, nOutN := 5, rTolPct := 2.0,
//           rYieldPct => rY, rBalancePct => rB, bBalanceOk => bOk2);
// 扫描周期 / 批结束结算一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PharmaBatchYieldBalance : BOOL
VAR_INPUT
    aIn     : ARRAY[1..6] OF REAL;
    nInN    : INT;
    aOut    : ARRAY[1..6] OF REAL;
    nOutN   : INT;
    rTolPct : REAL;
END_VAR
VAR_OUTPUT
    rInTotal    : REAL;
    rOutTotal   : REAL;
    rYieldPct   : REAL;
    rBalancePct : REAL;
    rLossPct    : REAL;
    bBalanceOk  : BOOL;
    bNegative   : BOOL;   // 产出大于投入（虚增，必为记录错误）
    bValid      : BOOL;
END_VAR
VAR
    nI : INT;
END_VAR

rInTotal := 0.0;
rOutTotal := 0.0;
rYieldPct := 0.0;
rBalancePct := 0.0;
rLossPct := 0.0;
bBalanceOk := FALSE;
bNegative := FALSE;
bValid := FALSE;

IF (nInN >= 1) AND (nInN <= 6) AND (nOutN >= 1) AND (nOutN <= 6) THEN
    // 段 1｜两侧求和
    FOR nI := 1 TO nInN DO
        rInTotal := rInTotal + aIn[nI];
    END_FOR;
    FOR nI := 1 TO nOutN DO
        rOutTotal := rOutTotal + aOut[nI];
    END_FOR;

    IF rInTotal > 1.0E-6 THEN
        // 段 2｜收率只认合格品（aOut[1]）
        rYieldPct := aOut[1] / rInTotal * 100.0;

        // 段 3｜物料平衡偏差与损耗率
        rBalancePct := (rOutTotal - rInTotal) / rInTotal * 100.0;
        rLossPct := (rInTotal - rOutTotal) / rInTotal * 100.0;

        bNegative := (rOutTotal > rInTotal * 1.0001);
        bBalanceOk := (ABS(rBalancePct) <= rTolPct) AND (NOT bNegative);
        bValid := TRUE;
    END_IF;
END_IF;

FC_DL_PharmaBatchYieldBalance := bBalanceOk;
END_FUNCTION
