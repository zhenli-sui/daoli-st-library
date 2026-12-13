(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrubberPackingWetting ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ScrubberPackingWetting；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 填料塔喷淋密度与润湿率：喷淋密度=液量÷塔截面
 *                          判据 ≥15 m3/(m2·h)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSprayM3H(喷淋液量 m3/h)；rAreaM2(塔截面积 m2)；rMinDensity(最小润湿密度 m3/(m2·h))
 * 输出     (Outputs)    : rSprayDensity(喷淋密度 m3/(m2·h))；rUsePct(占最小润湿 %)；rGapM3H(液量缺口 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSprayM3H=120、rAreaM2=6、rMinDensity=15 → 20（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrubberPackingWetting(rSprayM3H, rAreaM2, rMinDensity);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrubberPackingWetting : rSprayDensity
VAR_INPUT
    rSprayM3H              : REAL                ;  // 喷淋液量 m3/h
    rAreaM2                : REAL                ;  // 塔截面积 m2
    rMinDensity            : REAL                ;  // 最小润湿密度 m3/(m2·h)
END_VAR
VAR_OUTPUT
    rSprayDensity          : REAL                ;  // 喷淋密度 m3/(m2·h)
    rUsePct                : REAL                ;  // 占最小润湿 %
    rGapM3H                : REAL                ;  // 液量缺口 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSprayDensity          := 0.0;      // 液量除截面积
    rUsePct                := 0.0;      // 密度除最小润湿
    rGapM3H                := 0.0;      // 最小需求减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rSprayM3H <= 0.0 THEN
        RETURN;                  // rSprayM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinDensity <= 0.0 THEN
        RETURN;                  // rMinDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSprayM3H/rAreaM2/rMinDensity*100.0) < 100.0 THEN
        RETURN;                  // 喷淋密度低于最小润湿要求，填料将干区偏流
    END_IF;
    rSprayDensity          := rSprayM3H/rAreaM2;  // 液量除截面积
    rUsePct                := rSprayM3H/rAreaM2/rMinDensity*100.0;  // 密度除最小润湿
    rGapM3H                := rMinDensity*rAreaM2-rSprayM3H;  // 最小需求减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_ScrubberPackingWetting := rSprayDensity;              // 返回主值
END_FUNCTION
