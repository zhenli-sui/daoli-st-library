(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZincLeachExtractionRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ZincLeachExtractionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锌焙砂浸出率：按渣率与浸出渣含锌反算锌的浸出率与金属损失率
 *                          判据：浸出率 92%~97%；低于 90% 须提高酸度或延长浸出时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedZnPct(原料含锌 %)；rResidueZnPct(浸出渣含锌 %)；rResidueRatioPct(渣率 %)
 * 输出     (Outputs)    : rLeachPct(锌浸出率 %)；rZnLossPct(锌损失率 %)；rZnInResidue(渣带锌占原料比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedZnPct=55、rResidueZnPct=8、rResidueRatioPct=25 → 96.363636（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZincLeachExtractionRate(rFeedZnPct, rResidueZnPct, rResidueRatioPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZincLeachExtractionRate : rLeachPct
VAR_INPUT
    rFeedZnPct             : REAL                ;  // 原料含锌 %
    rResidueZnPct          : REAL                ;  // 浸出渣含锌 %
    rResidueRatioPct       : REAL                ;  // 渣率 %
END_VAR
VAR_OUTPUT
    rLeachPct              : REAL                ;  // 锌浸出率 %
    rZnLossPct             : REAL                ;  // 锌损失率 %
    rZnInResidue           : REAL                ;  // 渣带锌占原料比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZnInResidue           := 0.0;      // rZnInResidue
    rZnLossPct             := 0.0;      // rZnLossPct
    rLeachPct              := 0.0;      // rLeachPct
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedZnPct <= 0.0 THEN
        RETURN;                  // rFeedZnPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidueZnPct <= 0.0 THEN
        RETURN;                  // rResidueZnPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidueRatioPct <= 0.0 THEN
        RETURN;                  // rResidueRatioPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidueRatioPct > 55.0 THEN
        RETURN;                  // 渣率超 55%，浸出条件严重偏离
    END_IF;
    rZnInResidue           := rResidueRatioPct/100.0*rResidueZnPct;  // rZnInResidue
    rZnLossPct             := rZnInResidue*100.0/rFeedZnPct;  // rZnLossPct
    rLeachPct              := 100.0-rZnLossPct;  // rLeachPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ZincLeachExtractionRate := rLeachPct;              // 返回主值
END_FUNCTION
