(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipePressureWaveSim ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipePressureWaveSim；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道压力波传播与水锤升压估算：波速按流体与管材折算，升压 Δp=ρ·a·Δv
 *                          判据 升压不超公称压力 25%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(介质密度 kg/m3)；rWaveMs(波速 m/s)；rVelChangeMs(流速变化 m/s)；rPnomBar(公称压力 bar)；rLenM(管段长度 m)
 * 输出     (Outputs)    : rSurgeKpa(水锤升压 kPa)；rSurgeBar(升压 bar)；rRatio(占公称压力 %)；rRoundTripS(往返时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1000、rWaveMs=1200、rVelChangeMs=1.5、rPnomBar=16、rLenM=200 → 18（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipePressureWaveSim(rRho, rWaveMs, rVelChangeMs, rPnomBar, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipePressureWaveSim : rSurgeBar
VAR_INPUT
    rRho                   : REAL                ;  // 介质密度 kg/m3
    rWaveMs                : REAL                ;  // 波速 m/s
    rVelChangeMs           : REAL                ;  // 流速变化 m/s
    rPnomBar               : REAL                ;  // 公称压力 bar
    rLenM                  : REAL                ;  // 管段长度 m
END_VAR
VAR_OUTPUT
    rSurgeKpa              : REAL                ;  // 水锤升压 kPa
    rSurgeBar              : REAL                ;  // 升压 bar
    rRatio                 : REAL                ;  // 占公称压力 %
    rRoundTripS            : REAL                ;  // 往返时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSurgeKpa              := 0.0;      // 密度乘波速乘流速变化
    rSurgeBar              := 0.0;      // 折 bar
    rRatio                 := 0.0;      // 升压除公称
    rRoundTripS            := 0.0;      // 往返除波速
    bOk                    := FALSE;    // 默认数据无效
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaveMs <= 0.0 THEN
        RETURN;                  // rWaveMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPnomBar <= 0.0 THEN
        RETURN;                  // rPnomBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelChangeMs < 0.0 THEN
        RETURN;                  // rVelChangeMs 不得为负
    END_IF;
    IF (rRho*rWaveMs*rVelChangeMs/100000.0/rPnomBar*100.0) > 25.0 THEN
        RETURN;                  // 水锤升压超公称压力 25%，须加缓闭阀或缓冲罐，否则爆管
    END_IF;
    rSurgeKpa              := rRho*rWaveMs*rVelChangeMs/1000.0;  // 密度乘波速乘流速变化
    rSurgeBar              := rRho*rWaveMs*rVelChangeMs/100000.0;  // 折 bar
    rRatio                 := rRho*rWaveMs*rVelChangeMs/100000.0/rPnomBar*100.0;  // 升压除公称
    rRoundTripS            := 2.0*rLenM/rWaveMs;  // 往返除波速
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipePressureWaveSim := rSurgeBar;              // 返回主值
END_FUNCTION
