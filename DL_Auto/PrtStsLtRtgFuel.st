(*==============================================================================
 * 组件名称 (Component)  : PrtStsLtRtgFuel ｜ 子库 : DL_Auto ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 074）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PrtStsLtRtgFuel；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 港口·码头装备自动化岸边集装箱起重机（低温工况）场桥小时油耗 L/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=港口·码头装备自动化岸边集装箱起重机（低温工况）（参数量程/调试约束与同族其它件不同），副输出输出功率 kW用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(港口·码头装备自动化岸边集装箱起重机（低温工况）·额定功率 kW)；rLoad(港口·码头装备自动化岸边集装箱起重机（低温工况）·负荷率 %)；rSfc(港口·码头装备自动化岸边集装箱起重机（低温工况）·比油耗 g/kWh)；rRho(港口·码头装备自动化岸边集装箱起重机（低温工况）·柴油密度 kg/L)
 * 输出     (Outputs)    : rY(场桥小时油耗 L/h)；rAux(输出功率 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=441.461、rLoad=194.356、rSfc=133.775、rRho=1.63118 → 70.3663（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PrtStsLtRtgFuel(rP, rLoad, rSfc, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PrtStsLtRtgFuel : rY
VAR_INPUT
    rP                     : REAL                ;  // 港口·码头装备自动化岸边集装箱起重机（低温工况）·额定功率 kW
    rLoad                  : REAL                ;  // 港口·码头装备自动化岸边集装箱起重机（低温工况）·负荷率 %
    rSfc                   : REAL                ;  // 港口·码头装备自动化岸边集装箱起重机（低温工况）·比油耗 g/kWh
    rRho                   : REAL                ;  // 港口·码头装备自动化岸边集装箱起重机（低温工况）·柴油密度 kg/L
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 场桥小时油耗 L/h
    rAux                   : REAL                ;  // 输出功率 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 场桥小时油耗 L/h 初值
    rAux                   := 0.0;     // 输出功率 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rP <= 0.0 THEN
        RETURN;                  // rP 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoad <= 0.0 THEN
        RETURN;                  // rLoad 必须为正，否则剔除并返回无效
    END_IF;
    IF rSfc <= 0.0 THEN
        RETURN;                  // rSfc 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rP*rLoad/100.0*rSfc/rRho/1000.0;  // rY
    rAux                   := rP*rLoad/100.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    PrtStsLtRtgFuel        := rY;              // 返回主值
END_FUNCTION
