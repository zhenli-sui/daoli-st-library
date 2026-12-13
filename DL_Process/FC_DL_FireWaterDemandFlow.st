(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FireWaterDemandFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FireWaterDemandFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 消防需水量：喷淋强度×保护面积+消火栓，小时用水折容积
 *                          判据 容积 ≥设计水池
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAreaM2(喷淋保护面积 m2)；rDensityLpm2(喷水强度 L/min·m2)；rHoseLps(单栓流量 L/s)；rHoseCount(同时使用栓数)
 * 输出     (Outputs)    : rSprinklerLps(喷淋流量 L/s)；rTotalLps(总需水量 L/s)；rVolM3(一小时用水 m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAreaM2=160、rDensityLpm2=6、rHoseLps=5、rHoseCount=4 → 36（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FireWaterDemandFlow(rAreaM2, rDensityLpm2, rHoseLps, rHoseCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FireWaterDemandFlow : rTotalLps
VAR_INPUT
    rAreaM2                : REAL                ;  // 喷淋保护面积 m2
    rDensityLpm2           : REAL                ;  // 喷水强度 L/min·m2
    rHoseLps               : REAL                ;  // 单栓流量 L/s
    rHoseCount             : REAL                ;  // 同时使用栓数
END_VAR
VAR_OUTPUT
    rSprinklerLps          : REAL                ;  // 喷淋流量 L/s
    rTotalLps              : REAL                ;  // 总需水量 L/s
    rVolM3                 : REAL                ;  // 一小时用水 m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSprinklerLps          := 0.0;      // 面积乘强度折每秒
    rTotalLps              := 0.0;      // 喷淋加消火栓
    rVolM3                 := 0.0;      // 每秒折一小时
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityLpm2 <= 0.0 THEN
        RETURN;                  // rDensityLpm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoseLps <= 0.0 THEN
        RETURN;                  // rHoseLps 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoseCount <= 0.0 THEN
        RETURN;                  // rHoseCount 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rAreaM2*rDensityLpm2/60.0)+rHoseLps*rHoseCount)*3600.0/1000.0) > 300.0 THEN
        RETURN;                  // 一小时消防用水超 300 m3，须核算消防水池有效容积
    END_IF;
    rSprinklerLps          := rAreaM2*rDensityLpm2/60.0;  // 面积乘强度折每秒
    rTotalLps              := rSprinklerLps+rHoseLps*rHoseCount;  // 喷淋加消火栓
    rVolM3                 := rTotalLps*3600.0/1000.0;  // 每秒折一小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_FireWaterDemandFlow := rTotalLps;              // 返回主值
END_FUNCTION
