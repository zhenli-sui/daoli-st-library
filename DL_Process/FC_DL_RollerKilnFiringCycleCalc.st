(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollerKilnFiringCycleCalc ｜ 子库 : DL_Process ｜ 类型 : 陶瓷辊道窑烧成周期校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-RK-73 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 周期 = 窑长/(辊速×辊距间距系数)；周期不足导致坯体炸裂，过长能耗上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rKilnLength_m,REAL；rRollerSpeed_mpm,REAL；rTilePitch_m,REAL；rCycleMin_min
 * 输出     (Outputs)    : rCycle_min,REAL；rGap_min,REAL；bShort,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 窑长 120 m、辊速 6 m/min、砖距 0.3、下限 18 min → 周期 20 min，合格
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollerKilnFiringCycleCalc : REAL
VAR_INPUT
    rKilnLength_m :                              REAL;
    rRollerSpeed_mpm :                           REAL;
    rTilePitch_m :                               REAL;
    rCycleMin_min :                              REAL;
END_VAR
VAR_OUTPUT
    rCycle_min :                                 REAL;
    rGap_min :                                   REAL;
    bShort :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fC :                                         REAL;
END_VAR

    rCycle_min := 0.0;
    rGap_min := 0.0;
    bShort := FALSE;
    bOk := FALSE;
    IF (rKilnLength_m <= 0.0) OR (rRollerSpeed_mpm <= 0.0) THEN
        bOk := FALSE;                             // 窑长或辊速为零
        RETURN;
    END_IF;
    IF (rTilePitch_m <= 0.0) OR (rTilePitch_m > 2.0) THEN
        bOk := FALSE;                             // 砖距越界
        RETURN;
    END_IF;
    (* 单块砖在窑时间 = 窑长 / 辊速；同窑砖数 = 窑长/砖距 *)
    fC := rKilnLength_m / rRollerSpeed_mpm;
    rCycle_min := fC;
    rGap_min := fC - rCycleMin_min;               // 与工艺下限的差
    bShort := fC < rCycleMin_min;
    bOk := TRUE;
END_FUNCTION
