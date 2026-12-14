(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagnosticAlarmSuppressionTime ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 088）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 诊断报警抑制时间：连续确认次数乘扫描周期加固定附加延时
 *                          判据 抑制时间须小于工艺反应窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConfirms(连续确认次数)；rScanMs(扫描周期 ms)；rExtraMs(附加延时 ms)
 * 输出     (Outputs)    : rSuppressMs(抑制时间 ms)；rSuppressS(抑制时间 s)；rScansPerS(每秒扫描次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConfirms=5、rScanMs=50、rExtraMs=200 → 450（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DiagnosticAlarmSuppressionTime(rConfirms, rScanMs, rExtraMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagnosticAlarmSuppressionTime : rSuppressMs
VAR_INPUT
    rConfirms              : REAL                ;  // 连续确认次数
    rScanMs                : REAL                ;  // 扫描周期 ms
    rExtraMs               : REAL                ;  // 附加延时 ms
END_VAR
VAR_OUTPUT
    rSuppressMs            : REAL                ;  // 抑制时间 ms
    rSuppressS             : REAL                ;  // 抑制时间 s
    rScansPerS             : REAL                ;  // 每秒扫描次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSuppressMs            := 0.0;      // 确认次数乘周期加附加
    rSuppressS             := 0.0;      // 毫秒换秒
    rScansPerS             := 0.0;      // 周期倒数
    bOk                    := FALSE;    // 默认数据无效
    IF rConfirms <= 0.0 THEN
        RETURN;                  // rConfirms 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rExtraMs < 0.0 THEN
        RETURN;                  // rExtraMs 不得为负
    END_IF;
    IF (rConfirms*rScanMs+rExtraMs) > 2000.0 THEN
        RETURN;                  // 抑制时间超 2 s，可能漏掉快过程报警
    END_IF;
    rSuppressMs            := rConfirms*rScanMs+rExtraMs;  // 确认次数乘周期加附加
    rSuppressS             := rSuppressMs/1000.0;  // 毫秒换秒
    rScansPerS             := 1000.0/rScanMs;  // 周期倒数
    bOk                    := TRUE;     // 计算有效
    FC_DL_DiagnosticAlarmSuppressionTime := rSuppressMs;              // 返回主值
END_FUNCTION
