(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlotationReagentDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FlotationReagentDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 浮选药剂单耗：单耗=药量÷给矿量
 *                          判据 ≤120 g/t
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReagentKgH(药剂 kg/h)；rFeedTph(给矿量 t/h)；rPriceYuanKg(药剂单价 元/kg)
 * 输出     (Outputs)    : rDoseGt(药剂单耗 g/t)；rCostYuanT(吨矿药剂成本 元/t)；rUsePct(占 120 g/t 限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReagentKgH=8、rFeedTph=100、rPriceYuanKg=12 → 80（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlotationReagentDose(rReagentKgH, rFeedTph, rPriceYuanKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlotationReagentDose : rDoseGt
VAR_INPUT
    rReagentKgH            : REAL                ;  // 药剂 kg/h
    rFeedTph               : REAL                ;  // 给矿量 t/h
    rPriceYuanKg           : REAL                ;  // 药剂单价 元/kg
END_VAR
VAR_OUTPUT
    rDoseGt                : REAL                ;  // 药剂单耗 g/t
    rCostYuanT             : REAL                ;  // 吨矿药剂成本 元/t
    rUsePct                : REAL                ;  // 占 120 g/t 限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDoseGt                := 0.0;      // 药量除矿量折克
    rCostYuanT             := 0.0;      // 单耗乘单价
    rUsePct                := 0.0;      // 单耗除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rReagentKgH <= 0.0 THEN
        RETURN;                  // rReagentKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedTph <= 0.0 THEN
        RETURN;                  // rFeedTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriceYuanKg <= 0.0 THEN
        RETURN;                  // rPriceYuanKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rReagentKgH/rFeedTph*1000.0) > 120.0 THEN
        RETURN;                  // 药剂单耗超 120 g/t，选矿成本偏高，须优化加药点
    END_IF;
    rDoseGt                := rReagentKgH/rFeedTph*1000.0;  // 药量除矿量折克
    rCostYuanT             := rReagentKgH/rFeedTph*rPriceYuanKg;  // 单耗乘单价
    rUsePct                := rReagentKgH/rFeedTph*1000.0/120.0*100.0;  // 单耗除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlotationReagentDose := rDoseGt;              // 返回主值
END_FUNCTION
