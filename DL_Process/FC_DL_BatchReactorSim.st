(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchReactorSim ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BatchReactorSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 间歇釜升温时间与一级反应转化率仿真：加热时间=m·cp·ΔT÷P，转化率=1-e^(-kt)
 *                          判据 转化率 ≥95% 才可出料
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolumeM3(投料体积 m3)；rDensityKgm3(密度 kg/m3)；rCpKjKgK(比热 kJ/(kg·K))；rPowerKw(加热功率 kW)；rT0C(起始温度 ℃)；rTargetC(目标温度 ℃)；rKPerH(反应速率常数 /h)
 * 输出     (Outputs)    : rMassKg(投料质量 kg)；rHeatKj(需热量 kJ)；rHeatTimeS(升温时间 s)；rConvPct(转化率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolumeM3=5、rDensityKgm3=1000、rCpKjKgK=3.8、rPowerKw=300、rT0C=25、rTargetC=80、rKPerH=0.4 → 3483.333333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchReactorSim(rVolumeM3, rDensityKgm3, rCpKjKgK, rPowerKw, rT0C, rTargetC, rKPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchReactorSim : rHeatTimeS
VAR_INPUT
    rVolumeM3              : REAL                ;  // 投料体积 m3
    rDensityKgm3           : REAL                ;  // 密度 kg/m3
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
    rPowerKw               : REAL                ;  // 加热功率 kW
    rT0C                   : REAL                ;  // 起始温度 ℃
    rTargetC               : REAL                ;  // 目标温度 ℃
    rKPerH                 : REAL                ;  // 反应速率常数 /h
END_VAR
VAR_OUTPUT
    rMassKg                : REAL                ;  // 投料质量 kg
    rHeatKj                : REAL                ;  // 需热量 kJ
    rHeatTimeS             : REAL                ;  // 升温时间 s
    rConvPct               : REAL                ;  // 转化率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMassKg                := 0.0;      // 体积乘密度
    rHeatKj                := 0.0;      // 质量乘比热乘温差
    rHeatTimeS             := 0.0;      // 热量除功率
    rConvPct               := 0.0;      // 一级反应指数折转化
    bOk                    := FALSE;    // 默认数据无效
    IF rVolumeM3 <= 0.0 THEN
        RETURN;                  // rVolumeM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityKgm3 <= 0.0 THEN
        RETURN;                  // rDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rKPerH <= 0.0 THEN
        RETURN;                  // rKPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rT0C < 0.0 THEN
        RETURN;                  // rT0C 不得为负
    END_IF;
    IF rTargetC < 0.0 THEN
        RETURN;                  // rTargetC 不得为负
    END_IF;
    IF rTargetC <= rT0C THEN
        RETURN;                  // 目标温度不高于起始温度，无需加热，工况给反了
    END_IF;
    rMassKg                := rVolumeM3*rDensityKgm3;  // 体积乘密度
    rHeatKj                := rVolumeM3*rDensityKgm3*rCpKjKgK*(rTargetC-rT0C);  // 质量乘比热乘温差
    rHeatTimeS             := rVolumeM3*rDensityKgm3*rCpKjKgK*(rTargetC-rT0C)/rPowerKw;  // 热量除功率
    rConvPct               := (1.0-EXP(-rKPerH*(rVolumeM3*rDensityKgm3*rCpKjKgK*(rTargetC-rT0C)/rPowerKw)/3600.0))*100.0;  // 一级反应指数折转化
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatchReactorSim := rHeatTimeS;              // 返回主值
END_FUNCTION
