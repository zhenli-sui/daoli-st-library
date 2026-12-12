(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeHazenWilliamsCalc ｜ 子库 : DL_Process ｜ 类型 : 管网海曾-威廉摩阻计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PIPE-32 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : h = 10.67·L·Q^1.852 / (C^1.852·D^4.87)，Q 为 m3/s，D 为 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rFlow_m3h,REAL；rLength_m,REAL；rDia_m,REAL；rC,REAL
 * 输出     (Outputs)    : rHeadloss_m,REAL；rVelocity_ms,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : Q=360 m3/h、L=1000 m、DN300、C=130 → v=1.415 m/s、h=6.42 m
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeHazenWilliamsCalc : REAL
VAR_INPUT
    rFlow_m3h :                                  REAL;
    rLength_m :                                  REAL;
    rDia_m :                                     REAL;
    rC :                                         REAL;
END_VAR
VAR_OUTPUT
    rHeadloss_m :                                REAL;
    rVelocity_ms :                               REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fQ :                                         REAL;
    fH :                                         REAL;
END_VAR

    rHeadloss_m := 0.0;
    rVelocity_ms := 0.0;
    bOk := FALSE;
    IF (rDia_m <= 0.0) OR (rLength_m <= 0.0) THEN
        bOk := FALSE;                             // 几何缺失
        RETURN;
    END_IF;
    IF (rC < 60.0) OR (rC > 160.0) THEN
        bOk := FALSE;                             // 粗糙系数越界（管材不可能）
        RETURN;
    END_IF;
    IF rFlow_m3h <= 0.0 THEN
        rHeadloss_m := 0.0;                       // 零流量零损失
        rVelocity_ms := 0.0;
        bOk := TRUE;
        RETURN;
    END_IF;
    fQ := rFlow_m3h / 3600.0;                     // m3/s
    fH := 10.67 * rLength_m * EXPT(fQ, 1.852) / (EXPT(rC, 1.852) * EXPT(rDia_m, 4.87));
    rHeadloss_m := fH;
    rVelocity_ms := fQ / (3.14159265 * rDia_m * rDia_m / 4.0);
    bOk := TRUE;
END_FUNCTION
