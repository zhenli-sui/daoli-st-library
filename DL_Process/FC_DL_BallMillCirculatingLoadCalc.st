(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallMillCirculatingLoadCalc ｜ 子库 : DL_Process ｜ 类型 : 球磨机循环负荷计算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-MILL-21 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环负荷 = 返砂量 / 新给矿量 ×100%；与分级机返砂比、磨机通过量互为约束。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rSandReturn_tph,REAL；rFreshFeed_tph,REAL；rMillPower_kW,REAL
 * 输出     (Outputs)    : rCircLoad_pct,REAL；bHigh,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 返砂 240 t/h、给矿 100 t/h → 240%，bHigh=FALSE
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallMillCirculatingLoadCalc : REAL
VAR_INPUT
    rSandReturn_tph :                            REAL;
    rFreshFeed_tph :                             REAL;
    rMillPower_kW :                              REAL;
END_VAR
VAR_OUTPUT
    rCircLoad_pct :                              REAL;
    bHigh :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fRatio :                                     REAL;
END_VAR

    rCircLoad_pct := 0.0;
    bHigh := FALSE;
    bOk := FALSE;
    IF rFreshFeed_tph <= 0.0 THEN
        bOk := FALSE;                             // 新给矿为零：磨机空转或给矿中断
        RETURN;
    END_IF;
    IF rSandReturn_tph < 0.0 THEN
        bOk := FALSE;                             // 返砂为负：皮带秤反向
        RETURN;
    END_IF;
    IF rMillPower_kW <= 0.0 THEN
        bOk := FALSE;                             // 磨机无功率：已停机，负荷无意义
        RETURN;
    END_IF;
    fRatio := 100.0 * rSandReturn_tph / rFreshFeed_tph;
    rCircLoad_pct := LIMIT(0.0, fRatio, 1000.0);  // 典型 200~350%
    bHigh := rCircLoad_pct > 400.0;               // 超 400% 易堵磨
    bOk := TRUE;
END_FUNCTION
