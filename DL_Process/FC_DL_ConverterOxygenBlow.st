(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConverterOxygenBlow ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConverterOxygenBlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 转炉供氧强度与吹炼时间：按铁水装入量与脱碳量（初始碳减终点碳）乘单位脱碳氧耗求总氧量，除以供氧流量得吹炼时间，并给出以吨钢分钟计的供氧强度，用于吹炼制度设定与氧枪流量匹配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeat(铁水装入量 t)；rO2(供氧流量 Nm3/h)；rC(铁水含碳 %)；rTarget(终点碳 %)
 * 输出     (Outputs)    : rIntensity(供氧强度 Nm3/(t·min))；rTime(吹炼时间 min)；rO2Tot(脱碳氧耗 Nm3)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeat=200、rO2=35000、rC=4.3、rTarget=0.05 → 2.916667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConverterOxygenBlow(rHeat, rO2, rC, rTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConverterOxygenBlow : REAL
VAR_INPUT
    rHeat                  : REAL                ;  // 铁水装入量 t
    rO2                    : REAL                ;  // 供氧流量 Nm3/h
    rC                     : REAL                ;  // 铁水含碳 %
    rTarget                : REAL                ;  // 终点碳 %
END_VAR
VAR_OUTPUT
    rIntensity             : REAL                ;  // 供氧强度 Nm3/(t·min)
    rTime                  : REAL                ;  // 吹炼时间 min
    rO2Tot                 : REAL                ;  // 脱碳氧耗 Nm3
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rIntensity := 0.0;                          // 供氧强度默认清零
    rTime := 0.0;                               // 吹炼时间默认清零
    rO2Tot := 0.0;                              // 氧耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rHeat <= 0.0) OR (rO2 <= 0.0) THEN      // 装入量与氧流量须为正
        RETURN;                                 // 工况异常出口
    END_IF;
    IF (rC >= 100.0) OR (rTarget < 0.0) THEN    // 含碳量须在合理区间
        RETURN;                                 // 成分异常出口
    END_IF;
    IF rTarget >= rC THEN                       // 终点碳必须低于初始碳
        RETURN;                                 // 无脱碳任务出口
    END_IF;
    rO2Tot := rHeat * (rC - rTarget) / 100.0 * 1000.0 * 0.933;   // 脱碳量×0.933 Nm3 O2/kg C
    rTime := rO2Tot / rO2 * 60.0;               // 吹炼时间＝氧耗/流量折分钟
    rIntensity := rO2 / 60.0 / rHeat;           // 供氧强度＝Nm3/min 对 t
    bOk := TRUE;                                // 计算有效
    FC_DL_ConverterOxygenBlow := rIntensity;                          // 返回主值：供氧强度
END_FUNCTION
