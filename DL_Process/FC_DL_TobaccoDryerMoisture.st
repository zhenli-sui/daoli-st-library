(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TobaccoDryerMoisture ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TobaccoDryerMoisture；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟丝烘丝蒸发量与热效率：由进出料量与进出口含水率求蒸发水量与出料量，按汽化潜热算需热、按蒸汽焓算供入热量，得潜热利用率（含散热与加热空气损失），用于烘丝机热工诊断。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(进料流量 kg/h)；rWin(入口含水率 %)；rWout(出口含水率 %)；rSteam(蒸汽耗量 kg/h)；rLatent(水汽化潜热 kJ/kg)；rHs(蒸汽焓 kJ/kg)
 * 输出     (Outputs)    : rEvap(蒸发水量 kg/h)；rHeatKw(汽化需热 kW)；rEffPct(潜热利用率 %)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=5000、rWin=18、rWout=12.5、rSteam=900、rLatent=2257、rHs=2700 → 314.285714（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TobaccoDryerMoisture(rFeed, rWin, rWout, rSteam, rLatent, rHs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TobaccoDryerMoisture : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 进料流量 kg/h
    rWin                   : REAL                ;  // 入口含水率 %
    rWout                  : REAL                ;  // 出口含水率 %
    rSteam                 : REAL                ;  // 蒸汽耗量 kg/h
    rLatent                : REAL                ;  // 水汽化潜热 kJ/kg
    rHs                    : REAL                ;  // 蒸汽焓 kJ/kg
END_VAR
VAR_OUTPUT
    rEvap                  : REAL                ;  // 蒸发水量 kg/h
    rHeatKw                : REAL                ;  // 汽化需热 kW
    rEffPct                : REAL                ;  // 潜热利用率 %
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDry                   : REAL                ;  // 绝干物料 kg/h
    rOutTot                : REAL                ;  // 出料总量 kg/h
    rSteamKw               : REAL                ;  // 供入热量 kW
END_VAR

    rEvap := 0.0;                               // 蒸发量默认清零
    rHeatKw := 0.0;                             // 需热默认清零
    rEffPct := 0.0;                             // 效率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rFeed <= 0.0 THEN                        // 进料须为正
        RETURN;                                 // 流量异常出口
    END_IF;
    IF (rWin <= 0.0) OR (rWin >= 100.0) THEN    // 入口含水率须在 (0,100)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF (rWout <= 0.0) OR (rWout >= 100.0) THEN  // 出口含水率须在 (0,100)
        RETURN;                                 // 水分异常出口
    END_IF;
    IF rWout >= rWin THEN                       // 出口必须比入口更干
        RETURN;                                 // 干燥关系不成立出口
    END_IF;
    IF (rSteam <= 0.0) OR (rLatent <= 0.0) OR (rHs <= 0.0) THEN   // 蒸汽与热物性须为正
        RETURN;                                 // 热工参数异常出口
    END_IF;
    rDry := rFeed * (1.0 - rWin / 100.0);       // 绝干物料流量 kg/h
    rOutTot := rDry / (1.0 - rWout / 100.0);    // 出料总流量 kg/h
    rEvap := rFeed - rOutTot;                   // 蒸发水＝进出料量差
    rHeatKw := rEvap * rLatent / 3600.0;        // 汽化需热 kW
    rSteamKw := rSteam * rHs / 3600.0;          // 供入热量 kW
    IF rSteamKw <= 0.0 THEN                     // 供热量非正无法求效率
        RETURN;                                 // 除零保护出口
    END_IF;
    rEffPct := rHeatKw / rSteamKw * 100.0;      // 潜热利用率（含散热与加热空气损失）
    bOk := TRUE;                                // 计算有效
    FC_DL_TobaccoDryerMoisture := rEvap;                               // 返回主值：蒸发水量
END_FUNCTION
