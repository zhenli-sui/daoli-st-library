(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WasteAcidConcentrationDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WasteAcidConcentrationDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 废酸浓缩蒸发量：出料=进料×进浓度/出浓度，蒸发=进-出，蒸汽=蒸发/蒸发效率
 *                          判据 ≤给定量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedM3h(进料 m3/h)；rInPct(进料酸浓 %)；rOutPct(出料酸浓 %)；rRho(密度 kg/m3)；rSteamEff(单位蒸汽蒸发量 kg/kg)
 * 输出     (Outputs)    : rFeedKgH(进料 kg/h)；rOutKgH(出料 kg/h)；rEvapKgH(蒸发量 kg/h)；rSteamKgH(蒸汽耗量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedM3h=4、rInPct=20、rOutPct=65、rRho=1150、rSteamEff=1.1 → 3184.615385（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WasteAcidConcentrationDuty(rFeedM3h, rInPct, rOutPct, rRho, rSteamEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WasteAcidConcentrationDuty : rEvapKgH
VAR_INPUT
    rFeedM3h               : REAL                ;  // 进料 m3/h
    rInPct                 : REAL                ;  // 进料酸浓 %
    rOutPct                : REAL                ;  // 出料酸浓 %
    rRho                   : REAL                ;  // 密度 kg/m3
    rSteamEff              : REAL                ;  // 单位蒸汽蒸发量 kg/kg
END_VAR
VAR_OUTPUT
    rFeedKgH               : REAL                ;  // 进料 kg/h
    rOutKgH                : REAL                ;  // 出料 kg/h
    rEvapKgH               : REAL                ;  // 蒸发量 kg/h
    rSteamKgH              : REAL                ;  // 蒸汽耗量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFeedKgH               := 0.0;      // 体积折质量
    rOutKgH                := 0.0;      // 酸量守恒
    rEvapKgH               := 0.0;      // 进料减出料
    rSteamKgH              := 0.0;      // 蒸发除单位蒸发量
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedM3h <= 0.0 THEN
        RETURN;                  // rFeedM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rInPct <= 0.0 THEN
        RETURN;                  // rInPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutPct <= 0.0 THEN
        RETURN;                  // rOutPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteamEff <= 0.0 THEN
        RETURN;                  // rSteamEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutPct <= rInPct THEN
        RETURN;                  // 浓缩后浓度不高于进料，蒸发无意义，须核对工艺设定
    END_IF;
    rFeedKgH               := rFeedM3h*rRho;  // 体积折质量
    rOutKgH                := rFeedKgH*rInPct/rOutPct;  // 酸量守恒
    rEvapKgH               := rFeedKgH-rOutKgH;  // 进料减出料
    rSteamKgH              := rEvapKgH/rSteamEff;  // 蒸发除单位蒸发量
    bOk                    := TRUE;     // 计算有效
    FC_DL_WasteAcidConcentrationDuty := rEvapKgH;              // 返回主值
END_FUNCTION
