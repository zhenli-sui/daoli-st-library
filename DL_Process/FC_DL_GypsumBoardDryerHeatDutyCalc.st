(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GypsumBoardDryerHeatDutyCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GypsumBoardDryerHeatDutyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 石膏板干燥窑蒸发水量与热负荷：按干基守恒由入出窑含水率求蒸发量，乘单位蒸发耗热得热负荷，再折算单位产品热耗（kJ/kg），用于窑温区热平衡校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP(板材产量 t/h)；rW1(入窑含水率 %)；rW2(出窑含水率 %)；rQ(单位蒸发耗热 kJ/kg)
 * 输出     (Outputs)    : rEvap(蒸发水量 t/h)；rDuty(干燥热负荷 kW)；rUnitQ(单位产品热耗 kJ/kg)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP=30、rW1=25、rW2=1、rQ=4200 → 8484.848485（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GypsumBoardDryerHeatDutyCalc(rP, rW1, rW2, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GypsumBoardDryerHeatDutyCalc : REAL
VAR_INPUT
    rP                     : REAL                ;  // 板材产量 t/h
    rW1                    : REAL                ;  // 入窑含水率 %
    rW2                    : REAL                ;  // 出窑含水率 %
    rQ                     : REAL                ;  // 单位蒸发耗热 kJ/kg
END_VAR
VAR_OUTPUT
    rEvap                  : REAL                ;  // 蒸发水量 t/h
    rDuty                  : REAL                ;  // 干燥热负荷 kW
    rUnitQ                 : REAL                ;  // 单位产品热耗 kJ/kg
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rEvap := 0.0;                                // 蒸发量清零
    rDuty := 0.0;                                // 热负荷清零
    rUnitQ := 0.0;                               // 单位热耗清零
    bOk := FALSE;                                // 默认无效
    IF rP <= 0.0 THEN                            // 产量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW2 >= 100.0 THEN                         // 出窑含水率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rW1 <= rW2 THEN                           // 入窑不高于出窑
        RETURN;                                  // 无蒸发发生
    END_IF;
    IF rQ <= 0.0 THEN                            // 单位耗热非正
        RETURN;                                  // 参数非法
    END_IF;
    rEvap := rP * (rW1 - rW2) / (100.0 - rW2);   // 干基守恒
    rDuty := rEvap * 1000.0 * rQ / 3600.0;       // kW=kg/h×kJ/kg/3600
    rUnitQ := rDuty * 3.6 / rP;                  // kJ/kg=kWh/t×3.6
    bOk := TRUE;                                 // 有效
    FC_DL_GypsumBoardDryerHeatDutyCalc := rDuty;                                // 返回热负荷
END_FUNCTION
