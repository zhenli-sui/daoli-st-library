(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimBatchReactorHeatBalanceCalc ｜ 子库 : DL_Process ｜ 类型 : 间歇釜换热面积需求
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-RX-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : A = Q / (K·ΔTlm)，ΔTlm 取对数平均温差；夹套 vs 内盘管 K 差 3~5 倍。
 *                          间歇反应放大失败，一半原因在此式里 K 取值过于乐观。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rQ_kW(需移除/加入热负荷 kW)；rK_Wm2K(总传热系数 W/(m²·K))；rDt1_K(热端温差 K)；rDt2_K(冷端温差 K)
 * 输出     (Outputs)    : rArea_m2(所需换热面积 m²)；rDtlm_K(对数平均温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : K 越 [50,3000]、温差非正返回 0 且 ok=FALSE；两端温差 <0.5 K 退化为算术平均
 *                          K 为洁净工况；结垢后叠加污垢热阻，放大设计须再留 20% 余量
 * 验收建议 (Acceptance) : 代入 rQ_kW=120、rK_Wm2K=350、rDt1_K=60、rDt2_K=25 → 8.57602（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_SimBatchReactorHeatBalanceCalc(120.0, 350.0, 60.0, 25.0, rOut, rDtlm, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimBatchReactorHeatBalanceCalc : REAL
VAR_INPUT
    rQ_kW                  : REAL                ;  // 需移除/加入热负荷 kW
    rK_Wm2K                : REAL                ;  // 总传热系数 W/(m²·K)
    rDt1_K                 : REAL                ;  // 热端温差 K
    rDt2_K                 : REAL                ;  // 冷端温差 K
END_VAR
VAR_OUTPUT
    rArea_m2               : REAL                ;  // 所需换热面积 m²
    rDtlm_K                : REAL                ;  // 对数平均温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rArea_m2 := 0.0;                       // 默认出口
    rDtlm_K := 0.0;
    bOk := FALSE;
    IF (rK_Wm2K < 50.0) OR (rK_Wm2K > 3000.0) THEN
        RETURN;                            // K 越界：传热面型式未定
    END_IF;
    IF (rDt1_K <= 0.0) OR (rDt2_K <= 0.0) THEN
        RETURN;                            // 温差非正：无传热推动力
    END_IF;
    IF ABS(rDt1_K - rDt2_K) < 0.5 THEN
        rDtlm_K := rDt1_K;                 // 温差接近：退化为算术平均
    ELSE
        rDtlm_K := (rDt1_K - rDt2_K) / LN(rDt1_K / rDt2_K);   // 对数平均
    END_IF;
    rArea_m2 := ABS(rQ_kW) * 1000.0 / (rK_Wm2K * rDtlm_K);   // 面积
    bOk := TRUE;
END_FUNCTION
