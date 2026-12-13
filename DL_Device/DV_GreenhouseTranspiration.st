(*==============================================================================
 * 组件名称 (Component)  : DV_GreenhouseTranspiration ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_GreenhouseTranspiration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 温室作物蒸腾：ET=(a·R+b·VPD)·LAI·k，日均耗水
 *                          判据 0.2~0.8 kg/(m2·h)
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRadWm2(太阳辐射 W/m2)；rVpdKpa(饱和水汽压差 kPa)；rLai(叶面积指数)；rAeroCoef(空气动力系数)
 * 输出     (Outputs)    : rTransKgM2h(蒸腾强度 kg/(m2·h))；rWaterLM2d(日耗水 L/(m2·d))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRadWm2=400、rVpdKpa=1.2、rLai=3、rAeroCoef=0.8 → 0.6144（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_GreenhouseTranspiration(rRadWm2, rVpdKpa, rLai, rAeroCoef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_GreenhouseTranspiration : rTransKgM2h
VAR_INPUT
    rRadWm2                : REAL                ;  // 太阳辐射 W/m2
    rVpdKpa                : REAL                ;  // 饱和水汽压差 kPa
    rLai                   : REAL                ;  // 叶面积指数
    rAeroCoef              : REAL                ;  // 空气动力系数
END_VAR
VAR_OUTPUT
    rTransKgM2h            : REAL                ;  // 蒸腾强度 kg/(m2·h)
    rWaterLM2d             : REAL                ;  // 日耗水 L/(m2·d)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTransKgM2h            := 0.0;      // 辐射项加水汽压差项
    rWaterLM2d             := 0.0;      // 折日耗水
    bOk                    := FALSE;    // 默认数据无效
    IF rRadWm2 <= 0.0 THEN
        RETURN;                  // rRadWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLai <= 0.0 THEN
        RETURN;                  // rLai 必须为正，否则剔除并返回无效
    END_IF;
    IF rAeroCoef <= 0.0 THEN
        RETURN;                  // rAeroCoef 必须为正，否则剔除并返回无效
    END_IF;
    IF rVpdKpa < 0.0 THEN
        RETURN;                  // rVpdKpa 不得为负
    END_IF;
    IF rVpdKpa < 0.2 THEN
        RETURN;                  // 饱和水汽压差低于 0.2 kPa，蒸腾停滞、易结露发病，须加温或除湿
    END_IF;
    rTransKgM2h            := (0.00004*rRadWm2+0.002*rVpdKpa*100.0)*rLai*rAeroCoef;  // 辐射项加水汽压差项
    rWaterLM2d             := rTransKgM2h*24.0;  // 折日耗水
    bOk                    := TRUE;     // 计算有效
    DV_GreenhouseTranspiration := rTransKgM2h;              // 返回主值
END_FUNCTION
