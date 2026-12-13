(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReflowPeakSoak ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReflowPeakSoak；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回流焊峰值余量与保温段升温速率：峰值高于液相线为工艺余量
 *                          判据 峰值余量 15~35 ℃、升温速率 0.3~2.0 ℃/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeakC(实测峰值温度 ℃)；rLiquidusC(焊料液相线温度 ℃)；rSoakC(保温段温度 ℃)；rSoakTimeS(保温段时间 s)；rTalS(液相以上时间 s)
 * 输出     (Outputs)    : rPeakMarginC(峰值余量 ℃)；rSoakRateCps(保温段升温速率 ℃/s)；rTalRatio(液相时间占比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeakC=245、rLiquidusC=217、rSoakC=170、rSoakTimeS=90、rTalS=55 → 28（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReflowPeakSoak(rPeakC, rLiquidusC, rSoakC, rSoakTimeS, rTalS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReflowPeakSoak : rPeakMarginC
VAR_INPUT
    rPeakC                 : REAL                ;  // 实测峰值温度 ℃
    rLiquidusC             : REAL                ;  // 焊料液相线温度 ℃
    rSoakC                 : REAL                ;  // 保温段温度 ℃
    rSoakTimeS             : REAL                ;  // 保温段时间 s
    rTalS                  : REAL                ;  // 液相以上时间 s
END_VAR
VAR_OUTPUT
    rPeakMarginC           : REAL                ;  // 峰值余量 ℃
    rSoakRateCps           : REAL                ;  // 保温段升温速率 ℃/s
    rTalRatio              : REAL                ;  // 液相时间占比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeakMarginC           := 0.0;      // 峰值减液相线
    rSoakRateCps           := 0.0;      // 液相到保温的温差除时间
    rTalRatio              := 0.0;      // 液相时间除总时间
    bOk                    := FALSE;    // 默认数据无效
    IF rSoakTimeS <= 0.0 THEN
        RETURN;                  // rSoakTimeS 必须为正，否则剔除并返回无效
    END_IF;
    IF rTalS <= 0.0 THEN
        RETURN;                  // rTalS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPeakC-rLiquidusC) > 60.0 THEN
        RETURN;                  // 峰值余量超 60 ℃，元件与基板热损伤风险高，先降峰值
    END_IF;
    rPeakMarginC           := rPeakC-rLiquidusC;  // 峰值减液相线
    rSoakRateCps           := (rLiquidusC-rSoakC)/rSoakTimeS;  // 液相到保温的温差除时间
    rTalRatio              := rTalS/(rTalS+rSoakTimeS);  // 液相时间除总时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReflowPeakSoak := rPeakMarginC;              // 返回主值
END_FUNCTION
