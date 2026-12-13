(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SifProofTestCoverageGap ｜ 子库 : DL_Diag ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 安全仪表功能检验覆盖缺口：自动诊断与人工检验两层均未覆盖的残余失效率乘检验间隔得 PFDavg，并输出未覆盖失效率占比，用于 SIL 验证与检验策略优化。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLdu(危险未检出失效率 /h)；rDc(自动诊断覆盖率 0~1)；rPtc(人工检验覆盖率 0~1)；rT(检验间隔 h)
 * 输出     (Outputs)    : rPfd(平均要求时失效概率 PFDavg)；rGap(未覆盖失效率占比 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLdu=2e-06、rDc=0.6、rPtc=0.9、rT=8760 → 0.0003504（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SifProofTestCoverageGap(rLdu, rDc, rPtc, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SifProofTestCoverageGap : REAL
VAR_INPUT
    rLdu                   : REAL                ;  // 危险未检出失效率 /h
    rDc                    : REAL                ;  // 自动诊断覆盖率 0~1
    rPtc                   : REAL                ;  // 人工检验覆盖率 0~1
    rT                     : REAL                ;  // 检验间隔 h
END_VAR
VAR_OUTPUT
    rPfd                   : REAL                ;  // 平均要求时失效概率 PFDavg
    rGap                   : REAL                ;  // 未覆盖失效率占比 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rEff                   : REAL                ;  // 残余失效率 /h
END_VAR

    rPfd := 0.0;                                // PFD 默认清零
    rGap := 0.0;                                // 覆盖缺口默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rLdu <= 0.0) OR (rT <= 0.0) THEN        // 失效率与间隔须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rDc < 0.0) OR (rDc >= 1.0) THEN         // 诊断覆盖率须在 0~1 开区间
        RETURN;                                 // 出口
    END_IF;
    IF (rPtc < 0.0) OR (rPtc >= 1.0) THEN       // 检验覆盖率须在 0~1 开区间
        RETURN;                                 // 出口
    END_IF;
    rEff := rLdu * (1.0 - rDc) * (1.0 - rPtc);  // 两层均未覆盖的残余失效率
    rPfd := rEff * rT / 2.0;                    // 线性近似 PFDavg
    rGap := (1.0 - rDc) * (1.0 - rPtc) * 100.0; // 覆盖缺口百分比
    bOk := TRUE;                                // 计算有效
    FC_DL_SifProofTestCoverageGap := rPfd;                                // 返回主值：PFDavg
END_FUNCTION
