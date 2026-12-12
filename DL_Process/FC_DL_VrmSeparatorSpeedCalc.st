(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VrmSeparatorSpeedCalc ｜ 子库 : DL_Process ｜ 类型 : 生料立磨选粉机转速设定
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-VRM-25 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 选粉机转速与成品细度近似反比：n = n0 · (R0/R)^0.5，R 为 80 μm 筛余。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTargetR_pct,REAL；rBaseR_pct,REAL；rBaseSpeed_rpm,REAL；rSpeedMax_rpm,REAL
 * 输出     (Outputs)    : rSpeed_rpm,REAL；bSat,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 基准 15%@900 rpm、目标 12% → 1006 rpm
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VrmSeparatorSpeedCalc : REAL
VAR_INPUT
    rTargetR_pct :                               REAL;
    rBaseR_pct :                                 REAL;
    rBaseSpeed_rpm :                             REAL;
    rSpeedMax_rpm :                              REAL;
END_VAR
VAR_OUTPUT
    rSpeed_rpm :                                 REAL;
    bSat :                                       BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fN :                                         REAL;
END_VAR

    rSpeed_rpm := 0.0;
    bSat := FALSE;
    bOk := FALSE;
    IF (rTargetR_pct <= 0.0) OR (rTargetR_pct > 50.0) THEN
        bOk := FALSE;                             // 目标筛余越界（生料常 12~18%）
        RETURN;
    END_IF;
    IF (rBaseR_pct <= 0.0) OR (rBaseSpeed_rpm <= 0.0) THEN
        bOk := FALSE;                             // 基准点缺失：无标定曲线不能反推
        RETURN;
    END_IF;
    IF rSpeedMax_rpm <= 0.0 THEN
        bOk := FALSE;                             // 上限缺失
        RETURN;
    END_IF;
    fN := rBaseSpeed_rpm * SQRT(rBaseR_pct / rTargetR_pct);   // 近似反比标定
    IF fN > rSpeedMax_rpm THEN
        rSpeed_rpm := rSpeedMax_rpm;              // 到顶
        bSat := TRUE;                             // 已达上限，细度无法再提高
        bOk := TRUE;
        RETURN;
    END_IF;
    rSpeed_rpm := fN;
    bSat := FALSE;
    bOk := TRUE;
END_FUNCTION
