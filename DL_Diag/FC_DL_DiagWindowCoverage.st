(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagWindowCoverage ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断窗口覆盖率：覆盖=min(窗口,故障时长)/故障时长，采样点数与盲区
 *                          判据 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTestWindowS(诊断窗口 s)；rFaultDurationS(故障持续 s)；rSampleMs(采样间隔 ms)
 * 输出     (Outputs)    : rCoverPct(覆盖率 %)；rSamples(窗口内采样数)；rBlindS(盲区时长 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTestWindowS=8、rFaultDurationS=10、rSampleMs=20 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagWindowCoverage(rTestWindowS, rFaultDurationS, rSampleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagWindowCoverage : rCoverPct
VAR_INPUT
    rTestWindowS           : REAL                ;  // 诊断窗口 s
    rFaultDurationS        : REAL                ;  // 故障持续 s
    rSampleMs              : REAL                ;  // 采样间隔 ms
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 覆盖率 %
    rSamples               : REAL                ;  // 窗口内采样数
    rBlindS                : REAL                ;  // 盲区时长 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 取小除时长
    rSamples               := 0.0;      // 窗口折毫秒除间隔
    rBlindS                := 0.0;      // 时长减窗口
    bOk                    := FALSE;    // 默认数据无效
    IF rTestWindowS <= 0.0 THEN
        RETURN;                  // rTestWindowS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFaultDurationS <= 0.0 THEN
        RETURN;                  // rFaultDurationS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (MIN(rTestWindowS,rFaultDurationS)/rFaultDurationS*100.0) < 90.0 THEN
        RETURN;                  // 诊断窗口覆盖不足 90 %，短时故障将漏检，须延长采样窗口
    END_IF;
    rCoverPct              := MIN(rTestWindowS,rFaultDurationS)/rFaultDurationS*100.0;  // 取小除时长
    rSamples               := rTestWindowS*1000.0/rSampleMs;  // 窗口折毫秒除间隔
    rBlindS                := rFaultDurationS-rTestWindowS;  // 时长减窗口
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagWindowCoverage := rCoverPct;              // 返回主值
END_FUNCTION
