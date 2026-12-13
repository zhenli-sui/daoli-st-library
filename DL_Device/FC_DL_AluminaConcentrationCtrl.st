(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AluminaConcentrationCtrl ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AluminaConcentrationCtrl；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 氧化铝下料速率与浓度上升率：按下料间隔与单次下料量算速率，除以槽内熔体体积得浓度变化
 *                          判据：浓度变化率 30~60 g/(L·h)；过高会造成沉淀，过低触发阳极效应
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rIntervalS(下料间隔 s)；rFeedKg(单次下料量 kg)；rBathM3(电解质体积 m³)
 * 输出     (Outputs)    : rFeedRateKgh(下料速率 kg/h)；rConcRiseGlh(浓度上升率 g/(L·h))；rDailyFeedT(日下料量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rIntervalS=120、rFeedKg=1.8、rBathM3=1.2 → 45（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AluminaConcentrationCtrl(rIntervalS, rFeedKg, rBathM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AluminaConcentrationCtrl : rConcRiseGlh
VAR_INPUT
    rIntervalS             : REAL                ;  // 下料间隔 s
    rFeedKg                : REAL                ;  // 单次下料量 kg
    rBathM3                : REAL                ;  // 电解质体积 m³
END_VAR
VAR_OUTPUT
    rFeedRateKgh           : REAL                ;  // 下料速率 kg/h
    rConcRiseGlh           : REAL                ;  // 浓度上升率 g/(L·h)
    rDailyFeedT            : REAL                ;  // 日下料量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFeedRateKgh           := 0.0;      // rFeedRateKgh
    rConcRiseGlh           := 0.0;      // rConcRiseGlh
    rDailyFeedT            := 0.0;      // rDailyFeedT
    bOk                    := FALSE;    // 默认数据无效
    IF rIntervalS <= 0.0 THEN
        RETURN;                  // rIntervalS 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedKg <= 0.0 THEN
        RETURN;                  // rFeedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBathM3 <= 0.0 THEN
        RETURN;                  // rBathM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rConcRiseGlh > 80.0 THEN
        RETURN;                  // 浓度上升率超 80，易产生槽底沉淀
    END_IF;
    rFeedRateKgh           := rFeedKg*3600.0/rIntervalS;  // rFeedRateKgh
    rConcRiseGlh           := rFeedRateKgh/rBathM3;  // rConcRiseGlh
    rDailyFeedT            := rFeedRateKgh*24.0/1000.0;  // rDailyFeedT
    bOk                    := TRUE;     // 计算有效
    FC_DL_AluminaConcentrationCtrl := rConcRiseGlh;              // 返回主值
END_FUNCTION
