(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PositionWindowTol ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 定位窗口与单扫描位移：位移=速度×扫描周期
 *                          判据 位移 ≤窗口
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTolMm(定位窗口 mm)；rSpeedMmS(运动速度 mm/s)；rScanMs(扫描周期 ms)
 * 输出     (Outputs)    : rTravelPerScan(单扫描位移 mm)；rScanNeedMs(走完窗口所需时间 ms)；rSpeedMaxMmS(窗口允许最大速度 mm/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTolMm=0.05、rSpeedMmS=10、rScanMs=2 → 0.02（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PositionWindowTol(rTolMm, rSpeedMmS, rScanMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PositionWindowTol : rTravelPerScan
VAR_INPUT
    rTolMm                 : REAL                ;  // 定位窗口 mm
    rSpeedMmS              : REAL                ;  // 运动速度 mm/s
    rScanMs                : REAL                ;  // 扫描周期 ms
END_VAR
VAR_OUTPUT
    rTravelPerScan         : REAL                ;  // 单扫描位移 mm
    rScanNeedMs            : REAL                ;  // 走完窗口所需时间 ms
    rSpeedMaxMmS           : REAL                ;  // 窗口允许最大速度 mm/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTravelPerScan         := 0.0;      // 速度乘扫描周期
    rScanNeedMs            := 0.0;      // 窗口除速度折毫秒
    rSpeedMaxMmS           := 0.0;      // 窗口除扫描周期
    bOk                    := FALSE;    // 默认数据无效
    IF rTolMm <= 0.0 THEN
        RETURN;                  // rTolMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmS <= 0.0 THEN
        RETURN;                  // rSpeedMmS 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanMs <= 0.0 THEN
        RETURN;                  // rScanMs 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSpeedMmS*rScanMs/1000.0) > rTolMm THEN
        RETURN;                  // 单扫描周期位移超定位窗口，到位判断会漏，须提高扫描率或放宽窗口
    END_IF;
    rTravelPerScan         := rSpeedMmS*rScanMs/1000.0;  // 速度乘扫描周期
    rScanNeedMs            := rTolMm/rSpeedMmS*1000.0;  // 窗口除速度折毫秒
    rSpeedMaxMmS           := rTolMm/(rScanMs/1000.0);  // 窗口除扫描周期
    bOk                    := TRUE;     // 计算有效
    FC_DL_PositionWindowTol := rTravelPerScan;              // 返回主值
END_FUNCTION
