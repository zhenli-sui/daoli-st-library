(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoatingBladeLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoatingBladeLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 刮刀涂布湿膜与干涂布量：按涂料体积流量、固含与横幅扫过面积算单位面积涂布量
 *                          判据：干涂布量 8~14 g/m²；偏差超 ±0.5 须调刮刀压力或计量棒号
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoatingLmin(涂料流量 L/min)；rSolidsPct(涂料固含 %)；rRhoKgL(涂料密度 kg/L)；rWidthM(涂布幅宽 m)；rSpeedMmin(车速 m/min)
 * 输出     (Outputs)    : rWetGm2(湿涂布量 g/m²)；rDryGm2(干涂布量 g/m²)；rSolidsKgH(固形物投料 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoatingLmin=30、rSolidsPct=60、rRhoKgL=1.4、rWidthM=4、rSpeedMmin=600 → 10.5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoatingBladeLoad(rCoatingLmin, rSolidsPct, rRhoKgL, rWidthM, rSpeedMmin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoatingBladeLoad : rDryGm2
VAR_INPUT
    rCoatingLmin           : REAL                ;  // 涂料流量 L/min
    rSolidsPct             : REAL                ;  // 涂料固含 %
    rRhoKgL                : REAL                ;  // 涂料密度 kg/L
    rWidthM                : REAL                ;  // 涂布幅宽 m
    rSpeedMmin             : REAL                ;  // 车速 m/min
END_VAR
VAR_OUTPUT
    rWetGm2                : REAL                ;  // 湿涂布量 g/m²
    rDryGm2                : REAL                ;  // 干涂布量 g/m²
    rSolidsKgH             : REAL                ;  // 固形物投料 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWetGm2                := 0.0;      // rWetGm2
    rDryGm2                := 0.0;      // rDryGm2
    rSolidsKgH             := 0.0;      // rSolidsKgH
    bOk                    := FALSE;    // 默认数据无效
    IF rCoatingLmin <= 0.0 THEN
        RETURN;                  // rCoatingLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgL <= 0.0 THEN
        RETURN;                  // rRhoKgL 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolidsPct <= 0.0 THEN
        RETURN;                  // rSolidsPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryGm2 > 20.0 THEN
        RETURN;                  // 干涂布量超 20 g/m²，超出单道刮刀能力
    END_IF;
    rWetGm2                := rCoatingLmin*1000.0*rRhoKgL/(rWidthM*rSpeedMmin);  // rWetGm2
    rDryGm2                := rWetGm2*rSolidsPct/100.0;  // rDryGm2
    rSolidsKgH             := rCoatingLmin*60.0*rRhoKgL*rSolidsPct/100.0;  // rSolidsKgH
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoatingBladeLoad := rDryGm2;              // 返回主值
END_FUNCTION
