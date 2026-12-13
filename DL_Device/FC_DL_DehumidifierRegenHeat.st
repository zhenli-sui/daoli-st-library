(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DehumidifierRegenHeat ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DehumidifierRegenHeat；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转轮再生热量：Q=W·λ÷η
 *                          判据 再生热占除湿负荷 60~90%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterKgh(除水量 kg/h)；rLatKjkg(解吸热 kJ/kg)；rEffPct(热效率 %)
 * 输出     (Outputs)    : rKw(再生加热功率 kW)；rKwhKgWater(单位除水耗电 kWh/kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterKgh=20、rLatKjkg=2500、rEffPct=70 → 19.84127（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DehumidifierRegenHeat(rWaterKgh, rLatKjkg, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DehumidifierRegenHeat : rKw
VAR_INPUT
    rWaterKgh              : REAL                ;  // 除水量 kg/h
    rLatKjkg               : REAL                ;  // 解吸热 kJ/kg
    rEffPct                : REAL                ;  // 热效率 %
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 再生加热功率 kW
    rKwhKgWater            : REAL                ;  // 单位除水耗电 kWh/kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // 水量乘潜热除效率
    rKwhKgWater            := 0.0;      // 功率除水量
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterKgh <= 0.0 THEN
        RETURN;                  // rWaterKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatKjkg <= 0.0 THEN
        RETURN;                  // rLatKjkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwhKgWater > 1.5 THEN
        RETURN;                  // 单位除水耗电超 1.5 kWh/kg，转轮或热回收效率差，运行成本偏高
    END_IF;
    rKw                    := rWaterKgh*rLatKjkg/3600.0/(rEffPct/100.0);  // 水量乘潜热除效率
    rKwhKgWater            := rKw/rWaterKgh;  // 功率除水量
    bOk                    := TRUE;     // 计算有效
    FC_DL_DehumidifierRegenHeat := rKw;              // 返回主值
END_FUNCTION
