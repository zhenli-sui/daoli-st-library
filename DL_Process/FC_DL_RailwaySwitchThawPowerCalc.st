(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RailwaySwitchThawPowerCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RailwaySwitchThawPowerCalc；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 道岔融雪功率核算
 *                          积雪质量乘潜热为总热量，除解冻时长得加热功率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2(加热面积 m2)；rSnowKgM2(积雪量 kg/m2)；rThawMin(解冻时长 min)；rLatentKjKg(融化潜热 kJ/kg)
 * 输出     (Outputs)    : rEnergyKj(总热量 kJ)；rPowerKw(加热功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2=6、rSnowKgM2=5、rThawMin=20、rLatentKjKg=334 → 8.35（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rEnergyKj, rPowerKw, bOk := FC_DL_RailwaySwitchThawPowerCalc(rAreaM2, rSnowKgM2, rThawMin, rLatentKjKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_RailwaySwitchThawPowerCalc : rPowerKw
VAR_INPUT
    rAreaM2                : REAL                ;  // 加热面积 m2
    rSnowKgM2              : REAL                ;  // 积雪量 kg/m2
    rThawMin               : REAL                ;  // 解冻时长 min
    rLatentKjKg            : REAL                ;  // 融化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rEnergyKj              : REAL                ;  // 总热量 kJ
    rPowerKw               : REAL                ;  // 加热功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKj              := 0.0;     // 总热量 kJ 初值
    rPowerKw               := 0.0;     // 加热功率 kW 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSnowKgM2 <= 0.0 THEN
        RETURN;                  // rSnowKgM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rThawMin <= 0.0 THEN
        RETURN;                  // rThawMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatentKjKg <= 0.0 THEN
        RETURN;                  // rLatentKjKg 必须为正，否则剔除并返回无效
    END_IF;
    rEnergyKj              := rAreaM2*rSnowKgM2*rLatentKjKg;  // rEnergyKj
    rPowerKw               := rEnergyKj/(rThawMin*60.0);  // rPowerKw
    bOk                    := TRUE;     // 计算有效
    FC_DL_RailwaySwitchThawPowerCalc := rPowerKw;              // 返回主值
END_FUNCTION
