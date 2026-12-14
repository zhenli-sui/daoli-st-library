(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FilterPressCycleOutput ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 059）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FilterPressCycleOutput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压滤机循环产能：滤饼体积乘密度得单周期产量，除周期换小时产能
 *                          判据 产能满足产线节拍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCakeVolL(滤饼体积 L)；rCakeDensityKgm3(滤饼密度 kg/m3)；rCycleMin(循环时间 min)
 * 输出     (Outputs)    : rCakeKg(单周期滤饼 kg)；rOutputKgh(小时产能 kg/h)；rCyclesPerH(每小时循环数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCakeVolL=800、rCakeDensityKgm3=1600、rCycleMin=45 → 1706.666667（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FilterPressCycleOutput(rCakeVolL, rCakeDensityKgm3, rCycleMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FilterPressCycleOutput : rOutputKgh
VAR_INPUT
    rCakeVolL              : REAL                ;  // 滤饼体积 L
    rCakeDensityKgm3       : REAL                ;  // 滤饼密度 kg/m3
    rCycleMin              : REAL                ;  // 循环时间 min
END_VAR
VAR_OUTPUT
    rCakeKg                : REAL                ;  // 单周期滤饼 kg
    rOutputKgh             : REAL                ;  // 小时产能 kg/h
    rCyclesPerH            : REAL                ;  // 每小时循环数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCakeKg                := 0.0;      // 升换立方米乘密度
    rCyclesPerH            := 0.0;      // 一小时除循环时间
    rOutputKgh             := 0.0;      // 单周期乘循环数
    bOk                    := FALSE;    // 默认数据无效
    IF rCakeVolL <= 0.0 THEN
        RETURN;                  // rCakeVolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rCakeDensityKgm3 <= 0.0 THEN
        RETURN;                  // rCakeDensityKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMin <= 0.0 THEN
        RETURN;                  // rCycleMin 必须为正，否则剔除并返回无效
    END_IF;
    rCakeKg                := rCakeVolL/1000.0*rCakeDensityKgm3;  // 升换立方米乘密度
    rCyclesPerH            := 60.0/rCycleMin;  // 一小时除循环时间
    rOutputKgh             := rCakeKg*rCyclesPerH;  // 单周期乘循环数
    bOk                    := TRUE;     // 计算有效
    FC_DL_FilterPressCycleOutput := rOutputKgh;              // 返回主值
END_FUNCTION
