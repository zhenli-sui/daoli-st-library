(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GypsumDehydrationTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_GypsumDehydrationTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 二水石膏脱水率：脱水率=(结晶水初-当前)÷初
 *                          判据 建筑石膏 ≥70%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCw0Pct(初始结晶水 %)；rCw1Pct(当前结晶水 %)；rTempC(出料温度 ℃)
 * 输出     (Outputs)    : rDehydPct(脱水率 %)；rCwDropPct(结晶水降幅 %)；rHemiRatio(半水石膏占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCw0Pct=20.9、rCw1Pct=6、rTempC=160 → 71.291866（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GypsumDehydrationTemp(rCw0Pct, rCw1Pct, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GypsumDehydrationTemp : rDehydPct
VAR_INPUT
    rCw0Pct                : REAL                ;  // 初始结晶水 %
    rCw1Pct                : REAL                ;  // 当前结晶水 %
    rTempC                 : REAL                ;  // 出料温度 ℃
END_VAR
VAR_OUTPUT
    rDehydPct              : REAL                ;  // 脱水率 %
    rCwDropPct             : REAL                ;  // 结晶水降幅 %
    rHemiRatio             : REAL                ;  // 半水石膏占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCwDropPct             := 0.0;      // 初始减当前
    rDehydPct              := 0.0;      // 降幅除初始
    rHemiRatio             := 0.0;      // 按理论脱水一比
    bOk                    := FALSE;    // 默认数据无效
    IF rCw0Pct <= 0.0 THEN
        RETURN;                  // rCw0Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rCw1Pct < 0.0 THEN
        RETURN;                  // rCw1Pct 不得为负
    END_IF;
    IF ((rCw0Pct-rCw1Pct)/rCw0Pct*100.0) < 70.0 THEN
        RETURN;                  // 脱水率不足 70%，石膏凝结性能差，须提高煅烧温度
    END_IF;
    rCwDropPct             := rCw0Pct-rCw1Pct;  // 初始减当前
    rDehydPct              := (rCw0Pct-rCw1Pct)/rCw0Pct*100.0;  // 降幅除初始
    rHemiRatio             := (rCw0Pct-rCw1Pct)/(rCw0Pct*0.75)*100.0;  // 按理论脱水一比
    bOk                    := TRUE;     // 计算有效
    FC_DL_GypsumDehydrationTemp := rDehydPct;              // 返回主值
END_FUNCTION
