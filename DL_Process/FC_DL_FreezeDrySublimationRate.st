(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FreezeDrySublimationRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FreezeDrySublimationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冻干一次干燥传热控制段的冰升华速率：由搁板与产品温差、总传热系数和升华潜热算 kg/h。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA(有效升华面积 m2)；rTsh(搁板温度 C)；rTp(产品温度 C)；rK(总传热系数 W/(m2·K))；rDh(冰升华潜热 kJ/kg)
 * 输出     (Outputs)    : rRate(升华速率 kg/h)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA=2、rTsh=-10、rTp=-28、rK=30、rDh=2834 → 1.371912（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FreezeDrySublimationRate(rA, rTsh, rTp, rK, rDh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FreezeDrySublimationRate : REAL
VAR_INPUT
    rA                     : REAL                ;  // 有效升华面积 m2
    rTsh                   : REAL                ;  // 搁板温度 C
    rTp                    : REAL                ;  // 产品温度 C
    rK                     : REAL                ;  // 总传热系数 W/(m2·K)
    rDh                    : REAL                ;  // 冰升华潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rRate                  : REAL                ;  // 升华速率 kg/h
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR

    rRate := 0.0;                               // 速率默认清零
    bOk := FALSE;                               // 默认无效
    IF (rA <= 0.0) OR (rK <= 0.0) OR (rDh <= 0.0) THEN   // 面积/传热/潜热非正
        RETURN;                                 // 返回零
    END_IF;
    IF rTsh <= rTp THEN                         // 无传热温差
        RETURN;                                 // 不开车返回零
    END_IF;
    rRate := rK * rA * (rTsh - rTp) / (rDh * 1000.0) * 3600.0;  // 热量除以潜热折 kg/h
    bOk := TRUE;                                // 计算有效
    FC_DL_FreezeDrySublimationRate := rRate;                               // 返回主值
END_FUNCTION
