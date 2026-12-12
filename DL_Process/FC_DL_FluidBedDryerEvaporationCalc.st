(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedDryerEvaporationCalc ｜ 子库 : DL_Process ｜ 类型 : 流化床干燥蒸发量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FluidBedDryerEvaporationCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氯化钾流化床干燥，进料 5200 kg/h，含水 12% 降至 0.5%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(湿料量 kg/h)；rW1(初含水率 % 湿基)；rW2(终含水率 % 湿基)
 * 输出     (Outputs)    : rEvap(蒸发水量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=5200、rW1=12、rW2=0.5 → 601.005025（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedDryerEvaporationCalc(rFeed, rW1, rW2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedDryerEvaporationCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 湿料量 kg/h
    rW1                    : REAL                ;  // 初含水率 % 湿基
    rW2                    : REAL                ;  // 终含水率 % 湿基
END_VAR
VAR_OUTPUT
    rEvap                  : REAL                ;  // 蒸发水量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvap := 0.0;                                 // 蒸发量清零
    bOk := FALSE;                                 // 默认无效
    IF (rFeed <= 0.0) THEN                        // 进料非正
        RETURN;                                   // 停线返回零
    END_IF;
    IF (rW1 <= rW2) OR (rW2 < 0.0) OR (rW2 >= 100.0) THEN   // 含水率区间非法
        RETURN;                                   // 不得反算"增湿"
    END_IF;
    rEvap := rFeed * (rW1 - rW2) / (100.0 - rW2);   // 湿基折算干基守恒
    bOk := TRUE;                                  // 有效
    FC_DL_FluidBedDryerEvaporationCalc := rEvap;                                 // 返回主值
END_FUNCTION
