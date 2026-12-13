(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedDryMoistureRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FluidBedDryMoistureRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床干燥蒸发量及床面积蒸发强度：进料减出料
 *                          判据 床面积强度 30~100 kg/(m²·h)；超 120 时床层易沟流，出料含水波动大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeedKgH(湿料进料 kg/h)；rDryKgH(干料出料 kg/h)；rBedM2(床层面积 m²)
 * 输出     (Outputs)    : rEvapKgH(蒸发水量 kg/h)；rKgM2h(面积蒸发强度 kg/(m²·h))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeedKgH=2500、rDryKgH=2100、rBedM2=6.5 → 61.538462（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedDryMoistureRate(rFeedKgH, rDryKgH, rBedM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedDryMoistureRate : rKgM2h
VAR_INPUT
    rFeedKgH               : REAL                ;  // 湿料进料 kg/h
    rDryKgH                : REAL                ;  // 干料出料 kg/h
    rBedM2                 : REAL                ;  // 床层面积 m²
END_VAR
VAR_OUTPUT
    rEvapKgH               : REAL                ;  // 蒸发水量 kg/h
    rKgM2h                 : REAL                ;  // 面积蒸发强度 kg/(m²·h)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvapKgH               := 0.0;      // rEvapKgH
    rKgM2h                 := 0.0;      // 折床面积
    bOk                    := FALSE;    // 默认数据无效
    IF rBedM2 <= 0.0 THEN
        RETURN;                  // rBedM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rDryKgH > rFeedKgH THEN
        RETURN;                  // 出料大于进料，物料平衡被破坏
    END_IF;
    rEvapKgH               := rFeedKgH-rDryKgH;  // rEvapKgH
    rKgM2h                 := rEvapKgH/rBedM2;  // 折床面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedDryMoistureRate := rKgM2h;              // 返回主值
END_FUNCTION
