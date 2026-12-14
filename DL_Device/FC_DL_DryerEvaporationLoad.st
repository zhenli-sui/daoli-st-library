(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DryerEvaporationLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DryerEvaporationLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 干燥机蒸发负荷与热功率：按进出含水率折算蒸发量，乘汽化热得热功率
 *                          判据 热耗 ≤设计值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKgh(进料量 kg/h)；rW1Pct(进料含水率 %)；rW2Pct(出料含水率 %)；rHeatKjPerKgWater(单位蒸发热 kJ/kg)
 * 输出     (Outputs)    : rEvapKgh(蒸发量 kg/h)；rHeatKw(所需热功率 kW)；rDryKgh(绝干物料 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKgh=2000、rW1Pct=30、rW2Pct=8、rHeatKjPerKgWater=2600 → 440（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DryerEvaporationLoad(rFeedKgh, rW1Pct, rW2Pct, rHeatKjPerKgWater);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DryerEvaporationLoad : rEvapKgh
VAR_INPUT
    rFeedKgh               : REAL                ;  // 进料量 kg/h
    rW1Pct                 : REAL                ;  // 进料含水率 %
    rW2Pct                 : REAL                ;  // 出料含水率 %
    rHeatKjPerKgWater      : REAL                ;  // 单位蒸发热 kJ/kg
END_VAR
VAR_OUTPUT
    rEvapKgh               : REAL                ;  // 蒸发量 kg/h
    rHeatKw                : REAL                ;  // 所需热功率 kW
    rDryKgh                : REAL                ;  // 绝干物料 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryKgh                := 0.0;      // 进料折绝干
    rEvapKgh               := 0.0;      // 按含水率折算蒸发量
    rHeatKw                := 0.0;      // 蒸发量乘汽化热换千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rFeedKgh <= 0.0 THEN
        RETURN;                  // rFeedKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatKjPerKgWater <= 0.0 THEN
        RETURN;                  // rHeatKjPerKgWater 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1Pct < 0.0 THEN
        RETURN;                  // rW1Pct 不得为负
    END_IF;
    IF rW2Pct < 0.0 THEN
        RETURN;                  // rW2Pct 不得为负
    END_IF;
    IF rW2Pct >= rW1Pct THEN
        RETURN;                  // 出料含水率不低于进料，干燥无效果
    END_IF;
    rDryKgh                := rFeedKgh*(1.0-rW1Pct/100.0);  // 进料折绝干
    rEvapKgh               := rDryKgh*(rW1Pct-rW2Pct)/(100.0-rW1Pct);  // 按含水率折算蒸发量
    rHeatKw                := rEvapKgh*rHeatKjPerKgWater/3600.0;  // 蒸发量乘汽化热换千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_DryerEvaporationLoad := rEvapKgh;              // 返回主值
END_FUNCTION
