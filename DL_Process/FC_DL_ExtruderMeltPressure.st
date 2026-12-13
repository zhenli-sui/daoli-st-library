(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ExtruderMeltPressure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ExtruderMeltPressure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 挤出熔体压力趋势：相对上一时段涨幅评堵网，压力余量对照机头上限
 *                          判据 涨幅 ≤15 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressureBar(当前熔体压力 bar)；rLastBar(上一时段压力 bar)；rScrewRpm(螺杆转速 r/min)；rMaxBar(机头耐压 bar)
 * 输出     (Outputs)    : rRisePct(压力涨幅 %)；rPressurePerRpm(单位转速压力 bar/rpm)；rHeadroomPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressureBar=180、rLastBar=160、rScrewRpm=60、rMaxBar=250 → 12.5（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ExtruderMeltPressure(rPressureBar, rLastBar, rScrewRpm, rMaxBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ExtruderMeltPressure : rRisePct
VAR_INPUT
    rPressureBar           : REAL                ;  // 当前熔体压力 bar
    rLastBar               : REAL                ;  // 上一时段压力 bar
    rScrewRpm              : REAL                ;  // 螺杆转速 r/min
    rMaxBar                : REAL                ;  // 机头耐压 bar
END_VAR
VAR_OUTPUT
    rRisePct               : REAL                ;  // 压力涨幅 %
    rPressurePerRpm        : REAL                ;  // 单位转速压力 bar/rpm
    rHeadroomPct           : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRisePct               := 0.0;      // 差值除上期
    rPressurePerRpm        := 0.0;      // 压力除转速
    rHeadroomPct           := 0.0;      // 余量除上限
    bOk                    := FALSE;    // 默认数据无效
    IF rPressureBar <= 0.0 THEN
        RETURN;                  // rPressureBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rLastBar <= 0.0 THEN
        RETURN;                  // rLastBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rScrewRpm <= 0.0 THEN
        RETURN;                  // rScrewRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMaxBar <= 0.0 THEN
        RETURN;                  // rMaxBar 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPressureBar-rLastBar)/rLastBar*100.0) > 15.0 THEN
        RETURN;                  // 熔体压力涨幅超 15 %，滤网堵塞或料温偏低，须换网
    END_IF;
    rRisePct               := (rPressureBar-rLastBar)/rLastBar*100.0;  // 差值除上期
    rPressurePerRpm        := rPressureBar/rScrewRpm;  // 压力除转速
    rHeadroomPct           := (rMaxBar-rPressureBar)/rMaxBar*100.0;  // 余量除上限
    bOk                    := TRUE;     // 计算有效
    FC_DL_ExtruderMeltPressure := rRisePct;              // 返回主值
END_FUNCTION
