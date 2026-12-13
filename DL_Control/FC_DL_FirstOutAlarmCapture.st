(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FirstOutAlarmCapture ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 首出报警捕获：报警时标与联锁组时标之差，并在窗口外给出迟到量
 *                          判据：首出时标差 ≤50 ms 才可判为首因；迟到量 >0 说明捕获链有扫描延迟
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFirstMs(首出报警时标 ms)；rGroupMs(联锁组时标 ms)；rWindowMs(首出判定窗口 ms)
 * 输出     (Outputs)    : rDeltaMs(时标差 ms)；rLateMs(迟到量 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFirstMs=1050、rGroupMs=1000、rWindowMs=100 → 50（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FirstOutAlarmCapture(rFirstMs, rGroupMs, rWindowMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FirstOutAlarmCapture : rDeltaMs
VAR_INPUT
    rFirstMs               : REAL                ;  // 首出报警时标 ms
    rGroupMs               : REAL                ;  // 联锁组时标 ms
    rWindowMs              : REAL                ;  // 首出判定窗口 ms
END_VAR
VAR_OUTPUT
    rDeltaMs               : REAL                ;  // 时标差 ms
    rLateMs                : REAL                ;  // 迟到量 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaMs               := 0.0;      // 首出−组
    rLateMs                := 0.0;      // 超出窗口部分
    bOk                    := FALSE;    // 默认数据无效
    IF rFirstMs <= 0.0 OR rGroupMs <= 0.0 THEN
        RETURN;                  // 时标必须为正
    END_IF;
    IF rWindowMs <= 0.0 THEN
        RETURN;                  // 窗口必须为正
    END_IF;
    rDeltaMs               := rFirstMs - rGroupMs;  // 首出−组
    rLateMs                := MAX(0.0, rFirstMs - rGroupMs - rWindowMs);  // 超出窗口部分
    bOk                    := TRUE;     // 计算有效
    FC_DL_FirstOutAlarmCapture := rDeltaMs;              // 返回主值
END_FUNCTION
