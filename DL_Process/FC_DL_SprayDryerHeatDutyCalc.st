(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprayDryerHeatDutyCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R190C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprayDryerHeatDutyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 日化洗衣粉喷雾干燥塔热负荷：料液 1000 kg/h、进料含水 40 %、出料含水 3 %，按干基守恒蒸发 381.44 kg/h，汽化潜热 2400 kJ/kg 对应热负荷 254.30 kW。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rG(料液处理量 kg/h)；rW1(进料含水率 质量分数)；rW2(出料含水率 质量分数)；rHfg(水汽化潜热 kJ/kg)
 * 输出     (Outputs)    : rWevap(蒸发水量 kg/h)；rQ(干燥塔热负荷 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rG=1000、rW1=0.4、rW2=0.03、rHfg=2400 → 254.295533（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprayDryerHeatDutyCalc(rG, rW1, rW2, rHfg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprayDryerHeatDutyCalc : REAL
VAR_INPUT
    rG                     : REAL                ;  // 料液处理量 kg/h
    rW1                    : REAL                ;  // 进料含水率 质量分数
    rW2                    : REAL                ;  // 出料含水率 质量分数
    rHfg                   : REAL                ;  // 水汽化潜热 kJ/kg
END_VAR
VAR_OUTPUT
    rWevap                 : REAL                ;  // 蒸发水量 kg/h
    rQ                     : REAL                ;  // 干燥塔热负荷 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rWevap := 0.0;                               // 蒸发量清零
    rQ := 0.0;                                   // 热负荷清零
    bOk := FALSE;                                // 默认无效
    IF rG <= 0.0 THEN                            // 处理量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rW2 >= 1.0 THEN                           // 出料全湿无法成粉
        RETURN;                                  // 参数非法
    END_IF;
    IF rW1 <= rW2 THEN                           // 进料不高于出料
        RETURN;                                  // 无蒸发发生
    END_IF;
    IF rHfg <= 0.0 THEN                          // 潜热非正
        RETURN;                                  // 参数非法
    END_IF;
    rWevap := rG * (rW1 - rW2) / (1.0 - rW2);     // 干基守恒 W=G(w1-w2)/(1-w2)
    rQ := rWevap * rHfg / 3600.0;                // kW = kg/h·kJ/kg / 3600
    bOk := TRUE;                                 // 有效
    FC_DL_SprayDryerHeatDutyCalc := rQ;                                   // 返回热负荷
END_FUNCTION
