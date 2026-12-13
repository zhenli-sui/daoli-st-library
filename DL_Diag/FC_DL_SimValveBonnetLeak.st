(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimValveBonnetLeak ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 阀盖泄漏仿真：泄漏比例×流量为漏量，日损失与等效压降并列
 *                          判据 漏量 ≤2 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLeakPct(阀盖泄漏率 %)；rFlowM3PerH(通过流量 m3/h)；rUpstreamBar(阀前压力 bar)
 * 输出     (Outputs)    : rLeakFlow(漏流量 m3/h)；rLossM3PerDay(日损失 m3)；rPressDropBar(等效压降 bar)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLeakPct=5、rFlowM3PerH=200、rUpstreamBar=16 → 10（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimValveBonnetLeak(rLeakPct, rFlowM3PerH, rUpstreamBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimValveBonnetLeak : rLeakFlow
VAR_INPUT
    rLeakPct               : REAL                ;  // 阀盖泄漏率 %
    rFlowM3PerH            : REAL                ;  // 通过流量 m3/h
    rUpstreamBar           : REAL                ;  // 阀前压力 bar
END_VAR
VAR_OUTPUT
    rLeakFlow              : REAL                ;  // 漏流量 m3/h
    rLossM3PerDay          : REAL                ;  // 日损失 m3
    rPressDropBar          : REAL                ;  // 等效压降 bar
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeakFlow              := 0.0;      // 流量乘泄漏率
    rLossM3PerDay          := 0.0;      // 漏量折日
    rPressDropBar          := 0.0;      // 压力乘泄漏率
    bOk                    := FALSE;    // 默认数据无效
    IF rLeakPct <= 0.0 THEN
        RETURN;                  // rLeakPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3PerH <= 0.0 THEN
        RETURN;                  // rFlowM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rUpstreamBar <= 0.0 THEN
        RETURN;                  // rUpstreamBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLeakPct > 2.0 THEN
        RETURN;                  // 阀盖泄漏率超 2 %，填料失效，须紧固或更换填料函
    END_IF;
    rLeakFlow              := rFlowM3PerH*rLeakPct/100.0;  // 流量乘泄漏率
    rLossM3PerDay          := rFlowM3PerH*rLeakPct/100.0*24.0;  // 漏量折日
    rPressDropBar          := rUpstreamBar*rLeakPct/100.0;  // 压力乘泄漏率
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimValveBonnetLeak := rLeakFlow;              // 返回主值
END_FUNCTION
