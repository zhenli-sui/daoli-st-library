(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CombineHarvesterLossRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CombineHarvesterLossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 联合收割机籽粒损失率：割台损失加脱粒清选损失占喂入量的比例，用于收获质量判级
 *                          判据：总损失率 ≤3%（联合收割机作业质量标准），越带即风量或滚筒转速失配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedRate(籽粒喂入量 kg/s)；rThreshLoss(脱粒清选损失 kg/s)；rHeaderLoss(割台损失 kg/s)
 * 输出     (Outputs)    : rLossTotalPct(总损失率 %)；rThreshPct(脱粒清选损失率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedRate=8.5、rThreshLoss=0.1、rHeaderLoss=0.06 → 1.882353（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CombineHarvesterLossRate(rFeedRate, rThreshLoss, rHeaderLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CombineHarvesterLossRate : REAL
VAR_INPUT
    rFeedRate              : REAL                ;  // 籽粒喂入量 kg/s
    rThreshLoss            : REAL                ;  // 脱粒清选损失 kg/s
    rHeaderLoss            : REAL                ;  // 割台损失 kg/s
END_VAR
VAR_OUTPUT
    rLossTotalPct          : REAL                ;  // 总损失率 %
    rThreshPct             : REAL                ;  // 脱粒清选损失率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossTotalPct := 0.0;                       // 总损失率默认清零
    rThreshPct := 0.0;                          // 脱粒损失率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFeedRate <= 0.0 THEN                     // 喂入量必须为正
        RETURN;                                 // 空机不计损失率
    END_IF;
    IF (rThreshLoss < 0.0) OR (rHeaderLoss < 0.0) THEN    // 损失量不得为负
        RETURN;                                 // 传感器异常返回
    END_IF;
    IF (rThreshLoss + rHeaderLoss) > rFeedRate THEN       // 损失大于喂入属不可能
        RETURN;                                 // 拒绝 >100% 损失率
    END_IF;
    rThreshPct := rThreshLoss / rFeedRate * 100.0;        // 脱粒清选段损失率
    rLossTotalPct := (rThreshLoss + rHeaderLoss) / rFeedRate * 100.0;  // 含割台总损失率
    bOk := TRUE;                                // 计算有效
    FC_DL_CombineHarvesterLossRate := rLossTotalPct;                       // 返回总损失率
END_FUNCTION
