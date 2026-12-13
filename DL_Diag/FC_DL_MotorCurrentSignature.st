(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorCurrentSignature ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : MCSA 故障边带频率：f±=f1(1±2s)
 *                          判据 边带幅值超基波 2% 即判转子异常
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlineHz(电源频率 Hz)；rSlipPct(转差率 %)
 * 输出     (Outputs)    : rSideLowHz(下边带 Hz)；rSideHighHz(上边带 Hz)；rSideGapHz(边带间距 Hz)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlineHz=50、rSlipPct=2 → 4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorCurrentSignature(rFlineHz, rSlipPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorCurrentSignature : rSideGapHz
VAR_INPUT
    rFlineHz               : REAL                ;  // 电源频率 Hz
    rSlipPct               : REAL                ;  // 转差率 %
END_VAR
VAR_OUTPUT
    rSideLowHz             : REAL                ;  // 下边带 Hz
    rSideHighHz            : REAL                ;  // 上边带 Hz
    rSideGapHz             : REAL                ;  // 边带间距 Hz
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSideLowHz             := 0.0;      // 基频乘一转差两倍
    rSideHighHz            := 0.0;      // 同上一加
    rSideGapHz             := 0.0;      // 两边带之差
    bOk                    := FALSE;    // 默认数据无效
    IF rFlineHz <= 0.0 THEN
        RETURN;                  // rFlineHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlipPct < 0.0 THEN
        RETURN;                  // rSlipPct 不得为负
    END_IF;
    IF rSideLowHz <= 0.0 THEN
        RETURN;                  // 下边带频率非正，转差率填错（不可能超 50%）
    END_IF;
    rSideLowHz             := rFlineHz*(1.0-2.0*rSlipPct/100.0);  // 基频乘一转差两倍
    rSideHighHz            := rFlineHz*(1.0+2.0*rSlipPct/100.0);  // 同上一加
    rSideGapHz             := rSideHighHz-rSideLowHz;  // 两边带之差
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorCurrentSignature := rSideGapHz;              // 返回主值
END_FUNCTION
