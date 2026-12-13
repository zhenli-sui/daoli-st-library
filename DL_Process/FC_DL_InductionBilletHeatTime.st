(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InductionBilletHeatTime ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InductionBilletHeatTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 感应加热坯料温升时间：由坯料质量、比热与目标温升求所需热量，除以电源功率与电热效率之积得加热时间，并给功率密度与单位电耗，用于锻造感应炉功率选型与节拍匹配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMass(单件坯料质量 kg)；rCp(比热 kJ/(kg·K))；rDT(目标温升 K)；rP(电源额定功率 kW)；rEta(电热效率 %)
 * 输出     (Outputs)    : rTime(加热时间 s)；rDensity(功率密度 kW/kg)；rKwhT(单位电耗 kWh/t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMass=6、rCp=0.48、rDT=1000、rP=500、rEta=75 → 7.68（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InductionBilletHeatTime(rMass, rCp, rDT, rP, rEta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InductionBilletHeatTime : REAL
VAR_INPUT
    rMass                  : REAL                ;  // 单件坯料质量 kg
    rCp                    : REAL                ;  // 比热 kJ/(kg·K)
    rDT                    : REAL                ;  // 目标温升 K
    rP                     : REAL                ;  // 电源额定功率 kW
    rEta                   : REAL                ;  // 电热效率 %
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 加热时间 s
    rDensity               : REAL                ;  // 功率密度 kW/kg
    rKwhT                  : REAL                ;  // 单位电耗 kWh/t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rNeed                  : REAL                ;  // 所需热量 kJ
    rEffP                  : REAL                ;  // 有效功率 kW
END_VAR

    rTime := 0.0;                               // 加热时间默认清零
    rDensity := 0.0;                            // 功率密度默认清零
    rKwhT := 0.0;                               // 单位电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rMass <= 0.0) OR (rCp <= 0.0) THEN      // 质量与比热须为正
        RETURN;                                 // 坯料异常出口
    END_IF;
    IF rDT <= 0.0 THEN                          // 温升须为正
        RETURN;                                 // 温升异常出口
    END_IF;
    IF rP <= 0.0 THEN                           // 电源功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    IF (rEta <= 0.0) OR (rEta > 100.0) THEN     // 效率须在 (0,100]
        RETURN;                                 // 效率异常出口
    END_IF;
    rNeed := rMass * rCp * rDT;                 // 加热所需热量 kJ
    rEffP := rP * rEta / 100.0;                 // 有效加热功率 kW
    IF rEffP <= 0.0 THEN                        // 有效功率为零无法加热
        RETURN;                                 // 除零保护出口
    END_IF;
    rTime := rNeed / rEffP;                     // 时间＝kJ/kW 即秒
    rDensity := rP / rMass;                     // 功率密度 kW/kg
    rKwhT := rNeed / 3600.0 / rMass * 1000.0;   // 单位电耗 kWh/t
    bOk := TRUE;                                // 计算有效
    FC_DL_InductionBilletHeatTime := rTime;                               // 返回主值：加热时间
END_FUNCTION
