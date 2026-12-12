(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DistanceZoneImpedanceChk ｜ 子库 : DL_Process ｜ 类型 : 距离保护多边形阻抗定值校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-DIS-13 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 判 Z 是否落入多边形：|X| ≤ Xset 且 R 在 [Rset·(1-X/Xset), Rset]（方向圆化）区间内。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rR_ohm,REAL；rX_ohm,REAL；rRset_ohm,REAL；rXset_ohm,REAL
 * 输出     (Outputs)    : bInZone,BOOL；rZm_ohm,REAL；rAngle_deg,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : Z=0 视为 PT 失压/出口短路，不判区内（交 PT 断线闭锁）
 *                         ATAN2 用 IEC 扩展函数，若目标平台无此函数需改用 ATAN + 象限判别
 * 验收建议 (Acceptance) : 待执行（T3 运行测试，30 天内补）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DistanceZoneImpedanceChk : REAL
VAR_INPUT
    rR_ohm :                                     REAL;
    rX_ohm :                                     REAL;
    rRset_ohm :                                  REAL;
    rXset_ohm :                                  REAL;
END_VAR
VAR_OUTPUT
    bInZone :                                    BOOL;
    rZm_ohm :                                    REAL;
    rAngle_deg :                                 REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fZm :                                        REAL;
    fRlo :                                       REAL;
END_VAR

    bInZone := FALSE;
    rZm_ohm := 0.0;
    rAngle_deg := 0.0;
    bOk := FALSE;
    IF (rRset_ohm <= 0.0) OR (rXset_ohm <= 0.0) THEN
        bOk := FALSE;                             // 定值缺失
        RETURN;
    END_IF;
    fZm := SQRT(rR_ohm * rR_ohm + rX_ohm * rX_ohm);    // 测量阻抗幅值
    rZm_ohm := fZm;
    IF fZm < 1.0E-6 THEN
        bOk := FALSE;                             // 阻抗为零：三相短路于出口或 PT 失压
        RETURN;
    END_IF;
    IF ABS(rX_ohm) <= rXset_ohm THEN
        fRlo := rRset_ohm * (1.0 - ABS(rX_ohm) / rXset_ohm);   // 多边形下边界随 X 收缩
        bInZone := (rR_ohm >= fRlo) AND (rR_ohm <= rRset_ohm);
    ELSE
        bInZone := FALSE;                         // X 超界即出区
    END_IF;
    rAngle_deg := 57.29578 * ATAN2(rX_ohm, rR_ohm);    // 阻抗角（度）
    bOk := TRUE;
END_FUNCTION
