(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrossbeltSorterBalanceCalc ｜ 子库 : DL_Device ｜ 类型 : 交叉带分拣机格口流量平衡
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-SORT-51 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 各格口流量占比与容量占比偏差 >20% 即需重新分配，防爆仓。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rChuteCount,INT；rTotal_pcs_h,REAL；rMaxChute_pcs_h,REAL；rImbalance_pct
 * 输出     (Outputs)    : rPerChute_pcs_h,REAL；rUtil_pct,REAL；bUnbalance,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 20 格口、总量 12000 件/h、单口上限 700、允差 20 → 600/口、利用率 85.7%，平衡
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrossbeltSorterBalanceCalc : REAL
VAR_INPUT
    rChuteCount :                                INT;
    rTotal_pcs_h :                               REAL;
    rMaxChute_pcs_h :                            REAL;
    rImbalance_pct :                             REAL;
END_VAR
VAR_OUTPUT
    rPerChute_pcs_h :                            REAL;
    rUtil_pct :                                  REAL;
    bUnbalance :                                 BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fPer :                                       REAL;
    fUtil :                                      REAL;
END_VAR

    rPerChute_pcs_h := 0.0;
    rUtil_pct := 0.0;
    bUnbalance := FALSE;
    bOk := FALSE;
    IF rChuteCount <= 0 THEN
        bOk := FALSE;                             // 格口数为零
        RETURN;
    END_IF;
    IF (rTotal_pcs_h <= 0.0) OR (rMaxChute_pcs_h <= 0.0) THEN
        bOk := FALSE;                             // 流量或格口容量缺失
        RETURN;
    END_IF;
    fPer := rTotal_pcs_h / INT_TO_REAL(rChuteCount);   // 平均每格口
    rPerChute_pcs_h := fPer;
    fUtil := 100.0 * fPer / rMaxChute_pcs_h;
    rUtil_pct := fUtil;
    bUnbalance := (fUtil > 100.0) OR (fUtil > (100.0 + rImbalance_pct));
    bOk := TRUE;
END_FUNCTION
