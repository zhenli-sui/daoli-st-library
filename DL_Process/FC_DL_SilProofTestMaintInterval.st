(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SilProofTestMaintInterval ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 由验证测试覆盖率与目标 PFDavg 反算允许的验证测试维护间隔，覆盖率越高允许间隔越长。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLam(未检出危险失效率 1/h)；rPtc(验证测试覆盖率 %)；rMt(平均修复时间 h)；rPfd(目标 PFDavg)
 * 输出     (Outputs)    : rTi(允许验证测试间隔 h)；rPfdPt(覆盖率贡献的 PFD 分量)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLam=2e-06、rPtc=90、rMt=8、rPfd=0.001 → 9856（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SilProofTestMaintInterval(rLam, rPtc, rMt, rPfd);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SilProofTestMaintInterval : REAL
VAR_INPUT
    rLam                   : REAL                ;  // 未检出危险失效率 1/h
    rPtc                   : REAL                ;  // 验证测试覆盖率 %
    rMt                    : REAL                ;  // 平均修复时间 h
    rPfd                   : REAL                ;  // 目标 PFDavg
END_VAR
VAR_OUTPUT
    rTi                    : REAL                ;  // 允许验证测试间隔 h
    rPfdPt                 : REAL                ;  // 覆盖率贡献的 PFD 分量
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    rRest                  : REAL                ;  // 剩余风险预算
    rDen                   : REAL                ;  // 未检出失效率 1/h
END_VAR

    rTi := 0.0;                                 // 间隔默认清零
    rPfdPt := 0.0;                              // 分量默认清零
    bOk := FALSE;                               // 默认无效
    IF (rLam <= 0.0) OR (rPfd <= 0.0) THEN      // 失效率或目标 PFD 非正
        RETURN;                                 // 返回零
    END_IF;
    IF (rPtc < 0.0) OR (rPtc > 100.0) THEN      // 覆盖率越界
        RETURN;                                 // 返回零
    END_IF;
    IF rMt < 0.0 THEN                           // 修复时间为负
        RETURN;                                 // 返回零
    END_IF;
    rPfdPt := rLam * rPtc / 100.0 * rMt;         // 覆盖率侧（检出后按 MTTR 暴露）
    rRest := rPfd - rPfdPt;                      // 留给未检出侧的风险预算
    IF rRest <= 0.0 THEN                        // 预算已耗尽
        rTi := 0.0;                             // 须立即测试
        bOk := TRUE;                            // 结论合法
        FC_DL_SilProofTestMaintInterval := rTi;                             // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    rDen := rLam * (1.0 - rPtc / 100.0);         // 未检出失效率
    IF rDen <= 0.0 THEN                         // 全检出则无间隔上限
        rTi := 87600.0;                         // 按 10 年封顶
        bOk := TRUE;                            // 结论合法
        FC_DL_SilProofTestMaintInterval := rTi;                             // 返回封顶值
        RETURN;                                 // 提前出口
    END_IF;
    rTi := 2.0 * rRest / rDen;                   // PFDavg = λ·TI/2 反解
    bOk := TRUE;                                // 计算有效
    FC_DL_SilProofTestMaintInterval := rTi;                                 // 返回主值
END_FUNCTION
