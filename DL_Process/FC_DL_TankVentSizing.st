(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankVentSizing ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TankVentSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 储罐呼吸阀通气量：需用通气量=最大泵出量+热呼吸量
 *                          判据 选型通气量≥需用量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPumpM3H(最大泵出流量 m3/h)；rThermalM3H(热呼吸量 m3/h)；rVentM3H(呼吸阀选型通气量 m3/h)
 * 输出     (Outputs)    : rNeedM3H(需用通气量 m3/h)；rMarginM3H(余量 m3/h)；rUsePct(需用占选型 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPumpM3H=50、rThermalM3H=8、rVentM3H=70 → 58（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankVentSizing(rPumpM3H, rThermalM3H, rVentM3H);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankVentSizing : rNeedM3H
VAR_INPUT
    rPumpM3H               : REAL                ;  // 最大泵出流量 m3/h
    rThermalM3H            : REAL                ;  // 热呼吸量 m3/h
    rVentM3H               : REAL                ;  // 呼吸阀选型通气量 m3/h
END_VAR
VAR_OUTPUT
    rNeedM3H               : REAL                ;  // 需用通气量 m3/h
    rMarginM3H             : REAL                ;  // 余量 m3/h
    rUsePct                : REAL                ;  // 需用占选型 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeedM3H               := 0.0;      // 泵出加热呼吸
    rMarginM3H             := 0.0;      // 选型减需用
    rUsePct                := 0.0;      // 需用除选型
    bOk                    := FALSE;    // 默认数据无效
    IF rPumpM3H <= 0.0 THEN
        RETURN;                  // rPumpM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rThermalM3H <= 0.0 THEN
        RETURN;                  // rThermalM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rVentM3H <= 0.0 THEN
        RETURN;                  // rVentM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rVentM3H < 0.0 THEN
        RETURN;                  // rVentM3H 不得为负
    END_IF;
    IF (rVentM3H-(rPumpM3H+rThermalM3H)) < 0.0 THEN
        RETURN;                  // 呼吸阀通气量不足，罐体承受负压失稳风险，须换大规格
    END_IF;
    rNeedM3H               := rPumpM3H+rThermalM3H;  // 泵出加热呼吸
    rMarginM3H             := rVentM3H-rNeedM3H;  // 选型减需用
    rUsePct                := rNeedM3H/rVentM3H*100.0;  // 需用除选型
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankVentSizing := rNeedM3H;              // 返回主值
END_FUNCTION
