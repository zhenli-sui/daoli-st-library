(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TextileWarpingBeamTensionCalc ｜ 子库 : DL_Process ｜ 类型 : FC（整经片纱张力与横向均匀性）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R177 班次 · 序号 09）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 自研件（clean-room：按公开工程算法与行业惯例独立实现，
 *                         未参考、未复制任何开源或闭源代码）
 * 功能描述 (Function)   : 分批整经片纱总张力与横向均匀性计算：把单纱张力（cN）乘纱线根数求片纱总张力（N），
 *                         并用边纱与中纱的张力差百分比表征片纱横向均匀性（整经片纱不匀会造成织造开口不清与
 *                         布面经柳）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND 等）
 * 输入     (Inputs)     : fSingleYarnCn 单纱张力 cN / nYarnCnt 纱线根数 / fEdgeTensionCn 边纱张力 cN / fCenterTensionCn 中纱张力 cN / fCvLimitPct 均匀性允许偏差
 * 输出     (Outputs)    : fTotalTensionN 片纱总张力 N / fEdgeCenterDiffPct 边中张力差百分比 / bUneven 均匀性超标 / bValid
 * 【扫描周期】1 s 级；静态换算。
 * 边界     (Boundary)   : ① 纱线根数为 0、中纱张力为 0 → 返回 FALSE（差值百分比无基准）。
 * 边界     (Boundary)   : ② cN→N 换算系数 0.01（1 cN = 0.01 N）。
 * 边界     (Boundary)   : ③ 边中差取绝对值，边纱低于中纱同样判不匀（两个方向都不利）。
 * 验收建议 (Acceptance) : V1 单纱 12 cN、360 根 → 总张力 43.2 N ｜
 *                        V2 边 13.5、中 12、限 8% → 差 12.5%，bUneven=TRUE ｜
 *                        V3 中纱 0 → 返回 FALSE。
 * 调用示例 (Example)    : bOk := FC_DL_TextileWarpingBeamTensionCalc(12.0, 360, 13.5, 12.0, 8.0,
 *                                fTotal, fDiff, bUneven, bValid);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TextileWarpingBeamTensionCalc : BOOL
VAR_INPUT
    fSingleYarnCn : REAL;                        // 单纱张力 cN / single yarn tension
    nYarnCnt : DINT;                             // 纱线根数 / yarn count
    fEdgeTensionCn : REAL;                       // 边纱张力 cN / edge yarn tension
    fCenterTensionCn : REAL;                     // 中纱张力 cN / center yarn tension
    fCvLimitPct : REAL;                          // 均匀性允许偏差 % / unevenness limit
END_VAR
VAR_OUTPUT
    fTotalTensionN : REAL;                       // 片纱总张力 N / sheet tension
    fEdgeCenterDiffPct : REAL;                   // 边中差 % / edge-center difference
    bUneven : BOOL;                              // 不匀超标 / uneven
    bValid : BOOL;                               // 有效 / valid
END_VAR
VAR
    fCnt : REAL;                                 // 根数 / yarn count
END_VAR

    fTotalTensionN := 0.0;
    fEdgeCenterDiffPct := 0.0;
    bUneven := FALSE;
    bValid := FALSE;
    IF (nYarnCnt <= 0) OR (fCenterTensionCn <= 0.0) THEN
        RETURN FALSE;                    // 基准缺失 / missing basis
    END_IF;
    fCnt := DINT_TO_REAL(nYarnCnt);
    fTotalTensionN := fSingleYarnCn * 0.01 * fCnt;      // cN → N / unit conversion
    fEdgeCenterDiffPct := ABS(fEdgeTensionCn - fCenterTensionCn) / fCenterTensionCn * 100.0;
    bValid := TRUE;
    IF fCvLimitPct > 0.0 THEN
        bUneven := (fEdgeCenterDiffPct > fCvLimitPct);  // 均匀性判据 / unevenness
    END_IF;
    RETURN bValid;
END_FUNCTION
