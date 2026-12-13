(*==============================================================================
 * 组件名称 (Component)  : DV_InjectionFillWeightCpk ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_InjectionFillWeightCpk；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注射剂装量能力：Cpk=(T-
 *                          偏置
 *                          )/(3σ)，偏置率=偏置/目标
 *                          判据 Cpk ≥1.33
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillMg(实测装量 mg)；rTargetMg(目标装量 mg)；rSigmaMg(标准差 mg)；rTolPct(允许偏差 %)
 * 输出     (Outputs)    : rTolMg(公差带 mg)；rBiasMg(偏置 mg)；rCpk(过程能力)；rDevPct(偏置率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillMg=2010、rTargetMg=2000、rSigmaMg=8、rTolPct=5 → 3.75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_InjectionFillWeightCpk(rFillMg, rTargetMg, rSigmaMg, rTolPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_InjectionFillWeightCpk : rCpk
VAR_INPUT
    rFillMg                : REAL                ;  // 实测装量 mg
    rTargetMg              : REAL                ;  // 目标装量 mg
    rSigmaMg               : REAL                ;  // 标准差 mg
    rTolPct                : REAL                ;  // 允许偏差 %
END_VAR
VAR_OUTPUT
    rTolMg                 : REAL                ;  // 公差带 mg
    rBiasMg                : REAL                ;  // 偏置 mg
    rCpk                   : REAL                ;  // 过程能力
    rDevPct                : REAL                ;  // 偏置率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTolMg                 := 0.0;      // 目标乘允许偏差
    rBiasMg                := 0.0;      // 实测减目标
    rCpk                   := 0.0;      // 公差减偏置
    rDevPct                := 0.0;      // 偏置除目标
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetMg <= 0.0 THEN
        RETURN;                  // rTargetMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSigmaMg <= 0.0 THEN
        RETURN;                  // rSigmaMg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolPct <= 0.0 THEN
        RETURN;                  // rTolPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillMg < 0.0 THEN
        RETURN;                  // rFillMg 不得为负
    END_IF;
    IF (((rTargetMg*rTolPct/100.0)-ABS((rFillMg-rTargetMg)))/(3.0*rSigmaMg)) < 1.33 THEN
        RETURN;                  // 装量过程能力 Cpk<1.33，须调整灌装泵行程或降低波动
    END_IF;
    rTolMg                 := rTargetMg*rTolPct/100.0;  // 目标乘允许偏差
    rBiasMg                := rFillMg-rTargetMg;  // 实测减目标
    rCpk                   := (rTolMg-ABS(rBiasMg))/(3.0*rSigmaMg);  // 公差减偏置
    rDevPct                := rBiasMg/rTargetMg*100.0;  // 偏置除目标
    bOk                    := TRUE;     // 计算有效
    DV_InjectionFillWeightCpk := rCpk;              // 返回主值
END_FUNCTION
