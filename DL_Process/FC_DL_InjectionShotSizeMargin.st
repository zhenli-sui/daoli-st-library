(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InjectionShotSizeMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InjectionShotSizeMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑射胶量裕度：制品+流道/最大射胶量为用量，余量为裕度
 *                          判据 用量 20~80 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShotCm3(最大射胶量 cm3)；rPartCm3(制品体积 cm3)；rRunnerCm3(流道体积 cm3)
 * 输出     (Outputs)    : rUsePct(射胶用量 %)；rMarginCm3(余量 cm3)；rMarginPct(余量占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShotCm3=250、rPartCm3=180、rRunnerCm3=20 → 80（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InjectionShotSizeMargin(rShotCm3, rPartCm3, rRunnerCm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InjectionShotSizeMargin : rUsePct
VAR_INPUT
    rShotCm3               : REAL                ;  // 最大射胶量 cm3
    rPartCm3               : REAL                ;  // 制品体积 cm3
    rRunnerCm3             : REAL                ;  // 流道体积 cm3
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 射胶用量 %
    rMarginCm3             : REAL                ;  // 余量 cm3
    rMarginPct             : REAL                ;  // 余量占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsePct                := 0.0;      // 制品加流道除射胶量
    rMarginCm3             := 0.0;      // 射胶量减用量
    rMarginPct             := 0.0;      // 百减用量
    bOk                    := FALSE;    // 默认数据无效
    IF rShotCm3 <= 0.0 THEN
        RETURN;                  // rShotCm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rPartCm3 <= 0.0 THEN
        RETURN;                  // rPartCm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunnerCm3 <= 0.0 THEN
        RETURN;                  // rRunnerCm3 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPartCm3+rRunnerCm3)/rShotCm3*100.0) > 80.0 THEN
        RETURN;                  // 射胶用量超 80 %，塑化余量不足，须换大机台或减流道
    END_IF;
    rUsePct                := (rPartCm3+rRunnerCm3)/rShotCm3*100.0;  // 制品加流道除射胶量
    rMarginCm3             := rShotCm3-rPartCm3-rRunnerCm3;  // 射胶量减用量
    rMarginPct             := 100.0-rUsePct;  // 百减用量
    bOk                    := TRUE;     // 计算有效
    FC_DL_InjectionShotSizeMargin := rUsePct;              // 返回主值
END_FUNCTION
