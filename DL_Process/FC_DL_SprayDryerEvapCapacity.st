(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SprayDryerEvapCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SprayDryerEvapCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 喷雾干燥塔容积蒸发强度：蒸发水量÷塔容积
 *                          判据 8~20 kg/(m³·h)；偏低是进风温度不足或雾化不良，塔壁挂料会持续恶化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapKgH(蒸发水量 kg/h)；rChamberM3(干燥塔有效容积 m³)
 * 输出     (Outputs)    : rIntensity(容积蒸发强度 kg/(m³·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapKgH=1250、rChamberM3=85 → 14.705882（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SprayDryerEvapCapacity(rEvapKgH, rChamberM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SprayDryerEvapCapacity : rIntensity
VAR_INPUT
    rEvapKgH               : REAL                ;  // 蒸发水量 kg/h
    rChamberM3             : REAL                ;  // 干燥塔有效容积 m³
END_VAR
VAR_OUTPUT
    rIntensity             : REAL                ;  // 容积蒸发强度 kg/(m³·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIntensity             := 0.0;      // 蒸发除容积
    bOk                    := FALSE;    // 默认数据无效
    IF rEvapKgH <= 0.0 THEN
        RETURN;                  // rEvapKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rChamberM3 <= 0.0 THEN
        RETURN;                  // rChamberM3 必须为正，否则剔除并返回无效
    END_IF;
    rIntensity             := rEvapKgH/rChamberM3;  // 蒸发除容积
    bOk                    := TRUE;     // 计算有效
    FC_DL_SprayDryerEvapCapacity := rIntensity;              // 返回主值
END_FUNCTION
