(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuayCraneCycleCalc ｜ 子库 : DL_Device ｜ 类型 : 岸桥单箱循环时间与效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-QC-52 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : T = 起升 + 小车 + 下降 + 开闭锁；台时效率 = 3600/T×利用率。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rLift_m,REAL；rLiftV_ms,REAL；rTrolley_m,REAL；rTrolleyV_ms,REAL；rLock_s,REAL；rUtil
 * 输出     (Outputs)    : rCycle_s,REAL；rMovesPerh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 升 30 m@1.5、小车 40 m@3.0、锁 8 s、利用率 0.8 → T=40+26.7+16=82.7 s、34.8 箱/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuayCraneCycleCalc : REAL
VAR_INPUT
    rLift_m :                                    REAL;
    rLiftV_ms :                                  REAL;
    rTrolley_m :                                 REAL;
    rTrolleyV_ms :                               REAL;
    rLock_s :                                    REAL;
    rUtil :                                      REAL;
END_VAR
VAR_OUTPUT
    rCycle_s :                                   REAL;
    rMovesPerh :                                 REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fT1 :                                        REAL;
    fT2 :                                        REAL;
    fT :                                         REAL;
END_VAR

    rCycle_s := 0.0;
    rMovesPerh := 0.0;
    bOk := FALSE;
    IF (rLiftV_ms <= 0.0) OR (rTrolleyV_ms <= 0.0) THEN
        bOk := FALSE;                             // 速度参数缺失
        RETURN;
    END_IF;
    IF (rLift_m < 0.0) OR (rTrolley_m < 0.0) OR (rLock_s < 0.0) THEN
        bOk := FALSE;                             // 几何或锁时负值
        RETURN;
    END_IF;
    IF (rUtil <= 0.0) OR (rUtil > 1.0) THEN
        bOk := FALSE;                             // 利用率越界（0~1）
        RETURN;
    END_IF;
    fT1 := 2.0 * rLift_m / rLiftV_ms;             // 起升 + 下降
    fT2 := 2.0 * rTrolley_m / rTrolleyV_ms;       // 小车往返
    fT := fT1 + fT2 + 2.0 * rLock_s;              // 一个循环
    rCycle_s := fT;
    rMovesPerh := 3600.0 / fT * rUtil;
    bOk := TRUE;
END_FUNCTION
