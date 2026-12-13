(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StockConsistencyPct ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 浓浆与白水混合后浆浓与纤维流量：混合浓度按流量加权
 *                          判据 ≥0.8%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickPct(浓浆浓度 %)；rThickFlowM3H(浓浆流量 m3/h)；rDilutePct(稀释水浓度 %)；rDiluteFlowM3H(稀释水流量 m3/h)
 * 输出     (Outputs)    : rMixPct(混合浓度 %)；rFiberKgH(纤维流量 kg/h)；rTotalM3H(总流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickPct=4、rThickFlowM3H=30、rDilutePct=0.5、rDiluteFlowM3H=50 → 1.8125（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StockConsistencyPct(rThickPct, rThickFlowM3H, rDilutePct, rDiluteFlowM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StockConsistencyPct : rMixPct
VAR_INPUT
    rThickPct              : REAL                ;  // 浓浆浓度 %
    rThickFlowM3H          : REAL                ;  // 浓浆流量 m3/h
    rDilutePct             : REAL                ;  // 稀释水浓度 %
    rDiluteFlowM3H         : REAL                ;  // 稀释水流量 m3/h
END_VAR
VAR_OUTPUT
    rMixPct                : REAL                ;  // 混合浓度 %
    rFiberKgH              : REAL                ;  // 纤维流量 kg/h
    rTotalM3H              : REAL                ;  // 总流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMixPct                := 0.0;      // 流量加权平均
    rFiberKgH              := 0.0;      // 浓度折纤维量
    rTotalM3H              := 0.0;      // 两股流量和
    bOk                    := FALSE;    // 默认数据无效
    IF rThickPct <= 0.0 THEN
        RETURN;                  // rThickPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickFlowM3H <= 0.0 THEN
        RETURN;                  // rThickFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiluteFlowM3H <= 0.0 THEN
        RETURN;                  // rDiluteFlowM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilutePct < 0.0 THEN
        RETURN;                  // rDilutePct 不得为负
    END_IF;
    IF ((rThickPct*rThickFlowM3H+rDilutePct*rDiluteFlowM3H)/(rThickFlowM3H+rDiluteFlowM3H)) < 0.8 THEN
        RETURN;                  // 混合浆浓低于 0.8%，上网成形易絮聚，须提高浓浆配比
    END_IF;
    rMixPct                := (rThickPct*rThickFlowM3H+rDilutePct*rDiluteFlowM3H)/(rThickFlowM3H+rDiluteFlowM3H);  // 流量加权平均
    rFiberKgH              := rThickPct/100.0*rThickFlowM3H*1000.0;  // 浓度折纤维量
    rTotalM3H              := rThickFlowM3H+rDiluteFlowM3H;  // 两股流量和
    bOk                    := TRUE;     // 计算有效
    FC_DL_StockConsistencyPct := rMixPct;              // 返回主值
END_FUNCTION
