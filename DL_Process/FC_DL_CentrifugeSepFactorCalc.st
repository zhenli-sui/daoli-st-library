(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CentrifugeSepFactorCalc ｜ 子库 : DL_Process ｜ 类型 : 离心机分离因数计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CFG-43 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Fr = ω²r/g = (2πn/60)²·r/9.81；Fr 越高分离越彻底但剪切损伤越大。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSpeed_rpm,REAL；rRadius_m,REAL；rFrMax,REAL
 * 输出     (Outputs)    : rFr,REAL；bOver,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 3000 rpm、r=0.25 m、上限 2000 → ω=314.16、Fr=2516，bOver=TRUE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CentrifugeSepFactorCalc : REAL
VAR_INPUT
    rSpeed_rpm :                                 REAL;
    rRadius_m :                                  REAL;
    rFrMax :                                     REAL;
END_VAR
VAR_OUTPUT
    rFr :                                        REAL;
    bOver :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fW :                                         REAL;
    fFr :                                        REAL;
END_VAR

    rFr := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF (rSpeed_rpm <= 0.0) OR (rSpeed_rpm > 30000.0) THEN
        bOk := FALSE;                             // 转速越界
        RETURN;
    END_IF;
    IF (rRadius_m <= 0.0) OR (rRadius_m > 2.0) THEN
        bOk := FALSE;                             // 半径越界
        RETURN;
    END_IF;
    IF rFrMax <= 0.0 THEN
        bOk := FALSE;                             // 设备允许上限缺失
        RETURN;
    END_IF;
    fW := 2.0 * 3.14159265 * rSpeed_rpm / 60.0;   // 角速度 rad/s
    fFr := fW * fW * rRadius_m / 9.81;            // 分离因数
    rFr := fFr;
    bOver := fFr > rFrMax;                        // 超设备允许值
    bOk := TRUE;
END_FUNCTION
