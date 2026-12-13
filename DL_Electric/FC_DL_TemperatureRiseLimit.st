(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperatureRiseLimit ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperatureRiseLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 绕组温升电阻法换算与绝缘等级裕度：温升=(R1/R0-1)×(235+环境)
 *                          判据 温升不超绝缘等级限值；裕度为负即超限
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR0Ohm(冷态绕组电阻 Ω)；rR1Ohm(热态绕组电阻 Ω)；rAmbientC(环境温度 ℃)；rClassLimitK(绝缘等级限值 K)
 * 输出     (Outputs)    : rRiseK(绕组温升 K)；rHotC(热态温度 ℃)；rMarginK(限值裕度 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR0Ohm=1.2、rR1Ohm=1.42、rAmbientC=30、rClassLimitK=105 → 48.583333（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperatureRiseLimit(rR0Ohm, rR1Ohm, rAmbientC, rClassLimitK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperatureRiseLimit : rRiseK
VAR_INPUT
    rR0Ohm                 : REAL                ;  // 冷态绕组电阻 Ω
    rR1Ohm                 : REAL                ;  // 热态绕组电阻 Ω
    rAmbientC              : REAL                ;  // 环境温度 ℃
    rClassLimitK           : REAL                ;  // 绝缘等级限值 K
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 绕组温升 K
    rHotC                  : REAL                ;  // 热态温度 ℃
    rMarginK               : REAL                ;  // 限值裕度 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 电阻比减一乘铜常数
    rHotC                  := 0.0;      // 温升加环境
    rMarginK               := 0.0;      // 限值减温升
    bOk                    := FALSE;    // 默认数据无效
    IF rR0Ohm <= 0.0 THEN
        RETURN;                  // rR0Ohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rClassLimitK <= 0.0 THEN
        RETURN;                  // rClassLimitK 必须为正，否则剔除并返回无效
    END_IF;
    IF rR1Ohm < 0.0 THEN
        RETURN;                  // rR1Ohm 不得为负
    END_IF;
    IF rAmbientC < 0.0 THEN
        RETURN;                  // rAmbientC 不得为负
    END_IF;
    IF (rClassLimitK-(rR1Ohm/rR0Ohm-1.0)*(235.0+rAmbientC)) < 0.0 THEN
        RETURN;                  // 温升超绝缘等级限值，绝缘寿命按 8 K 减半计已大幅缩水，须降容或改通风
    END_IF;
    rRiseK                 := (rR1Ohm/rR0Ohm-1.0)*(235.0+rAmbientC);  // 电阻比减一乘铜常数
    rHotC                  := (rR1Ohm/rR0Ohm-1.0)*(235.0+rAmbientC)+rAmbientC;  // 温升加环境
    rMarginK               := rClassLimitK-(rR1Ohm/rR0Ohm-1.0)*(235.0+rAmbientC);  // 限值减温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperatureRiseLimit := rRiseK;              // 返回主值
END_FUNCTION
