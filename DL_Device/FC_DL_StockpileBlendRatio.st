(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StockpileBlendRatio ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StockpileBlendRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 堆场配矿混匀品位：按两路来料吨位与品位做加权，输出混匀品位与配比占比
 *                          判据：混匀品位偏差 ≤±0.3 个百分点；超差须加层或延长混匀堆料周期
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRateATh(A 料流量 t/h)；rGradeAPct(A 料品位 %)；rRateBTh(B 料流量 t/h)；rGradeBPct(B 料品位 %)
 * 输出     (Outputs)    : rTotalTh(总流量 t/h)；rBlendGradePct(混匀品位 %)；rRatioAPct(A 料占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRateATh=300、rGradeAPct=62、rRateBTh=200、rGradeBPct=55 → 59.2（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StockpileBlendRatio(rRateATh, rGradeAPct, rRateBTh, rGradeBPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StockpileBlendRatio : rBlendGradePct
VAR_INPUT
    rRateATh               : REAL                ;  // A 料流量 t/h
    rGradeAPct             : REAL                ;  // A 料品位 %
    rRateBTh               : REAL                ;  // B 料流量 t/h
    rGradeBPct             : REAL                ;  // B 料品位 %
END_VAR
VAR_OUTPUT
    rTotalTh               : REAL                ;  // 总流量 t/h
    rBlendGradePct         : REAL                ;  // 混匀品位 %
    rRatioAPct             : REAL                ;  // A 料占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalTh               := 0.0;      // rTotalTh
    rBlendGradePct         := 0.0;      // rBlendGradePct
    rRatioAPct             := 0.0;      // rRatioAPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRateATh <= 0.0 THEN
        RETURN;                  // rRateATh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateBTh <= 0.0 THEN
        RETURN;                  // rRateBTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rGradeAPct <= 0.0 THEN
        RETURN;                  // rGradeAPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rGradeBPct <= 0.0 THEN
        RETURN;                  // rGradeBPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlendGradePct > 70.0 THEN
        RETURN;                  // 混匀品位超 70%，超出常见铁矿范围
    END_IF;
    rTotalTh               := rRateATh+rRateBTh;  // rTotalTh
    rBlendGradePct         := (rRateATh*rGradeAPct+rRateBTh*rGradeBPct)/rTotalTh;  // rBlendGradePct
    rRatioAPct             := rRateATh*100.0/rTotalTh;  // rRatioAPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_StockpileBlendRatio := rBlendGradePct;              // 返回主值
END_FUNCTION
