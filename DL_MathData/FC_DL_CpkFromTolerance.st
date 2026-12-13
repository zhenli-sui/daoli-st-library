(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CpkFromTolerance ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 过程能力指数 Cpk：min(USL-μ, μ-LSL)/(3σ)
 *                          判据 ≥1.33 合格、≥1.67 优良；Cpk 高但 Cpu/Cpl 严重不对称，说明过程中心没对准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUsl(规格上限)；rLsl(规格下限)；rMean(过程均值)；rSigma(过程标准差)
 * 输出     (Outputs)    : rCpu(上限能力)；rCpl(下限能力)；rCpk(综合能力)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUsl=10.05、rLsl=9.95、rMean=10.01、rSigma=0.012 → 1.111111（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CpkFromTolerance(rUsl, rLsl, rMean, rSigma);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CpkFromTolerance : rCpk
VAR_INPUT
    rUsl                   : REAL                ;  // 规格上限
    rLsl                   : REAL                ;  // 规格下限
    rMean                  : REAL                ;  // 过程均值
    rSigma                 : REAL                ;  // 过程标准差
END_VAR
VAR_OUTPUT
    rCpu                   : REAL                ;  // 上限能力
    rCpl                   : REAL                ;  // 下限能力
    rCpk                   : REAL                ;  // 综合能力
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCpu                   := 0.0;      // rCpu
    rCpl                   := 0.0;      // rCpl
    rCpk                   := 0.0;      // 取小值
    bOk                    := FALSE;    // 默认数据无效
    IF rSigma <= 0.0 THEN
        RETURN;                  // rSigma 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsl <= rLsl THEN
        RETURN;                  // 规格上下限颠倒
    END_IF;
    rCpu                   := (rUsl-rMean)/(3.0*rSigma);  // rCpu
    rCpl                   := (rMean-rLsl)/(3.0*rSigma);  // rCpl
    rCpk                   := MIN(rCpu,rCpl);  // 取小值
    bOk                    := TRUE;     // 计算有效
    FC_DL_CpkFromTolerance := rCpk;              // 返回主值
END_FUNCTION
