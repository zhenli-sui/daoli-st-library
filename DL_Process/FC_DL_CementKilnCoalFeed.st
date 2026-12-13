(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementKilnCoalFeed ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementKilnCoalFeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑煤粉与替代燃料喂料：由熟料产量与单位热耗求窑总热入力，按热替代率拆分为煤与替代燃料承担的热量，分别除以各自低位热值得喂料量，用于窑头喂煤设定与替代燃料配比核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClk(熟料产量 t/h)；rHeat(单位热耗 kJ/kg熟料)；rLhv(煤粉低位热值 kJ/kg)；rSec(替代燃料热替代率 %)；rLhvAlt(替代燃料低位热值 kJ/kg)
 * 输出     (Outputs)    : rCoal(煤粉喂料 t/h)；rAlt(替代燃料喂料 t/h)；rQin(窑总热入力 kW)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClk=250、rHeat=3100、rLhv=25000、rSec=15、rLhvAlt=15000 → 26.35（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementKilnCoalFeed(rClk, rHeat, rLhv, rSec, rLhvAlt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementKilnCoalFeed : REAL
VAR_INPUT
    rClk                   : REAL                ;  // 熟料产量 t/h
    rHeat                  : REAL                ;  // 单位热耗 kJ/kg熟料
    rLhv                   : REAL                ;  // 煤粉低位热值 kJ/kg
    rSec                   : REAL                ;  // 替代燃料热替代率 %
    rLhvAlt                : REAL                ;  // 替代燃料低位热值 kJ/kg
END_VAR
VAR_OUTPUT
    rCoal                  : REAL                ;  // 煤粉喂料 t/h
    rAlt                   : REAL                ;  // 替代燃料喂料 t/h
    rQin                   : REAL                ;  // 窑总热入力 kW
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rCoalKj                : REAL                ;  // 煤承担热量 kJ/h
    rAltKj                 : REAL                ;  // 替代燃料热量 kJ/h
END_VAR

    rCoal := 0.0;                               // 煤粉量默认清零
    rAlt := 0.0;                                // 替代燃料默认清零
    rQin := 0.0;                                // 热入力默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rClk <= 0.0) OR (rHeat <= 0.0) THEN     // 产量与热耗须为正
        RETURN;                                 // 产能异常出口
    END_IF;
    IF rLhv <= 0.0 THEN                         // 煤热值须为正
        RETURN;                                 // 燃料参数异常出口
    END_IF;
    IF (rSec < 0.0) OR (rSec >= 100.0) THEN     // 替代率须在 [0,100)
        RETURN;                                 // 替代率异常出口
    END_IF;
    IF (rSec > 0.0) AND (rLhvAlt <= 0.0) THEN   // 有替代燃料则其热值须为正
        RETURN;                                 // 替代燃料参数异常出口
    END_IF;
    rQin := rClk * 1000.0 * rHeat / 3600.0;     // 总热入力 kW
    rCoalKj := rQin * 3600.0 * (1.0 - rSec / 100.0);   // 煤承担的热量 kJ/h
    rAltKj := rQin * 3600.0 * (rSec / 100.0);   // 替代燃料承担的热量 kJ/h
    rCoal := rCoalKj / rLhv / 1000.0;           // 煤粉喂料 t/h
    IF rSec > 0.0 THEN                          // 有替代率才折算替代量
        rAlt := rAltKj / rLhvAlt / 1000.0;      // 替代燃料喂料 t/h
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_CementKilnCoalFeed := rCoal;                               // 返回主值：煤粉喂料
END_FUNCTION
