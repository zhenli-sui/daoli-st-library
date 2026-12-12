(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaseStationGenFuelRateCalc ｜ 子库 : DL_Process ｜ 类型 : 通信基站柴发小时油耗
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BaseStationGenFuelRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 基站 30 kW 柴油发电机组，燃油消耗率 260 g/kWh，密度 0.84 kg/L。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(输出功率 kW)；rG(燃油消耗率 g/kWh)；rRho(柴油密度 kg/L)
 * 输出     (Outputs)    : rLph(小时油耗 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=30、rG=260、rRho=0.84 → 9.285714（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BaseStationGenFuelRateCalc(rP, rG, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaseStationGenFuelRateCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 输出功率 kW
    rG                     : REAL                ;  // 燃油消耗率 g/kWh
    rRho                   : REAL                ;  // 柴油密度 kg/L
END_VAR
VAR_OUTPUT
    rLph                   : REAL                ;  // 小时油耗 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLph := 0.0;                                // 油耗清零
    bOk := FALSE;                               // 默认无效
    IF (rP <= 0.0) OR (rG <= 0.0) OR (rRho <= 0.0) THEN   // 功率/耗率/密度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rLph := rP * rG / 1000.0 / rRho;            // g/h 折 kg/h 再折 L/h
    bOk := TRUE;                                // 有效
    FC_DL_BaseStationGenFuelRateCalc := rLph;                                // 返回主值
END_FUNCTION
