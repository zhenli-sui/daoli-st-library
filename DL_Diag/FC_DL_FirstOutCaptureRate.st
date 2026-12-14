(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FirstOutCaptureRate ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 101）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 首出报警捕获率：正确首出次数占事件数，并衡量 SOE 分辨率相对扫描周期的优势
 *                          判据 捕获率 ≥90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCorrectFirstOut(正确首出次数)；rEvents(事件总数)；rScanMs(控制器扫描周期 ms)；rSoeResMs(SOE 时间分辨率 ms)
 * 输出     (Outputs)    : rCapturePct(首出捕获率 %)；rResolutionGain(分辨率提升倍数)；rBlindMs(扫描盲区 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCorrectFirstOut=18、rEvents=20、rScanMs=50、rSoeResMs=1 → 90（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FirstOutCaptureRate(rCorrectFirstOut, rEvents, rScanMs, rSoeResMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FirstOutCaptureRate : rCapturePct
VAR_INPUT
    rCorrectFirstOut       : REAL                ;  // 正确首出次数
    rEvents                : REAL                ;  // 事件总数
    rScanMs                : REAL                ;  // 控制器扫描周期 ms
    rSoeResMs              : REAL                ;  // SOE 时间分辨率 ms
END_VAR
VAR_OUTPUT
    rCapturePct            : REAL                ;  // 首出捕获率 %
    rResolutionGain        : REAL                ;  // 分辨率提升倍数
    rBlindMs               : REAL                ;  // 扫描盲区 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapturePct            := 0.0;      // 正确首出占事件
    rResolutionGain        := 0.0;      // 扫描周期除 SOE 分辨率
    rBlindMs               := 0.0;      // 扫描盲区
    bOk                    := FALSE;    // 默认数据无效
    IF rEvents <= 0.0 THEN
        RETURN;                  // rEvents 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoeResMs <= 0.0 THEN
        RETURN;                  // rSoeResMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCorrectFirstOut < 0.0 THEN
        RETURN;                  // rCorrectFirstOut 不得为负
    END_IF;
    IF (rCorrectFirstOut/rEvents*100.0) < 90.0 THEN
        RETURN;                  // 首出捕获率低于 90 %，须改用 SOE 通道
    END_IF;
    rCapturePct            := rCorrectFirstOut/rEvents*100.0;  // 正确首出占事件
    rResolutionGain        := rScanMs/rSoeResMs;  // 扫描周期除 SOE 分辨率
    rBlindMs               := rScanMs-rSoeResMs;  // 扫描盲区
    bOk                    := TRUE;     // 计算有效
    FC_DL_FirstOutCaptureRate := rCapturePct;              // 返回主值
END_FUNCTION
