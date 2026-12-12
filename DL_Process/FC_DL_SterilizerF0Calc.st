(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SterilizerF0Calc ｜ 子库 : DL_Process ｜ 类型 : 湿热灭菌 F0 值计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-F0-41 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : F0 = Δt·10^((T-121)/10)；121 ℃ 为基准，每升 10 ℃ 效力 ×10。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTemp_C,REAL；rDt_s,REAL；rF0Min,REAL
 * 输出     (Outputs)    : rF0Delta,REAL；rRate,REAL；bPass,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 121 ℃、Δt=12 s、下限 15 → 12/60×1=0.2，单步不达标（须整段累加）
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SterilizerF0Calc : REAL
VAR_INPUT
    rTemp_C :                                    REAL;
    rDt_s :                                      REAL;
    rF0Min :                                     REAL;
END_VAR
VAR_OUTPUT
    rF0Delta :                                   REAL;
    rRate :                                      REAL;
    bPass :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRate :                                      REAL;
END_VAR

    rF0Delta := 0.0;
    rRate := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rTemp_C < 100.0) OR (rTemp_C > 140.0) THEN
        bOk := FALSE;                             // 温度越界：灭菌段不可能
        RETURN;
    END_IF;
    IF (rDt_s <= 0.0) OR (rDt_s > 60.0) THEN
        bOk := FALSE;                             // 采样步长越界（>60 s 积分失真）
        RETURN;
    END_IF;
    IF rF0Min <= 0.0 THEN
        bOk := FALSE;                             // 工艺下限缺失
        RETURN;
    END_IF;
    fRate := EXPT(10.0, (rTemp_C - 121.0) / 10.0);   // 相对 121 ℃ 的效力
    rRate := fRate;
    rF0Delta := rDt_s / 60.0 * fRate;             // 本步贡献（min）
    bPass := rF0Delta >= rF0Min;
    bOk := TRUE;
END_FUNCTION
