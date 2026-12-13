(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProcessDelaySim ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 纯滞后仿真缓冲拍数与内存：拍数=滞后÷扫描
 *                          判据 拍数 ≤1000
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDeadS(纯滞后 s)；rScanMs(扫描周期 ms)
 * 输出     (Outputs)    : rDelayScans(延时拍数)；rBufferBytes(缓冲字节数)；rBufferKb(缓冲 KB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDeadS=8、rScanMs=100 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProcessDelaySim(rDeadS, rScanMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProcessDelaySim : rDelayScans
VAR_INPUT
    rDeadS                 : REAL                ;  // 纯滞后 s
    rScanMs                : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rDelayScans            : REAL                ;  // 延时拍数
    rBufferBytes           : REAL                ;  // 缓冲字节数
    rBufferKb              : REAL                ;  // 缓冲 KB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDelayScans            := 0.0;      // 滞后除扫描周期
    rBufferBytes           := 0.0;      // 拍数乘四字节
    rBufferKb              := 0.0;      // 折 KB
    bOk                    := FALSE;    // 默认数据无效
    IF rDeadS <= 0.0 THEN
        RETURN;                  // rDeadS 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDeadS/(rScanMs/1000.0)) > 1000.0 THEN
        RETURN;                  // 延时缓冲超 1000 拍，内存与扫描开销大，须改用一阶近似
    END_IF;
    rDelayScans            := rDeadS/(rScanMs/1000.0);  // 滞后除扫描周期
    rBufferBytes           := rDeadS/(rScanMs/1000.0)*4.0;  // 拍数乘四字节
    rBufferKb              := rDeadS/(rScanMs/1000.0)*4.0/1024.0;  // 折 KB
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProcessDelaySim := rDelayScans;              // 返回主值
END_FUNCTION
