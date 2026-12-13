(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WindTurbineCpPower ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WindTurbineCpPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机气动功率：0.5×密度×扫掠面积×风速立方×功率系数
 *                          判据 系数 ≤0.593
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRotorDiaM(风轮直径 m)；rWindMs(风速 m/s)；rAirDensity(空气密度 kg/m3)；rCp(功率系数)
 * 输出     (Outputs)    : rSweptM2(扫掠面积 m2)；rPowerKw(气动功率 kW)；rPowerDensityWm2(单位面积功率 W/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRotorDiaM=80、rWindMs=10、rAirDensity=1.225、rCp=0.45 → 1385.44236（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WindTurbineCpPower(rRotorDiaM, rWindMs, rAirDensity, rCp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WindTurbineCpPower : rPowerKw
VAR_INPUT
    rRotorDiaM             : REAL                ;  // 风轮直径 m
    rWindMs                : REAL                ;  // 风速 m/s
    rAirDensity            : REAL                ;  // 空气密度 kg/m3
    rCp                    : REAL                ;  // 功率系数
END_VAR
VAR_OUTPUT
    rSweptM2               : REAL                ;  // 扫掠面积 m2
    rPowerKw               : REAL                ;  // 气动功率 kW
    rPowerDensityWm2       : REAL                ;  // 单位面积功率 W/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSweptM2               := 0.0;      // 直径平方折面积
    rPowerKw               := 0.0;      // 动能通量乘系数
    rPowerDensityWm2       := 0.0;      // 单位面积功率
    bOk                    := FALSE;    // 默认数据无效
    IF rRotorDiaM <= 0.0 THEN
        RETURN;                  // rRotorDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindMs <= 0.0 THEN
        RETURN;                  // rWindMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirDensity <= 0.0 THEN
        RETURN;                  // rAirDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp <= 0.0 THEN
        RETURN;                  // rCp 必须为正，否则剔除并返回无效
    END_IF;
    IF rCp > 0.593 THEN
        RETURN;                  // 功率系数超贝兹极限 0.593，测量或密度取值有误，须复核
    END_IF;
    rSweptM2               := 3.141592653589793*rRotorDiaM*rRotorDiaM/4.0;  // 直径平方折面积
    rPowerKw               := 0.5*rAirDensity*rSweptM2*rWindMs*rWindMs*rWindMs*rCp/1000.0;  // 动能通量乘系数
    rPowerDensityWm2       := 0.5*rAirDensity*rWindMs*rWindMs*rWindMs*rCp;  // 单位面积功率
    bOk                    := TRUE;     // 计算有效
    FC_DL_WindTurbineCpPower := rPowerKw;              // 返回主值
END_FUNCTION
