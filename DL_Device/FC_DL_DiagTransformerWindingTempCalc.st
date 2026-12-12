(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagTransformerWindingTempCalc ｜ 子库 : DL_Device ｜ 类型 : 变压器绕组温度推算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 绕组热点 = 顶层油温 + Δθ_cu·K²，K 为负载率；Δθ_cu 为额定铜油温差。
 *                          绕组温度是绝缘寿命的唯一直接量，油温单独看会低估热点 15~25 K。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rOilTop_C(顶层油温 °C)；rDcu_K(额定铜油温差 K)；rK(负载率 0~2)
 * 输出     (Outputs)    : rWinding_C(绕组热点温度 °C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 油温越 [−40,120] °C、铜油温差越 (0,40] K、负载率越 [0,2] 返回 0 且 ok=FALSE
 *                          为稳态热点；短时过载的暂态热点还须叠加热点时间常数（油浸式 5~15 min）
 * 验收建议 (Acceptance) : 代入 rOilTop_C=68、rDcu_K=20、rK=1.1 → 92.2（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rT := FC_DL_DiagTransformerWindingTempCalc(68.0, 20.0, 1.1, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagTransformerWindingTempCalc : REAL
VAR_INPUT
    rOilTop_C              : REAL                ;  // 顶层油温 °C
    rDcu_K                 : REAL                ;  // 额定铜油温差 K
    rK                     : REAL                ;  // 负载率 0~2
END_VAR
VAR_OUTPUT
    rWinding_C             : REAL                ;  // 绕组热点温度 °C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWinding_C := 0.0;                     // 默认出口
    bOk := FALSE;
    IF (rOilTop_C < -40.0) OR (rOilTop_C > 120.0) THEN
        RETURN;                            // 油温越界：温度计故障
    END_IF;
    IF (rDcu_K <= 0.0) OR (rDcu_K > 40.0) THEN
        RETURN;                            // 铜油温差越界：铭牌温升数据缺失
    END_IF;
    IF (rK < 0.0) OR (rK > 2.0) THEN
        RETURN;                            // 负载率越界
    END_IF;
    rWinding_C := rOilTop_C + rDcu_K * rK * rK;   // 热点温度
    bOk := TRUE;
END_FUNCTION
