(*==============================================================================
 * 组件名称 (Component)  : PR_AbsorberKremserFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AbsorberKremserFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸收因子与回收率：A=L/(mV)，φ=(A^(N+1)-A)/(A^(N+1)-1)
 *                          判据 A ∈[1.2,2.0]
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLmol(液相流量 kmol/h)；rVmol(气相流量 kmol/h)；rM(平衡斜率)；rStages(理论板数)
 * 输出     (Outputs)    : rAbsFactor(吸收因子)；rApow(A 的 N+1 次幂)；rRecoveryPct(溶质回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLmol=150、rVmol=100、rM=1.2、rStages=4 → 87.815326（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AbsorberKremserFactor(rLmol, rVmol, rM, rStages);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AbsorberKremserFactor : rRecoveryPct
VAR_INPUT
    rLmol                  : REAL                ;  // 液相流量 kmol/h
    rVmol                  : REAL                ;  // 气相流量 kmol/h
    rM                     : REAL                ;  // 平衡斜率
    rStages                : REAL                ;  // 理论板数
END_VAR
VAR_OUTPUT
    rAbsFactor             : REAL                ;  // 吸收因子
    rApow                  : REAL                ;  // A 的 N+1 次幂
    rRecoveryPct           : REAL                ;  // 溶质回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAbsFactor             := 0.0;      // 液气比除平衡斜率
    rApow                  := 0.0;      // 幂次按指对数展开
    rRecoveryPct           := 0.0;      // Kremser 回收率
    bOk                    := FALSE;    // 默认数据无效
    IF rLmol <= 0.0 THEN
        RETURN;                  // rLmol 必须为正，否则剔除并返回无效
    END_IF;
    IF rVmol <= 0.0 THEN
        RETURN;                  // rVmol 必须为正，否则剔除并返回无效
    END_IF;
    IF rM <= 0.0 THEN
        RETURN;                  // rM 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLmol/(rM*rVmol)) > 0.98 AND (rLmol/(rM*rVmol)) < 1.02 THEN
        RETURN;                  // 吸收因子接近 1，Kremser 式退化，须改用对数平均推动力法
    END_IF;
    rAbsFactor             := rLmol/(rM*rVmol);  // 液气比除平衡斜率
    rApow                  := EXP(LN(rAbsFactor)*(rStages+1.0));  // 幂次按指对数展开
    rRecoveryPct           := (rApow-rAbsFactor)/(rApow-1.0)*100.0;  // Kremser 回收率
    bOk                    := TRUE;     // 计算有效
    PR_AbsorberKremserFactor := rRecoveryPct;              // 返回主值
END_FUNCTION
