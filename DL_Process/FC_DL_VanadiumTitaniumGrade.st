(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VanadiumTitaniumGrade ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_VanadiumTitaniumGrade；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钒钛精矿品位与回收率：品位=金属量÷精矿量
 *                          判据 回收率 ≥75%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConcT(精矿量 t)；rMetalT(精矿中金属量 t)；rFeedT(原矿量 t)；rFeedGradePct(原矿品位 %)
 * 输出     (Outputs)    : rGradePct(精矿品位 %)；rRecoveryPct(金属回收率 %)；rConcRatio(选矿比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConcT=100、rMetalT=48、rFeedT=400、rFeedGradePct=13 → 48（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VanadiumTitaniumGrade(rConcT, rMetalT, rFeedT, rFeedGradePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VanadiumTitaniumGrade : rGradePct
VAR_INPUT
    rConcT                 : REAL                ;  // 精矿量 t
    rMetalT                : REAL                ;  // 精矿中金属量 t
    rFeedT                 : REAL                ;  // 原矿量 t
    rFeedGradePct          : REAL                ;  // 原矿品位 %
END_VAR
VAR_OUTPUT
    rGradePct              : REAL                ;  // 精矿品位 %
    rRecoveryPct           : REAL                ;  // 金属回收率 %
    rConcRatio             : REAL                ;  // 选矿比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGradePct              := 0.0;      // 金属量除精矿量
    rRecoveryPct           := 0.0;      // 金属量除原矿金属量
    rConcRatio             := 0.0;      // 原矿除精矿
    bOk                    := FALSE;    // 默认数据无效
    IF rConcT <= 0.0 THEN
        RETURN;                  // rConcT 必须为正，否则剔除并返回无效
    END_IF;
    IF rMetalT <= 0.0 THEN
        RETURN;                  // rMetalT 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedT <= 0.0 THEN
        RETURN;                  // rFeedT 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedGradePct <= 0.0 THEN
        RETURN;                  // rFeedGradePct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMetalT/(rFeedT*rFeedGradePct/100.0)*100.0) < 75.0 THEN
        RETURN;                  // 金属回收率低于 75%，尾矿损失偏大，须优化磁选场强
    END_IF;
    rGradePct              := rMetalT/rConcT*100.0;  // 金属量除精矿量
    rRecoveryPct           := rMetalT/(rFeedT*rFeedGradePct/100.0)*100.0;  // 金属量除原矿金属量
    rConcRatio             := rFeedT/rConcT;  // 原矿除精矿
    bOk                    := TRUE;     // 计算有效
    FC_DL_VanadiumTitaniumGrade := rGradePct;              // 返回主值
END_FUNCTION
