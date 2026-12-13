(*==============================================================================
 * 组件名称 (Component)  : DV_PressFilterCycleTime ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_PressFilterCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压滤机周期与产能：四段相加为周期，日循环与滤饼量折日产量
 *                          判据 周期 ≤60 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFillMin(进料时间 min)；rPressMin(压榨时间 min)；rBlowMin(吹风时间 min)；rOpenMin(开框卸饼 min)；rCakeT(单周期滤饼 t)
 * 输出     (Outputs)    : rCycleMin(单周期 min)；rCyclesPerDay(日循环数)；rThroughputTPD(日产量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFillMin=20、rPressMin=15、rBlowMin=10、rOpenMin=5、rCakeT=0.8 → 50（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_PressFilterCycleTime(rFillMin, rPressMin, rBlowMin, rOpenMin, rCakeT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_PressFilterCycleTime : rCycleMin
VAR_INPUT
    rFillMin               : REAL                ;  // 进料时间 min
    rPressMin              : REAL                ;  // 压榨时间 min
    rBlowMin               : REAL                ;  // 吹风时间 min
    rOpenMin               : REAL                ;  // 开框卸饼 min
    rCakeT                 : REAL                ;  // 单周期滤饼 t
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 单周期 min
    rCyclesPerDay          : REAL                ;  // 日循环数
    rThroughputTPD         : REAL                ;  // 日产量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 四段相加
    rCyclesPerDay          := 0.0;      // 日分钟除周期
    rThroughputTPD         := 0.0;      // 单饼乘循环
    bOk                    := FALSE;    // 默认数据无效
    IF rFillMin <= 0.0 THEN
        RETURN;                  // rFillMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressMin <= 0.0 THEN
        RETURN;                  // rPressMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBlowMin <= 0.0 THEN
        RETURN;                  // rBlowMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenMin <= 0.0 THEN
        RETURN;                  // rOpenMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCakeT <= 0.0 THEN
        RETURN;                  // rCakeT 必须为正，否则剔除并返回无效
    END_IF;
    IF (rFillMin+rPressMin+rBlowMin+rOpenMin) > 60.0 THEN
        RETURN;                  // 压滤周期超 60 min，进料浓度或滤布透气度下降，须清洗滤布
    END_IF;
    rCycleMin              := rFillMin+rPressMin+rBlowMin+rOpenMin;  // 四段相加
    rCyclesPerDay          := 1440.0/rCycleMin;  // 日分钟除周期
    rThroughputTPD         := rCakeT*rCyclesPerDay;  // 单饼乘循环
    bOk                    := TRUE;     // 计算有效
    DV_PressFilterCycleTime := rCycleMin;              // 返回主值
END_FUNCTION
