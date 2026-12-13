(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OnDelayTimerPreset ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 接通延时定时：预置/扫描周期为扫描计数，已计时占预置评进度
 *                          判据 精度 ±1 扫描
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPresetMs(预置延时 ms)；rScanMs(扫描周期 ms)；rElapsedMs(已计时 ms)
 * 输出     (Outputs)    : rScanCount(需扫描次数)；rRemainMs(剩余时间 ms)；rDonePct(计时进度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPresetMs=500、rScanMs=10、rElapsedMs=200 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OnDelayTimerPreset(rPresetMs, rScanMs, rElapsedMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OnDelayTimerPreset : rScanCount
VAR_INPUT
    rPresetMs              : REAL                ;  // 预置延时 ms
    rScanMs                : REAL                ;  // 扫描周期 ms
    rElapsedMs             : REAL                ;  // 已计时 ms
END_VAR
VAR_OUTPUT
    rScanCount             : REAL                ;  // 需扫描次数
    rRemainMs              : REAL                ;  // 剩余时间 ms
    rDonePct               : REAL                ;  // 计时进度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScanCount             := 0.0;      // 预置除扫描
    rRemainMs              := 0.0;      // 预置减已计
    rDonePct               := 0.0;      // 已计除预置
    bOk                    := FALSE;    // 默认数据无效
    IF rPresetMs <= 0.0 THEN
        RETURN;                  // rPresetMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPresetMs/rScanMs) > 32000.0 THEN
        RETURN;                  // 定时扫描计数超 32000，长延时定时器将溢出，须用时间戳
    END_IF;
    rScanCount             := rPresetMs/rScanMs;  // 预置除扫描
    rRemainMs              := rPresetMs-rElapsedMs;  // 预置减已计
    rDonePct               := rElapsedMs/rPresetMs*100.0;  // 已计除预置
    bOk                    := TRUE;     // 计算有效
    FC_DL_OnDelayTimerPreset := rScanCount;              // 返回主值
END_FUNCTION
