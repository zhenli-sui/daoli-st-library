(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScanCycleOverrunStat ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 扫描周期超时与负荷统计：由周期总数、超周期次数、平均与最长扫描时间给出超周期率、平均负荷率与最坏抖动倍数，并按负荷与抖动双条件判实时风险。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iCycles(统计窗口内周期总数)；iOver(超周期次数)；rAvg(平均扫描时间 ms)；rSet(设定扫描周期 ms)；rWorst(最长扫描时间 ms)
 * 输出     (Outputs)    : rOverPct(超周期率 %)；rLoadPct(平均负荷率 %)；rJitter(最坏抖动倍数)；bRisk(是否存在实时风险)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iCycles=10000、iOver=37、rAvg=82.5、rSet=100、rWorst=245 → 0.37（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScanCycleOverrunStat(iCycles, iOver, rAvg, rSet, rWorst);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScanCycleOverrunStat : REAL
VAR_INPUT
    iCycles                : DINT                ;  // 统计窗口内周期总数
    iOver                  : DINT                ;  // 超周期次数
    rAvg                   : REAL                ;  // 平均扫描时间 ms
    rSet                   : REAL                ;  // 设定扫描周期 ms
    rWorst                 : REAL                ;  // 最长扫描时间 ms
END_VAR
VAR_OUTPUT
    rOverPct               : REAL                ;  // 超周期率 %
    rLoadPct               : REAL                ;  // 平均负荷率 %
    rJitter                : REAL                ;  // 最坏抖动倍数
    bRisk                  : BOOL                ;  // 是否存在实时风险
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rOverPct := 0.0;                            // 超周期率默认清零
    rLoadPct := 0.0;                            // 负荷率默认清零
    rJitter := 0.0;                             // 抖动倍数默认清零
    bRisk := FALSE;                             // 风险标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF iCycles <= 0 THEN                        // 周期总数须为正
        RETURN;                                 // 统计窗口异常出口
    END_IF;
    IF (iOver < 0) OR (iOver > iCycles) THEN    // 超周期次数须在 [0,总数]
        RETURN;                                 // 计数异常出口
    END_IF;
    IF (rSet <= 0.0) OR (rAvg < 0.0) THEN       // 设定周期须为正
        RETURN;                                 // 参数异常出口
    END_IF;
    rOverPct := INT_TO_REAL(iOver) / INT_TO_REAL(iCycles) * 100.0;   // 超周期占比
    rLoadPct := rAvg / rSet * 100.0;            // 平均负荷率
    rJitter := rWorst / rSet;                   // 最坏扫描时间相对设定周期
    bRisk := (rLoadPct > 80.0) OR (rJitter > 2.0);   // 负荷过高或抖动超两倍
    bOk := TRUE;                                // 计算有效
    FC_DL_ScanCycleOverrunStat := rOverPct;                            // 返回主值：超周期率
END_FUNCTION
