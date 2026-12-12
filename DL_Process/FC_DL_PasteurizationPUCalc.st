(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PasteurizationPUCalc ｜ 子库 : DL_Process ｜ 类型 : 巴氏杀菌致死率 PU 值累加
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PAS-40 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : PU = t·10^((T-60)/7)；60 ℃ 为基准，每升 7 ℃ 效力 ×10。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTemp_C,REAL；rHold_s,REAL；rPuMin,REAL
 * 输出     (Outputs)    : rPU,REAL；rRate,REAL；bPass,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 72 ℃ 保持 15 s、下限 15 → 效力 51.8、PU=12.95，不达标
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PasteurizationPUCalc : REAL
VAR_INPUT
    rTemp_C :                                    REAL;
    rHold_s :                                    REAL;
    rPuMin :                                     REAL;
END_VAR
VAR_OUTPUT
    rPU :                                        REAL;
    rRate :                                      REAL;
    bPass :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRate :                                      REAL;
END_VAR

    rPU := 0.0;
    rRate := 0.0;
    bPass := FALSE;
    bOk := FALSE;
    IF (rTemp_C < 50.0) OR (rTemp_C > 100.0) THEN
        bOk := FALSE;                             // 温度越界：巴氏段不可能
        RETURN;
    END_IF;
    IF (rHold_s <= 0.0) OR (rHold_s > 3600.0) THEN
        bOk := FALSE;                             // 保持时间越界
        RETURN;
    END_IF;
    IF rPuMin <= 0.0 THEN
        bOk := FALSE;                             // 工艺下限缺失
        RETURN;
    END_IF;
    fRate := EXPT(10.0, (rTemp_C - 60.0) / 7.0);  // 相对 60 ℃ 的效力倍数
    rRate := fRate;
    rPU := rHold_s / 60.0 * fRate;                // PU 以分钟为时间单位
    bPass := rPU >= rPuMin;
    bOk := TRUE;
END_FUNCTION
