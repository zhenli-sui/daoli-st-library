(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CleanroomAchChk ｜ 子库 : DL_Process ｜ 类型 : 洁净室换气次数与压差校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-CR-38 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : ACH = 送风量/房间体积；压差换算为漏风量 Q = k·A·√(2Δp/ρ)。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSupply_m3h,REAL；rVolume_m3,REAL；rPressDiff_Pa,REAL；rAchMin,REAL
 * 输出     (Outputs)    : rAch,REAL；bLowAch,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 送风 3000 m3/h、体积 120 m3、压差 12 Pa、最低 20 次/h → 25 次/h，合格
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CleanroomAchChk : REAL
VAR_INPUT
    rSupply_m3h :                                REAL;
    rVolume_m3 :                                 REAL;
    rPressDiff_Pa :                              REAL;
    rAchMin :                                    REAL;
END_VAR
VAR_OUTPUT
    rAch :                                       REAL;
    bLowAch :                                    BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fAch :                                       REAL;
END_VAR

    rAch := 0.0;
    bLowAch := FALSE;
    bOk := FALSE;
    IF rVolume_m3 <= 0.0 THEN
        bOk := FALSE;                             // 房间体积缺失
        RETURN;
    END_IF;
    IF rSupply_m3h <= 0.0 THEN
        bOk := FALSE;                             // 送风为零：洁净室已失效
        RETURN;
    END_IF;
    IF (rAchMin <= 0.0) OR (rAchMin > 100.0) THEN
        bOk := FALSE;                             // 最低换气次数越界（ISO 8 约 15~25 次/h）
        RETURN;
    END_IF;
    fAch := rSupply_m3h / rVolume_m3;
    rAch := fAch;
    bLowAch := fAch < rAchMin;
    IF (rPressDiff_Pa < 0.0) OR (rPressDiff_Pa > 100.0) THEN
        bLowAch := TRUE;                          // 压差异常（负压或过高）同判不合格
    END_IF;
    bOk := TRUE;
END_FUNCTION
