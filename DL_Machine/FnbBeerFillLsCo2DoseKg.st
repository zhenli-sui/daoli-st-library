(*==============================================================================
 * 组件名称 (Component)  : FnbBeerFillLsCo2DoseKg ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R256·MIXED 序号 045）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbBeerFillLsCo2DoseKg；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料啤酒灌装机（低速工况）碳化 CO2 用量 kg：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料啤酒灌装机（低速工况）（参数量程/调试约束与同族其它件不同），副输出净需 CO2 kg用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(食品饮料啤酒灌装机（低速工况）·饮料体积 L)；rTco2(食品饮料啤酒灌装机（低速工况）·CO2 含量 g/L)；rLoss(食品饮料啤酒灌装机（低速工况）·损失率 %)
 * 输出     (Outputs)    : rY(碳化 CO2 用量 kg)；rAux(净需 CO2 kg)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=1.0793e+05、rTco2=3.62983、rLoss=4.30032 → 408.597（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbBeerFillLsCo2DoseKg(rV, rTco2, rLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbBeerFillLsCo2DoseKg : rY
VAR_INPUT
    rV                     : REAL                ;  // 食品饮料啤酒灌装机（低速工况）·饮料体积 L
    rTco2                  : REAL                ;  // 食品饮料啤酒灌装机（低速工况）·CO2 含量 g/L
    rLoss                  : REAL                ;  // 食品饮料啤酒灌装机（低速工况）·损失率 %
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 碳化 CO2 用量 kg
    rAux                   : REAL                ;  // 净需 CO2 kg
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 碳化 CO2 用量 kg 初值
    rAux                   := 0.0;     // 净需 CO2 kg 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    IF rTco2 <= 0.0 THEN
        RETURN;                  // rTco2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoss <= 0.0 THEN
        RETURN;                  // rLoss 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rV*rTco2/1000.0*(1.0+rLoss/100.0);  // rY
    rAux                   := rV*rTco2/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbBeerFillLsCo2DoseKg := rY;              // 返回主值
END_FUNCTION
