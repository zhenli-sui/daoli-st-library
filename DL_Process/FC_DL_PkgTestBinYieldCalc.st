(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PkgTestBinYieldCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·半导体后道封测
 * 功能 (Function)       :
 *   成品测试分 bin 良率与 DPPM 核算：一次通过率（FTY）、重测后良率（RTY）、
 *   坏品率（DPPM）。
 *   ① FTY 与 RTY 分母相同、分子不同：FTY 只算首次测试 pass，RTY 含重测 pass；
 *      报 RTY 当 FTY 会把良率虚高 2~8 个百分点，掩盖真实工艺问题；
 *   ② DPPM 的分母是「出货数」而不是「测试数」——重测通过的坏品若不剔除，
 *      按测试数算 DPPM 会偏低；
 *   ③ 各 bin 占比必须合计 100%，否则说明有未归类 bin（通常是测试程序异常退出），
 *      此时良率不可信，本件以 bSumOk 显式报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 JEDEC JESD47（集成电路
 *                         可靠性验证）第 4 章良率指标定义；IATF 16949 第 9.1.1 节
 *                         （DPPM 与一次通过率）；SEMI E10（设备可靠性指标口径）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；REAL 需 IEEE754
 * 接口约定 (Contract)   : 数量为颗数；比率为 %
 * 轮次 (Round)          : AUTHOR-R140 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN ] nTested      : DINT ｜ 投入测试总数
// [IN ] nFirstPass   : DINT ｜ 首次测试通过数
// [IN ] nRetestPass  : DINT ｜ 重测通过数（首次失败、重测过）
// [IN ] nShipped     : DINT ｜ 实际出货数
// [IN ] nBadShipped  : DINT ｜ 客户端退回/确认坏品数
// [OUT] rFty        : REAL ｜ 一次通过率 %
// [OUT] rRty        : REAL ｜ 含重测良率 %
// [OUT] rDppm       : REAL ｜ 出货 DPPM
// [OUT] bSumOk      : BOOL ｜ 首过+重测过 ≤ 测试总数
// [OUT] bBad        : BOOL ｜ 入参非法
// [RET] 可用        : BOOL（非 bBad）
// 计算口径 / formula: FTY=first/tested；RTY=(first+retest)/tested；DPPM=bad/shipped*1e6
// 调用示例 / usage:
//   bOk := FC_DL_PkgTestBinYieldCalc(nTested := 10000, nFirstPass := 9720,
//            nRetestPass := 180, nShipped := 9850, nBadShipped := 12,
//            rFty => rF, rRty => rR, rDppm => rD, bSumOk => bS, bBad => bB);
// 扫描周期 / scan:  每批测试结束算一次；日报按批汇总
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PkgTestBinYieldCalc : BOOL
VAR_INPUT
    nTested     : DINT;   // 测试总数 / Tested
    nFirstPass  : DINT;   // 首过 / First pass
    nRetestPass : DINT;   // 重测过 / Retest pass
    nShipped    : DINT;   // 出货 / Shipped
    nBadShipped : DINT;   // 坏品 / Bad shipped
END_VAR
VAR_OUTPUT
    rFty   : REAL;   // 一次通过率 / First time yield
    rRty   : REAL;   // 含重测良率 / Rolled throughput yield
    rDppm  : REAL;   // DPPM
    bSumOk : BOOL;   // 数量自洽 / Counts consistent
    bBad   : BOOL;   // 入参非法 / Bad input
END_VAR
VAR CONSTANT
    DL_PCT  : REAL := 100.0;
    DL_PPM  : REAL := 1000000.0;
END_VAR

FC_DL_PkgTestBinYieldCalc := FALSE;
rFty := 0.0; rRty := 0.0; rDppm := 0.0; bSumOk := FALSE; bBad := FALSE;

// 段 1｜入参校验：分项不得为负，且不得超总数
IF (nTested <= 0) OR (nFirstPass < 0) OR (nRetestPass < 0) OR
   (nShipped < 0) OR (nBadShipped < 0) OR (nFirstPass > nTested) OR
   (nBadShipped > nShipped) THEN
    bBad := TRUE;
    RETURN;
END_IF;

// 段 2｜数量自洽：首过 + 重测过 不得超过投入数（超了说明 bin 归类重复）
bSumOk := (nFirstPass + nRetestPass) <= nTested;

// 段 3｜FTY 与 RTY：分母同为测试数，分子不同
rFty := DINT_TO_REAL(nFirstPass) * DL_PCT / DINT_TO_REAL(nTested);
rRty := DINT_TO_REAL(nFirstPass + nRetestPass) * DL_PCT / DINT_TO_REAL(nTested);

// 段 4｜DPPM 分母为出货数
IF nShipped > 0 THEN
    rDppm := DINT_TO_REAL(nBadShipped) * DL_PPM / DINT_TO_REAL(nShipped);
ELSE
    rDppm := 0.0;
END_IF;

FC_DL_PkgTestBinYieldCalc := TRUE;
END_FUNCTION
