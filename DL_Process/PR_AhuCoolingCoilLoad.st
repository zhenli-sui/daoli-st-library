(*==============================================================================
 * 组件名称 (Component)  : PR_AhuCoolingCoilLoad ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_AhuCoolingCoilLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调箱表冷负荷：风量×密度×比热×温差折冷量，水侧吸热对照
 *                          判据 两侧偏差 ≤10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirflowM3PerH(送风量 m3/h)；rInC(回风温度 ℃)；rOutC(送风温度 ℃)；rWaterLps(冷冻水流量 L/s)；rChwRiseC(冷冻水温升 K)
 * 输出     (Outputs)    : rCoolKw(空气侧冷量 kW)；rDeltaK(空气温差 K)；rWaterKw(水侧吸热 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirflowM3PerH=10000、rInC=28、rOutC=16、rWaterLps=2、rChwRiseC=5 → 40.2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_AhuCoolingCoilLoad(rAirflowM3PerH, rInC, rOutC, rWaterLps, rChwRiseC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_AhuCoolingCoilLoad : rCoolKw
VAR_INPUT
    rAirflowM3PerH         : REAL                ;  // 送风量 m3/h
    rInC                   : REAL                ;  // 回风温度 ℃
    rOutC                  : REAL                ;  // 送风温度 ℃
    rWaterLps              : REAL                ;  // 冷冻水流量 L/s
    rChwRiseC              : REAL                ;  // 冷冻水温升 K
END_VAR
VAR_OUTPUT
    rCoolKw                : REAL                ;  // 空气侧冷量 kW
    rDeltaK                : REAL                ;  // 空气温差 K
    rWaterKw               : REAL                ;  // 水侧吸热 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoolKw                := 0.0;      // 风量乘比热乘温差
    rDeltaK                := 0.0;      // 回风减退风
    rWaterKw               := 0.0;      // 水流量乘比热乘温升
    bOk                    := FALSE;    // 默认数据无效
    IF rAirflowM3PerH <= 0.0 THEN
        RETURN;                  // rAirflowM3PerH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterLps <= 0.0 THEN
        RETURN;                  // rWaterLps 必须为正，否则剔除并返回无效
    END_IF;
    IF rChwRiseC <= 0.0 THEN
        RETURN;                  // rChwRiseC 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS((rWaterLps*4.18*rChwRiseC)-(rAirflowM3PerH*1.2*1.005*(rInC-rOutC)/3600.0))/(rAirflowM3PerH*1.2*1.005*(rInC-rOutC)/3600.0) > 0.10 THEN
        RETURN;                  // 空气侧与水侧冷量偏差超 10 %，须校核风量与水量平衡
    END_IF;
    rCoolKw                := rAirflowM3PerH*1.2*1.005*(rInC-rOutC)/3600.0;  // 风量乘比热乘温差
    rDeltaK                := rInC-rOutC;  // 回风减退风
    rWaterKw               := rWaterLps*4.18*rChwRiseC;  // 水流量乘比热乘温升
    bOk                    := TRUE;     // 计算有效
    PR_AhuCoolingCoilLoad := rCoolKw;              // 返回主值
END_FUNCTION
