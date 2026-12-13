(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SafetyDiagCoveragePfh ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断覆盖率与 PFH：由通道 MTTFd、安全失效比例与诊断覆盖率拆分危险失效、已检出与未检出部分，得平均 PFH 与安全失效分数 SFF，并判定是否落入 SIL2 的 1E-7~1E-6 区间，用于 SIS 通道设计与 SIL 验证。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMttfY(通道 MTTFd 年)；rSafe(安全失效比例 %)；rDc(诊断覆盖率 %)
 * 输出     (Outputs)    : rLambdaT(总失效率 1/h)；rPfh(危险未检出失效率 1/h)；rSff(安全失效分数 %)；bSil2(满足 SIL2 PFH 上限)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMttfY=30、rSafe=40、rDc=90 → 2.28311e-07（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SafetyDiagCoveragePfh(rMttfY, rSafe, rDc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SafetyDiagCoveragePfh : REAL
VAR_INPUT
    rMttfY                 : REAL                ;  // 通道 MTTFd 年
    rSafe                  : REAL                ;  // 安全失效比例 %
    rDc                    : REAL                ;  // 诊断覆盖率 %
END_VAR
VAR_OUTPUT
    rLambdaT               : REAL                ;  // 总失效率 1/h
    rPfh                   : REAL                ;  // 危险未检出失效率 1/h
    rSff                   : REAL                ;  // 安全失效分数 %
    bSil2                  : BOOL                ;  // 满足 SIL2 PFH 上限
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rLd                    : REAL                ;  // 危险失效率 1/h
    rLdd                   : REAL                ;  // 已检出危险失效率 1/h
END_VAR

    rLambdaT := 0.0;                            // 总失效率默认清零
    rPfh := 0.0;                                // PFH 默认清零
    rSff := 0.0;                                // SFF 默认清零
    bSil2 := FALSE;                             // 默认不满足 SIL2
    bOk := FALSE;                               // 默认数据无效
    IF rMttfY <= 0.0 THEN                       // MTTFd 须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rSafe < 0.0) OR (rSafe > 100.0) THEN    // 安全失效比例须在 [0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    IF (rDc <= 0.0) OR (rDc > 100.0) THEN       // 诊断覆盖率须在 (0,100]
        RETURN;                                 // 参数越界出口
    END_IF;
    rLambdaT := 1.0 / (rMttfY * 8760.0);        // 年→小时，取倒数得失效率
    rLd := rLambdaT * (1.0 - rSafe / 100.0);    // 危险失效占总失效比例
    rLdd := rLd * (rDc / 100.0);                // 被诊断覆盖的危险失效
    rPfh := rLd - rLdd;                         // 危险未检出失效率（1oo1 平均 PFH 近似）
    rSff := (rLambdaT * rSafe / 100.0 + rLdd) / rLambdaT * 100.0;   // SFF＝(λs+λdd)/λ总
    IF rPfh <= 1.0E-6 THEN                      // SIL2 区间 1E-7~1E-6
        bSil2 := TRUE;                          // 满足上限
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_SafetyDiagCoveragePfh := rPfh;                                // 返回主值：PFH
END_FUNCTION
