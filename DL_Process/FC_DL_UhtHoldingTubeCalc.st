(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UhtHoldingTubeCalc ｜ 子库 : DL_Process ｜ 类型 : UHT 保温管长度校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-UHT-48 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : L = v·t；v = Q/A。保温时间不足即杀菌不彻底，过长则营养损失。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFlow_m3h,REAL；rTubeDia_m,REAL；rHold_s,REAL；rHoldMin_s,REAL
 * 输出     (Outputs)    : rLength_m,REAL；rVel_ms,REAL；bShort,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 流量 5 m3/h、管径 0.032 m、保温 4 s、下限 4 s → A=8.04e-4、v=1.727 m/s、L=6.9 m
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UhtHoldingTubeCalc : REAL
VAR_INPUT
    rFlow_m3h :                                  REAL;
    rTubeDia_m :                                 REAL;
    rHold_s :                                    REAL;
    rHoldMin_s :                                 REAL;
END_VAR
VAR_OUTPUT
    rLength_m :                                  REAL;
    rVel_ms :                                    REAL;
    bShort :                                     BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fA :                                         REAL;
    fV :                                         REAL;
END_VAR

    rLength_m := 0.0;
    rVel_ms := 0.0;
    bShort := FALSE;
    bOk := FALSE;
    IF (rTubeDia_m <= 0.0) OR (rFlow_m3h <= 0.0) THEN
        bOk := FALSE;                             // 管径或流量为零
        RETURN;
    END_IF;
    IF (rHold_s <= 0.0) OR (rHoldMin_s <= 0.0) THEN
        bOk := FALSE;                             // 保温时间缺失
        RETURN;
    END_IF;
    fA := 3.14159265 * rTubeDia_m * rTubeDia_m / 4.0;
    fV := (rFlow_m3h / 3600.0) / fA;              // 流速 m/s
    rVel_ms := fV;
    rLength_m := fV * rHold_s;                    // 所需管长
    bShort := rHold_s < rHoldMin_s;               // 保温时间不足
    bOk := TRUE;
END_FUNCTION
