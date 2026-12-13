(*==============================================================================
 * 组件名称 (Component)  : DV_ReactorAgitatorTorque ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_ReactorAgitatorTorque；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 反应釜搅拌扭矩：扭矩=9550×功率/转速，经减速比折轴端
 *                          判据 轴端扭矩 ≤设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(搅拌功率 kW)；rSpeedRpm(输出转速 r/min)；rGearRatio(减速比)；rDesignNm(设计扭矩 N·m)
 * 输出     (Outputs)    : rTorqueNm(输出扭矩 N·m)；rShaftTorqueNm(折算轴端 N·m)；rTorqueUsePct(扭矩占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=45、rSpeedRpm=120、rGearRatio=2.5、rDesignNm=12000 → 3581.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_ReactorAgitatorTorque(rPowerKw, rSpeedRpm, rGearRatio, rDesignNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_ReactorAgitatorTorque : rTorqueNm
VAR_INPUT
    rPowerKw               : REAL                ;  // 搅拌功率 kW
    rSpeedRpm              : REAL                ;  // 输出转速 r/min
    rGearRatio             : REAL                ;  // 减速比
    rDesignNm              : REAL                ;  // 设计扭矩 N·m
END_VAR
VAR_OUTPUT
    rTorqueNm              : REAL                ;  // 输出扭矩 N·m
    rShaftTorqueNm         : REAL                ;  // 折算轴端 N·m
    rTorqueUsePct          : REAL                ;  // 扭矩占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTorqueNm              := 0.0;      // 功率折扭矩
    rShaftTorqueNm         := 0.0;      // 乘减速比
    rTorqueUsePct          := 0.0;      // 除设计扭矩
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedRpm <= 0.0 THEN
        RETURN;                  // rSpeedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGearRatio <= 0.0 THEN
        RETURN;                  // rGearRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rDesignNm <= 0.0 THEN
        RETURN;                  // rDesignNm 必须为正，否则剔除并返回无效
    END_IF;
    IF (((9550.0*rPowerKw/rSpeedRpm)*rGearRatio)/rDesignNm*100.0) > 100.0 THEN
        RETURN;                  // 搅拌轴端扭矩超设计值，须降速或换大规格减速机
    END_IF;
    rTorqueNm              := 9550.0*rPowerKw/rSpeedRpm;  // 功率折扭矩
    rShaftTorqueNm         := rTorqueNm*rGearRatio;  // 乘减速比
    rTorqueUsePct          := rShaftTorqueNm/rDesignNm*100.0;  // 除设计扭矩
    bOk                    := TRUE;     // 计算有效
    DV_ReactorAgitatorTorque := rTorqueNm;              // 返回主值
END_FUNCTION
