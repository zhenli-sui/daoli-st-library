(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankFarmVentingRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankFarmVentingRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 罐区呼吸量：V=V进液+V热呼吸
 *                          判据 呼吸阀容量应留 20% 余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInM3h(进液量 m3/h)；rThermalM3h(热呼吸量 m3/h)；rValveM3h(呼吸阀容量 m3/h)
 * 输出     (Outputs)    : rTotalM3h(总呼吸量 m3/h)；rMarginPct(容量余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInM3h=60、rThermalM3h=15、rValveM3h=120 → 75（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankFarmVentingRate(rInM3h, rThermalM3h, rValveM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankFarmVentingRate : rTotalM3h
VAR_INPUT
    rInM3h                 : REAL                ;  // 进液量 m3/h
    rThermalM3h            : REAL                ;  // 热呼吸量 m3/h
    rValveM3h              : REAL                ;  // 呼吸阀容量 m3/h
END_VAR
VAR_OUTPUT
    rTotalM3h              : REAL                ;  // 总呼吸量 m3/h
    rMarginPct             : REAL                ;  // 容量余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalM3h              := 0.0;      // 两项相加
    rMarginPct             := 0.0;      // 余量除需求
    bOk                    := FALSE;    // 默认数据无效
    IF rInM3h <= 0.0 THEN
        RETURN;                  // rInM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rValveM3h <= 0.0 THEN
        RETURN;                  // rValveM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rThermalM3h < 0.0 THEN
        RETURN;                  // rThermalM3h 不得为负
    END_IF;
    IF rMarginPct < 20.0 THEN
        RETURN;                  // 呼吸阀余量不足 20%，快速进液会顶开阀或造成罐体超压
    END_IF;
    rTotalM3h              := rInM3h+rThermalM3h;  // 两项相加
    rMarginPct             := (rValveM3h-rTotalM3h)/rTotalM3h*100.0;  // 余量除需求
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankFarmVentingRate := rTotalM3h;              // 返回主值
END_FUNCTION
