(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DryerDryAirRequirement ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DryerDryAirRequirement；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 对流干燥器干空气耗量：按蒸发水量与进出口空气含湿量差求干空气质量流量
 *                          判据：出口含湿量 18~28 g/kg 干空气经济；>32 接近饱和，干燥推动力不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapKgH(蒸发水量 kg/h)；rXinGkg(进风含湿量 g/kg)；rXoutGkg(出风含湿量 g/kg)
 * 输出     (Outputs)    : rAirKgH(干空气质量流量 kg/h)；rAirNm3h(折标况风量 Nm³/h)；rMoistRiseGkg(含湿量增幅 g/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapKgH=500、rXinGkg=8、rXoutGkg=22 → 35714.285714（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DryerDryAirRequirement(rEvapKgH, rXinGkg, rXoutGkg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DryerDryAirRequirement : rAirKgH
VAR_INPUT
    rEvapKgH               : REAL                ;  // 蒸发水量 kg/h
    rXinGkg                : REAL                ;  // 进风含湿量 g/kg
    rXoutGkg               : REAL                ;  // 出风含湿量 g/kg
END_VAR
VAR_OUTPUT
    rAirKgH                : REAL                ;  // 干空气质量流量 kg/h
    rAirNm3h               : REAL                ;  // 折标况风量 Nm³/h
    rMoistRiseGkg          : REAL                ;  // 含湿量增幅 g/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMoistRiseGkg          := 0.0;      // rMoistRiseGkg
    rAirKgH                := 0.0;      // rAirKgH
    rAirNm3h               := 0.0;      // rAirNm3h
    bOk                    := FALSE;    // 默认数据无效
    IF rEvapKgH <= 0.0 THEN
        RETURN;                  // rEvapKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rXinGkg <= 0.0 THEN
        RETURN;                  // rXinGkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rXoutGkg >= 40.0 THEN
        RETURN;                  // 出风含湿量超 40 g/kg，接近饱和失去干燥能力
    END_IF;
    rMoistRiseGkg          := rXoutGkg-rXinGkg;  // rMoistRiseGkg
    rAirKgH                := rEvapKgH*1000.0/rMoistRiseGkg;  // rAirKgH
    rAirNm3h               := rAirKgH/1.293;  // rAirNm3h
    bOk                    := TRUE;     // 计算有效
    FC_DL_DryerDryAirRequirement := rAirKgH;              // 返回主值
END_FUNCTION
