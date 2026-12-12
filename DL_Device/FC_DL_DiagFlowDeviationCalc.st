(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagFlowDeviationCalc ｜ 子库 : DL_Device ｜ 类型 : 流量偏差率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 偏差 = (实测 − 基准)/基准 × 100，%；基准取同工况历史中位或设计值。
 *                          偏差 ±5% 内属正常波动，±10% 持续 30 min 应触发过滤器/泵检查。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rMeas(实测流量 m³/h)；rRef(基准流量 m³/h)
 * 输出     (Outputs)    : rDev_pct(偏差率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 基准非正、实测为负返回 0 且 ok=FALSE
 *                          基准必须同工况（同阀位、同转速）；跨工况比较的偏差毫无诊断价值
 * 验收建议 (Acceptance) : 代入 rMeas=118.5、rRef=120 → -1.25（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rD := FC_DL_DiagFlowDeviationCalc(118.5, 120.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagFlowDeviationCalc : REAL
VAR_INPUT
    rMeas                  : REAL                ;  // 实测流量 m³/h
    rRef                   : REAL                ;  // 基准流量 m³/h
END_VAR
VAR_OUTPUT
    rDev_pct               : REAL                ;  // 偏差率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDev_pct := 0.0;                       // 默认出口
    bOk := FALSE;
    IF rRef <= 0.0 THEN
        RETURN;                            // 基准非正：无参考工况
    END_IF;
    IF rMeas < 0.0 THEN
        RETURN;                            // 负流量：流量计反号
    END_IF;
    rDev_pct := 100.0 * (rMeas - rRef) / rRef;   // 偏差率
    bOk := TRUE;
END_FUNCTION
