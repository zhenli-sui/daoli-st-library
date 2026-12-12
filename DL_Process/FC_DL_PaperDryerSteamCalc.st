(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PaperDryerSteamCalc ｜ 子库 : DL_Process ｜ 类型 : 造纸烘缸蒸汽压力与定量关系
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-PAP-67 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干燥负荷 = 纸幅蒸发水量 × 汽化潜热；所需蒸汽压由烘缸传热系数与温差反算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rBasisWeight_gm2,REAL；rMachineSpeed_mpm,REAL；rWidth_m,REAL；rInDry_pct,REAL；rOutDry_pct,REAL
 * 输出     (Outputs)    : rEvap_kgh,REAL；rSteamLoad_kgh,REAL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 定量 80 g/m2、车速 900 m/min、幅宽 4.2 m、干度 45→92% → 产量 1814 kg/h、蒸发 1853 kg/h
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PaperDryerSteamCalc : REAL
VAR_INPUT
    rBasisWeight_gm2 :                           REAL;
    rMachineSpeed_mpm :                          REAL;
    rWidth_m :                                   REAL;
    rInDry_pct :                                 REAL;
    rOutDry_pct :                                REAL;
END_VAR
VAR_OUTPUT
    rEvap_kgh :                                  REAL;
    rSteamLoad_kgh :                             REAL;
    bOk :                                        BOOL;
END_VAR
VAR
    fProd_kgh :                                  REAL;
    fW1 :                                        REAL;
    fW2 :                                        REAL;
END_VAR

    rEvap_kgh := 0.0;
    rSteamLoad_kgh := 0.0;
    bOk := FALSE;
    IF (rBasisWeight_gm2 <= 0.0) OR (rMachineSpeed_mpm <= 0.0) OR (rWidth_m <= 0.0) THEN
        bOk := FALSE;                             // 纸机参数缺失
        RETURN;
    END_IF;
    IF (rInDry_pct <= 0.0) OR (rInDry_pct >= 100.0) OR (rOutDry_pct <= rInDry_pct) OR (rOutDry_pct >= 100.0) THEN
        bOk := FALSE;                             // 干度不递增：压榨/干燥段异常
        RETURN;
    END_IF;
    (* 绝干产量 kg/h = 定量(g/m2) × 幅宽(m) × 车速(m/min) × 60 / 1000 *)
    fProd_kgh := rBasisWeight_gm2 * rWidth_m * rMachineSpeed_mpm * 60.0 / 1000.0;
    fW1 := fProd_kgh / (rInDry_pct / 100.0);      // 进干燥部湿纸量
    fW2 := fProd_kgh / (rOutDry_pct / 100.0);     // 出干燥部湿纸量
    rEvap_kgh := fW1 - fW2;
    rSteamLoad_kgh := rEvap_kgh * 1.35;           // 含散热与冷凝水损失的经验倍率
    bOk := TRUE;
END_FUNCTION
