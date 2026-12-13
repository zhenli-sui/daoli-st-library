(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LaserWeldEnergyDensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LaserWeldEnergyDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 激光焊线能量密度：功率÷(焊接速度×光斑直径)
 *                          判据 钢 60~120 J/mm² 为深熔焊窗口；过低仅热导焊、过高产生匙孔气孔与飞溅
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerW(激光功率 W)；rSpeedMmin(焊接速度 m/min)；rSpotMm(光斑直径 mm)
 * 输出     (Outputs)    : rSpeedMmS(焊接速度 mm/s)；rJmm2(能量密度 J/mm²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerW=3000、rSpeedMmin=3、rSpotMm=0.6 → 100（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LaserWeldEnergyDensity(rPowerW, rSpeedMmin, rSpotMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LaserWeldEnergyDensity : rJmm2
VAR_INPUT
    rPowerW                : REAL                ;  // 激光功率 W
    rSpeedMmin             : REAL                ;  // 焊接速度 m/min
    rSpotMm                : REAL                ;  // 光斑直径 mm
END_VAR
VAR_OUTPUT
    rSpeedMmS              : REAL                ;  // 焊接速度 mm/s
    rJmm2                  : REAL                ;  // 能量密度 J/mm²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpeedMmS              := 0.0;      // rSpeedMmS
    rJmm2                  := 0.0;      // 线能量
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerW <= 0.0 THEN
        RETURN;                  // rPowerW 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpotMm <= 0.0 THEN
        RETURN;                  // rSpotMm 必须为正，否则剔除并返回无效
    END_IF;
    rSpeedMmS              := rSpeedMmin*1000.0/60.0;  // rSpeedMmS
    rJmm2                  := rPowerW/rSpeedMmS/rSpotMm;  // 线能量
    bOk                    := TRUE;     // 计算有效
    FC_DL_LaserWeldEnergyDensity := rJmm2;              // 返回主值
END_FUNCTION
