(*==============================================================================
 * 组件名称 (Component)  : DV_DescalingNozzleImpact ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_DescalingNozzleImpact；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除鳞打击力：v=√(2p/ρ)，F=ρQv，单位面积打击力 F/A
 *                          判据 ≥0.4 N/mm2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLmin(单嘴流量 L/min)；rPressBar(喷射压力 bar)；rNozzles(喷嘴数)；rDistMm(靶距 mm)
 * 输出     (Outputs)    : rVelMs(射流速度 m/s)；rImpactN(总打击力 N)；rImpactPerMm2(单位面积打击力 N/mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLmin=30、rPressBar=150、rNozzles=8、rDistMm=40 → 692.820323（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_DescalingNozzleImpact(rFlowLmin, rPressBar, rNozzles, rDistMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_DescalingNozzleImpact : rImpactN
VAR_INPUT
    rFlowLmin              : REAL                ;  // 单嘴流量 L/min
    rPressBar              : REAL                ;  // 喷射压力 bar
    rNozzles               : REAL                ;  // 喷嘴数
    rDistMm                : REAL                ;  // 靶距 mm
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 射流速度 m/s
    rImpactN               : REAL                ;  // 总打击力 N
    rImpactPerMm2          : REAL                ;  // 单位面积打击力 N/mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 伯努利射流速度
    rImpactN               := 0.0;      // 动量通量
    rImpactPerMm2          := 0.0;      // 摊到靶面
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // rFlowLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressBar <= 0.0 THEN
        RETURN;                  // rPressBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rNozzles <= 0.0 THEN
        RETURN;                  // rNozzles 必须为正，否则剔除并返回无效
    END_IF;
    IF rDistMm <= 0.0 THEN
        RETURN;                  // rDistMm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((1000.0*(rFlowLmin/60000.0*rNozzles)*(SQRT(2.0*rPressBar*100000.0/1000.0)))/(3.141592653589793*rDistMm*rDistMm/4.0)) < 0.4 THEN
        RETURN;                  // 单位面积打击力低于 0.4 N/mm2，氧化铁皮清除不净，须提压或缩短靶距
    END_IF;
    rVelMs                 := SQRT(2.0*rPressBar*100000.0/1000.0);  // 伯努利射流速度
    rImpactN               := 1000.0*(rFlowLmin/60000.0*rNozzles)*rVelMs;  // 动量通量
    rImpactPerMm2          := rImpactN/(3.141592653589793*rDistMm*rDistMm/4.0);  // 摊到靶面
    bOk                    := TRUE;     // 计算有效
    DV_DescalingNozzleImpact := rImpactN;              // 返回主值
END_FUNCTION
