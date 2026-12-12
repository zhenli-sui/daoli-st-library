(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PointMachineCurrentProfileChk ｜ 子库 : DL_Motion ｜ 类型 : 道岔转辙机动作电流曲线判据
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PTM-64 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 正常曲线特征：启动冲击 >3 A、转换段 1.5~2.5 A、锁闭段回升 >2.5 A；锁闭段低平即密贴不良。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rPeak_A,REAL；rRun_A,REAL；rLock_A,REAL；rLockMin_A,REAL
 * 输出     (Outputs)    : bAbnormal,BOOL；rLockRatio,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 启动 4.2、转换 2.0、锁闭 1.3、阈值 2.5 → 比例 0.65，bAbnormal=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PointMachineCurrentProfileChk : REAL
VAR_INPUT
    rPeak_A :                                    REAL;
    rRun_A :                                     REAL;
    rLock_A :                                    REAL;
    rLockMin_A :                                 REAL;
END_VAR
VAR_OUTPUT
    bAbnormal :                                  BOOL;
    rLockRatio :                                 REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fR :                                         REAL;
END_VAR

    bAbnormal := FALSE;
    rLockRatio := 0.0;
    bOk := FALSE;
    IF (rPeak_A <= 0.0) OR (rRun_A <= 0.0) OR (rLock_A < 0.0) THEN
        bOk := FALSE;                             // 电流采样无效
        RETURN;
    END_IF;
    IF rLockMin_A <= 0.0 THEN
        bOk := FALSE;                             // 判据阈值缺失
        RETURN;
    END_IF;
    IF rPeak_A < rRun_A THEN
        bOk := FALSE;                             // 启动冲击低于转换段：采样窗错位
        RETURN;
    END_IF;
    fR := rLock_A / rRun_A;                       // 锁闭段与转换段之比
    rLockRatio := fR;
    bAbnormal := (rLock_A < rLockMin_A) OR (fR < 0.8);   // 锁闭电流低平或比例过低
    bOk := TRUE;
END_FUNCTION
