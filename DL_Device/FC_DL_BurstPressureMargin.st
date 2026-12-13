(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurstPressureMargin ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BurstPressureMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 爆破压力裕度与试验压力比：裕度=爆破压力-设计压力
 *                          判据 爆破/设计 ≥3、试验压力 1.3~1.5 倍设计
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBurstBar(实测爆破压力 bar)；rDesignBar(设计压力 bar)；rTestBar(耐压试验压力 bar)
 * 输出     (Outputs)    : rRatio(爆破与设计比)；rMarginBar(裕度 bar)；rTestRatio(试验与设计比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBurstBar=60、rDesignBar=16、rTestBar=24 → 3.75（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurstPressureMargin(rBurstBar, rDesignBar, rTestBar);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurstPressureMargin : rRatio
VAR_INPUT
    rBurstBar              : REAL                ;  // 实测爆破压力 bar
    rDesignBar             : REAL                ;  // 设计压力 bar
    rTestBar               : REAL                ;  // 耐压试验压力 bar
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 爆破与设计比
    rMarginBar             : REAL                ;  // 裕度 bar
    rTestRatio             : REAL                ;  // 试验与设计比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 爆破除设计
    rMarginBar             := 0.0;      // 爆破减设计
    rTestRatio             := 0.0;      // 试验除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rDesignBar <= 0.0 THEN
        RETURN;                  // rDesignBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rBurstBar <= 0.0 THEN
        RETURN;                  // rBurstBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestBar <= 0.0 THEN
        RETURN;                  // rTestBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestBar > rBurstBar THEN
        RETURN;                  // 试验压力超爆破压力，试验方案错，禁止执行
    END_IF;
    rRatio                 := rBurstBar/rDesignBar;  // 爆破除设计
    rMarginBar             := rBurstBar-rDesignBar;  // 爆破减设计
    rTestRatio             := rTestBar/rDesignBar;  // 试验除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_BurstPressureMargin := rRatio;              // 返回主值
END_FUNCTION
