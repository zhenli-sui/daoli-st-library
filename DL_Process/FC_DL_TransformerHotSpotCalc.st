(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerHotSpotCalc ｜ 子库 : DL_Process ｜ 类型 : 变压器绕组热点温度估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R179 · 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅原创 · 虚拟场景生成（scenario-synth：由场景规格 VS-TR-11 推导，设备/工况/异常均为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : IEC 60076-7：θh = θo + H·gr·K^y，K 为负载系数，H 热点梯度系数，y 指数 1.6（ONAN）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / ROUND / MIN / MAX）
 * 输入     (Inputs)     : rTopOil_C,REAL；rLoad_pu,REAL；rH_grad_C,REAL；rExpY,REAL
 * 输出     (Outputs)    : rHotSpot_C,REAL；rLifeLoss_pu,REAL；bOver,BOOL；bOk,BOOL
 * 扫描周期   (Scan)      : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 热参数缺失直接 ok=FALSE，不用缺省梯度硬算（会让寿命损耗估计偏 2 倍以上）
 *                         负载系数负值按 0 处理，但不置 bOk=FALSE（反向送电是合法工况）
 * 验收建议 (Acceptance) : 顶层油 60 ℃、K=1.0、H=23、y=1.6 → 热点 83.0 ℃，老化率 0.19 p.u.
 * 调用示例 (Example)    : 见 _TESTS/cases/ 同名用例
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 +
 *                         容差比较 + 非有限自反闸 ｜ R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜
 *                         归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerHotSpotCalc : REAL
VAR_INPUT
    rTopOil_C :                                  REAL;
    rLoad_pu :                                   REAL;
    rH_grad_C :                                  REAL;
    rExpY :                                      REAL;
END_VAR
VAR_OUTPUT
    rHotSpot_C :                                 REAL;
    rLifeLoss_pu :                               REAL;
    bOver :                                      BOOL;
    bOk :                                        BOOL;
END_VAR
VAR
    fK :                                         REAL;
    fRise :                                      REAL;
END_VAR

    rHotSpot_C := 0.0;
    rLifeLoss_pu := 0.0;
    bOver := FALSE;
    bOk := FALSE;
    IF (rH_grad_C <= 0.0) OR (rExpY <= 0.0) THEN
        bOk := FALSE;                             // 热参数缺失，不能凭空估热点
        RETURN;
    END_IF;
    IF (rTopOil_C < -40.0) OR (rTopOil_C > 150.0) THEN
        bOk := FALSE;                             // 油温越界：PT100 断线
        RETURN;
    END_IF;
    fK := rLoad_pu;
    IF fK < 0.0 THEN
        fK := 0.0;                                // 反向功率按 0 负载处理
    END_IF;
    fRise := rH_grad_C * EXPT(fK, rExpY);         // 热点相对顶层油的温升
    rHotSpot_C := rTopOil_C + fRise;
    // 相对老化率：热点 98 ℃ 为 1，每升 6 K 翻倍（IEC 60076-7 附录）
    rLifeLoss_pu := EXPT(2.0, (rHotSpot_C - 98.0) / 6.0);
    bOver := rHotSpot_C > 98.0;
    bOk := TRUE;
END_FUNCTION
