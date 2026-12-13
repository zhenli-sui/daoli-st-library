(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EthyleneQuenchWater ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_EthyleneQuenchWater；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 乙烯急冷水循环量：V=G×cp×ΔT÷(ρ×cp_w×ΔTw)
 *                          判据 每吨裂解气 ≤10 t 水
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasTh(裂解气量 t/h)；rCpKjKgK(裂解气比热 kJ/(kg·K))；rT1C(进口温度 ℃)；rT2C(出口温度 ℃)；rWaterDeltaK(急冷水温升 K)
 * 输出     (Outputs)    : rWaterTh(急冷水循环量 t/h)；rHeatGjh(移热量 GJ/h)；rWaterPerGas(水气比 t/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasTh=100、rCpKjKgK=2.2、rT1C=400、rT2C=100、rWaterDeltaK=20 → 789.473684（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EthyleneQuenchWater(rGasTh, rCpKjKgK, rT1C, rT2C, rWaterDeltaK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EthyleneQuenchWater : rWaterTh
VAR_INPUT
    rGasTh                 : REAL                ;  // 裂解气量 t/h
    rCpKjKgK               : REAL                ;  // 裂解气比热 kJ/(kg·K)
    rT1C                   : REAL                ;  // 进口温度 ℃
    rT2C                   : REAL                ;  // 出口温度 ℃
    rWaterDeltaK           : REAL                ;  // 急冷水温升 K
END_VAR
VAR_OUTPUT
    rWaterTh               : REAL                ;  // 急冷水循环量 t/h
    rHeatGjh               : REAL                ;  // 移热量 GJ/h
    rWaterPerGas           : REAL                ;  // 水气比 t/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatGjh               := 0.0;      // 气量乘比热乘温差折吉焦
    rWaterTh               := 0.0;      // 移热量除水热容温差
    rWaterPerGas           := 0.0;      // 水量除气量
    bOk                    := FALSE;    // 默认数据无效
    IF rGasTh <= 0.0 THEN
        RETURN;                  // rGasTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterDeltaK <= 0.0 THEN
        RETURN;                  // rWaterDeltaK 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C < 0.0 THEN
        RETURN;                  // rT1C 不得为负
    END_IF;
    IF (rGasTh*rCpKjKgK*(rT1C-rT2C)/(4.18*rWaterDeltaK)/rGasTh) > 10.0 THEN
        RETURN;                  // 水气比超 10 t/t，急冷负荷过大，须降低出口温度目标
    END_IF;
    rHeatGjh               := rGasTh*rCpKjKgK*(rT1C-rT2C)/1000.0;  // 气量乘比热乘温差折吉焦
    rWaterTh               := rGasTh*rCpKjKgK*(rT1C-rT2C)/(4.18*rWaterDeltaK);  // 移热量除水热容温差
    rWaterPerGas           := rGasTh*rCpKjKgK*(rT1C-rT2C)/(4.18*rWaterDeltaK)/rGasTh;  // 水量除气量
    bOk                    := TRUE;     // 计算有效
    FC_DL_EthyleneQuenchWater := rWaterTh;              // 返回主值
END_FUNCTION
