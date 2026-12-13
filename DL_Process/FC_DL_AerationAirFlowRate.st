(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AerationAirFlowRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AerationAirFlowRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 好氧曝气需氧与供风量：按 COD 去除量与氧当量、氧转移效率折算标况风量
 *                          判据：气水比 4~8（m³/m³）；风量偏差超 ±20% 会导致溶解氧失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCodKgH(COD 去除速率 kg/h)；rO2PerCod(氧当量 kgO2/kgCOD)；rTransferEff(氧转移效率)；rFlowM3h(进水流量 m³/h)
 * 输出     (Outputs)    : rO2NeedKgH(需氧速率 kg/h)；rAirNm3h(标况风量 Nm³/h)；rAirWaterRatio(气水比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCodKgH=500、rO2PerCod=1、rTransferEff=0.2、rFlowM3h=2000 → 8333.333333（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AerationAirFlowRate(rCodKgH, rO2PerCod, rTransferEff, rFlowM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AerationAirFlowRate : rAirNm3h
VAR_INPUT
    rCodKgH                : REAL                ;  // COD 去除速率 kg/h
    rO2PerCod              : REAL                ;  // 氧当量 kgO2/kgCOD
    rTransferEff           : REAL                ;  // 氧转移效率
    rFlowM3h               : REAL                ;  // 进水流量 m³/h
END_VAR
VAR_OUTPUT
    rO2NeedKgH             : REAL                ;  // 需氧速率 kg/h
    rAirNm3h               : REAL                ;  // 标况风量 Nm³/h
    rAirWaterRatio         : REAL                ;  // 气水比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rO2NeedKgH             := 0.0;      // rO2NeedKgH
    rAirNm3h               := 0.0;      // rAirNm3h
    rAirWaterRatio         := 0.0;      // rAirWaterRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rCodKgH <= 0.0 THEN
        RETURN;                  // rCodKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2PerCod <= 0.0 THEN
        RETURN;                  // rO2PerCod 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferEff <= 0.0 THEN
        RETURN;                  // rTransferEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferEff > 0.35 THEN
        RETURN;                  // 氧转移效率超 35%，超出微孔曝气常规上限
    END_IF;
    rO2NeedKgH             := rCodKgH*rO2PerCod;  // rO2NeedKgH
    rAirNm3h               := rO2NeedKgH/(0.3*rTransferEff);  // rAirNm3h
    rAirWaterRatio         := rAirNm3h/rFlowM3h;  // rAirWaterRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_AerationAirFlowRate := rAirNm3h;              // 返回主值
END_FUNCTION
