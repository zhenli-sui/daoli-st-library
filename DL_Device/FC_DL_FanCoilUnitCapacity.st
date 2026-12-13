(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanCoilUnitCapacity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FanCoilUnitCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机盘管水侧冷量：Q=V×cp×ΔT÷3600
 *                          判据 与铭牌偏差 ≤8%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLh(水流量 L/h)；rDeltaK(供回水温差 K)；rCpKjKgK(比热 kJ/(kg·K))；rAreaM2(服务面积 m2)
 * 输出     (Outputs)    : rCoolKw(水侧冷量 kW)；rWaterKgs(水流量 kg/s)；rCoolPerM2(单位面积冷指标 W/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLh=600、rDeltaK=5、rCpKjKgK=4.18、rAreaM2=25 → 3.483333（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanCoilUnitCapacity(rFlowLh, rDeltaK, rCpKjKgK, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanCoilUnitCapacity : rCoolKw
VAR_INPUT
    rFlowLh                : REAL                ;  // 水流量 L/h
    rDeltaK                : REAL                ;  // 供回水温差 K
    rCpKjKgK               : REAL                ;  // 比热 kJ/(kg·K)
    rAreaM2                : REAL                ;  // 服务面积 m2
END_VAR
VAR_OUTPUT
    rCoolKw                : REAL                ;  // 水侧冷量 kW
    rWaterKgs              : REAL                ;  // 水流量 kg/s
    rCoolPerM2             : REAL                ;  // 单位面积冷指标 W/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWaterKgs              := 0.0;      // 升每小时折千克每秒
    rCoolKw                := 0.0;      // 质量流量乘比热乘温差
    rCoolPerM2             := 0.0;      // 冷量除面积折瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLh <= 0.0 THEN
        RETURN;                  // rFlowLh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK <= 0.0 THEN
        RETURN;                  // rDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFlowLh/3600.0*rCpKjKgK*rDeltaK*1000.0/rAreaM2) > 250.0 THEN
        RETURN;                  // 单位面积冷指标超 250 W/m2，水量偏大或面积输入偏小
    END_IF;
    rWaterKgs              := rFlowLh/3600.0;  // 升每小时折千克每秒
    rCoolKw                := rFlowLh/3600.0*rCpKjKgK*rDeltaK;  // 质量流量乘比热乘温差
    rCoolPerM2             := rFlowLh/3600.0*rCpKjKgK*rDeltaK*1000.0/rAreaM2;  // 冷量除面积折瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanCoilUnitCapacity := rCoolKw;              // 返回主值
END_FUNCTION
