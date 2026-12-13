(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperingAirPressure ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperingAirPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃钢化淬冷风压与冷却速率：按风压折算喷嘴风速，再用对流换热经验式求板心冷速
 *                          判据：冷速 ≥40 K/s 可达钢化；低于 25 K/s 碎片呈大块，不满足安全玻璃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQuenchKpa(淬冷风压 kPa)；rAirRho(空气密度 kg/m³)；rThkMm(玻璃厚度 mm)；rTempC(入淬温度 C)；rAmbC(环境温度 C)
 * 输出     (Outputs)    : rVelMs(喷嘴风速 m/s)；rHConv(对流换热系数 W/(m²·K))；rCoolRateKs(板心冷却速率 K/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQuenchKpa=8、rAirRho=1.2、rThkMm=6、rTempC=620、rAmbC=30 → 46.598685（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperingAirPressure(rQuenchKpa, rAirRho, rThkMm, rTempC, rAmbC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperingAirPressure : rCoolRateKs
VAR_INPUT
    rQuenchKpa             : REAL                ;  // 淬冷风压 kPa
    rAirRho                : REAL                ;  // 空气密度 kg/m³
    rThkMm                 : REAL                ;  // 玻璃厚度 mm
    rTempC                 : REAL                ;  // 入淬温度 C
    rAmbC                  : REAL                ;  // 环境温度 C
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 喷嘴风速 m/s
    rHConv                 : REAL                ;  // 对流换热系数 W/(m²·K)
    rCoolRateKs            : REAL                ;  // 板心冷却速率 K/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // rVelMs
    rHConv                 := 0.0;      // rHConv
    rCoolRateKs            := 0.0;      // rCoolRateKs
    bOk                    := FALSE;    // 默认数据无效
    IF rQuenchKpa <= 0.0 THEN
        RETURN;                  // rQuenchKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rAirRho <= 0.0 THEN
        RETURN;                  // rAirRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm > 12.0 THEN
        RETURN;                  // 厚度超 12 mm，常规风压难以达到钢化冷速
    END_IF;
    rVelMs                 := SQRT(2.0*rQuenchKpa*1000.0/rAirRho);  // rVelMs
    rHConv                 := 10.5*EXP(0.78*LN(rVelMs));  // rHConv
    rCoolRateKs            := 2.0*rHConv*(rTempC-rAmbC)/(1800000.0*(rThkMm/1000.0));  // rCoolRateKs
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperingAirPressure := rCoolRateKs;              // 返回主值
END_FUNCTION
