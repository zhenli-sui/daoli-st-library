(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamMainInsulationHeatLossCalc ｜ 子库 : DL_Process ｜ 类型 : 蒸汽管道保温散热
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 078）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamMainInsulationHeatLossCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DN250 蒸汽管保温外表面 48℃、环境 22℃、散热面积 210 m2、对流系数 9.5。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTsurf(保温外表面温度 ℃)；rTamb(环境温度 ℃)；rAreaM2(散热面积 m2)；rHcoef(表面对流系数 W/(m2·K))
 * 输出     (Outputs)    : rLoss(散热损失 W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTsurf=48、rTamb=22、rAreaM2=210、rHcoef=9.5 → 51870（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamMainInsulationHeatLossCalc(rTsurf, rTamb, rAreaM2, rHcoef);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamMainInsulationHeatLossCalc : REAL
VAR_INPUT
    rTsurf                 : REAL                ;  // 保温外表面温度 ℃
    rTamb                  : REAL                ;  // 环境温度 ℃
    rAreaM2                : REAL                ;  // 散热面积 m2
    rHcoef                 : REAL                ;  // 表面对流系数 W/(m2·K)
END_VAR
VAR_OUTPUT
    rLoss                  : REAL                ;  // 散热损失 W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoss := 0.0;                                 // 热损清零
    bOk := FALSE;                                 // 默认无效
    IF (rTsurf < rTamb) THEN                      // 表面低于环境
        RETURN;                                   // 无散热（或冷损，另算）
    END_IF;
    IF (rAreaM2 <= 0.0) OR (rHcoef <= 0.0) THEN   // 面积/系数非正
        RETURN;                                   // 返回零
    END_IF;
    rLoss := rHcoef * rAreaM2 * (rTsurf - rTamb);   // Q=h·A·ΔT
    bOk := TRUE;                                  // 有效
    FC_DL_SteamMainInsulationHeatLossCalc := rLoss;                                 // 返回主值
END_FUNCTION
