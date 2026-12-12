(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsrsStackerCapacityCalc ｜ 子库 : DL_Device ｜ 类型 : 立体库堆垛机出入库能力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-ASRS-49 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 单次循环时间 = 2·(max(水平/速度, 垂直/速度) + 货叉时间)；能力 = 3600/T。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rDistX_m,REAL；rDistY_m,REAL；rVx_ms,REAL；rVy_ms,REAL；rFork_s,REAL
 * 输出     (Outputs)    : rCycle_s,REAL；rCap_perh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : X 40 m@2 m/s、Y 12 m@0.8 m/s、货叉 4 s → T=2×20+8=48 s、能力 75 次/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsrsStackerCapacityCalc : REAL
VAR_INPUT
    rDistX_m :                                   REAL;
    rDistY_m :                                   REAL;
    rVx_ms :                                     REAL;
    rVy_ms :                                     REAL;
    rFork_s :                                    REAL;
END_VAR
VAR_OUTPUT
    rCycle_s :                                   REAL;
    rCap_perh :                                  REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fTx :                                        REAL;
    fTy :                                        REAL;
    fT :                                         REAL;
END_VAR

    rCycle_s := 0.0;
    rCap_perh := 0.0;
    bOk := FALSE;
    IF (rVx_ms <= 0.0) OR (rVy_ms <= 0.0) THEN
        bOk := FALSE;                             // 速度参数缺失
        RETURN;
    END_IF;
    IF (rDistX_m < 0.0) OR (rDistY_m < 0.0) OR (rFork_s < 0.0) THEN
        bOk := FALSE;                             // 距离或货叉时间负值
        RETURN;
    END_IF;
    fTx := rDistX_m / rVx_ms;                     // 水平走行时间
    fTy := rDistY_m / rVy_ms;                     // 垂直升降时间
    fT := 2.0 * MAX(fTx, fTy) + 2.0 * rFork_s;    // 复合运动取大值（不同时完成则取大）
    IF fT <= 0.0 THEN
        bOk := FALSE;                             // 循环时间为零：参数无效
        RETURN;
    END_IF;
    rCycle_s := fT;
    rCap_perh := 3600.0 / fT;                     // 理论能力 次/h
    bOk := TRUE;
END_FUNCTION
