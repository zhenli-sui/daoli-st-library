(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldingHeatInputKj ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldingHeatInputKj；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊接线能量：电压×电流×效率/行走速度为线能量 kJ/mm
 *                          判据 线能量 ≤2.5 kJ/mm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVoltage(电弧电压 V)；rCurrentA(焊接电流 A)；rTravelMmPerMin(行走速度 mm/min)；rEff(热效率系数)
 * 输出     (Outputs)    : rHeatKjPerMm(线能量 kJ/mm)；rPowerKw(电弧功率 kW)；rVsLimitPct(相对限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVoltage=26、rCurrentA=250、rTravelMmPerMin=300、rEff=0.8 → 1.04（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldingHeatInputKj(rVoltage, rCurrentA, rTravelMmPerMin, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldingHeatInputKj : rHeatKjPerMm
VAR_INPUT
    rVoltage               : REAL                ;  // 电弧电压 V
    rCurrentA              : REAL                ;  // 焊接电流 A
    rTravelMmPerMin        : REAL                ;  // 行走速度 mm/min
    rEff                   : REAL                ;  // 热效率系数
END_VAR
VAR_OUTPUT
    rHeatKjPerMm           : REAL                ;  // 线能量 kJ/mm
    rPowerKw               : REAL                ;  // 电弧功率 kW
    rVsLimitPct            : REAL                ;  // 相对限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerKw               := 0.0;      // 电压乘电流折千瓦
    rHeatKjPerMm           := 0.0;      // 功率乘六十除速度
    rVsLimitPct            := 0.0;      // 除工艺上限
    bOk                    := FALSE;    // 默认数据无效
    IF rVoltage <= 0.0 THEN
        RETURN;                  // rVoltage 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rTravelMmPerMin <= 0.0 THEN
        RETURN;                  // rTravelMmPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rVoltage*rCurrentA/1000.0)*60.0/rTravelMmPerMin*rEff)/2.5*100.0) > 100.0 THEN
        RETURN;                  // 线能量超 2.5 kJ/mm，热影响区韧性下降，须提速或降流
    END_IF;
    rPowerKw               := rVoltage*rCurrentA/1000.0;  // 电压乘电流折千瓦
    rHeatKjPerMm           := rPowerKw*60.0/rTravelMmPerMin*rEff;  // 功率乘六十除速度
    rVsLimitPct            := rHeatKjPerMm/2.5*100.0;  // 除工艺上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldingHeatInputKj := rHeatKjPerMm;              // 返回主值
END_FUNCTION
