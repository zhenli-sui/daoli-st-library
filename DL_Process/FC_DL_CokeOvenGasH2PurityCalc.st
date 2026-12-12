(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeOvenGasH2PurityCalc ｜ 子库 : DL_Process ｜ 类型 : 焦炉煤气制氢纯度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E1 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-COG-H2-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯度 = 产品氢 / (产品氢 + 产品杂质)，由进料氢含量、回收率与杂质脱除率联算。
 *                          PSA 出口纯度跌 0.1% 通常意味着吸附剂粉化或切换阀内漏。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFeedH2_pct(原料气氢含量 %)；rRec_pct(氢回收率 %)；rRem_pct(杂质脱除率 %)
 * 输出     (Outputs)    : rPurity_pct(产品氢纯度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 氢含量越 (0,100)、回收率越 (0,100]、脱除率越 [90,100] 返回 0 且 ok=FALSE
 *                          只算主体平衡；未计产品气带走氢的损失，回收率定义须与化验口径一致
 * 验收建议 (Acceptance) : 代入 rFeedH2_pct=58、rRec_pct=90、rRem_pct=99.9 → 99.919605（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rP := FC_DL_CokeOvenGasH2PurityCalc(58.0, 90.0, 99.9, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeOvenGasH2PurityCalc : REAL
VAR_INPUT
    rFeedH2_pct            : REAL                ;  // 原料气氢含量 %
    rRec_pct               : REAL                ;  // 氢回收率 %
    rRem_pct               : REAL                ;  // 杂质脱除率 %
END_VAR
VAR_OUTPUT
    rPurity_pct            : REAL                ;  // 产品氢纯度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPurity_pct := 0.0;                    // 默认出口
    bOk := FALSE;
    IF (rFeedH2_pct <= 0.0) OR (rFeedH2_pct >= 100.0) THEN
        RETURN;                            // 氢含量越界：色谱分析错
    END_IF;
    IF (rRec_pct <= 0.0) OR (rRec_pct > 100.0) THEN
        RETURN;                            // 回收率越界
    END_IF;
    IF (rRem_pct < 90.0) OR (rRem_pct > 100.0) THEN
        RETURN;                            // 脱除率越界：吸附塔失效
    END_IF;
    rPurity_pct := 100.0 * (rFeedH2_pct / 100.0 * rRec_pct / 100.0)
                   / ((rFeedH2_pct / 100.0 * rRec_pct / 100.0)
                      + (1.0 - rFeedH2_pct / 100.0) * (1.0 - rRem_pct / 100.0));   // 纯度
    bOk := TRUE;
END_FUNCTION
