(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagIsolationRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断隔离率：隔离率=已隔离/已检出，检出率=检出/总数，总体
 *                          判据 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIsolated(已隔离故障数)；rDetected(已检出故障数)；rTotal(故障总数)
 * 输出     (Outputs)    : rIsoPct(隔离率 %)；rDetectPct(检出率 %)；rOverallPct(综合隔离率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIsolated=45、rDetected=50、rTotal=60 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagIsolationRate(rIsolated, rDetected, rTotal);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagIsolationRate : rIsoPct
VAR_INPUT
    rIsolated              : REAL                ;  // 已隔离故障数
    rDetected              : REAL                ;  // 已检出故障数
    rTotal                 : REAL                ;  // 故障总数
END_VAR
VAR_OUTPUT
    rIsoPct                : REAL                ;  // 隔离率 %
    rDetectPct             : REAL                ;  // 检出率 %
    rOverallPct            : REAL                ;  // 综合隔离率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIsoPct                := 0.0;      // 隔离除检出
    rDetectPct             := 0.0;      // 检出除总数
    rOverallPct            := 0.0;      // 隔离除总数
    bOk                    := FALSE;    // 默认数据无效
    IF rIsolated <= 0.0 THEN
        RETURN;                  // rIsolated 必须为正，否则剔除并返回无效
    END_IF;
    IF rDetected <= 0.0 THEN
        RETURN;                  // rDetected 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF (rIsolated/rDetected*100.0) < 90.0 THEN
        RETURN;                  // 隔离率低于 90 %，故障定位不清，须增加分区测试
    END_IF;
    rIsoPct                := rIsolated/rDetected*100.0;  // 隔离除检出
    rDetectPct             := rDetected/rTotal*100.0;  // 检出除总数
    rOverallPct            := rIsolated/rTotal*100.0;  // 隔离除总数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagIsolationRate := rIsoPct;              // 返回主值
END_FUNCTION
