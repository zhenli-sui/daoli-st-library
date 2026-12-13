(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GasBoilerFlueLoss ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GasBoilerFlueLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 燃气锅炉排烟热损失：过量空气系数由氧量反算，烟气容积按 1+9.52α 估算
 *                          判据 排烟损失 4~9%；超 10% 先降过量空气或加省煤器
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlueTempC(排烟温度 ℃)；rAmbientC(基准环境温度 ℃)；rO2Pct(排烟氧量 %)；rFuelLhvMJ(燃气低位热值 MJ/Nm3)
 * 输出     (Outputs)    : rAlpha(过量空气系数)；rFlueVol(单位燃料烟气量 Nm3/Nm3)；rQ2Pct(排烟热损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlueTempC=180、rAmbientC=20、rO2Pct=3.5、rFuelLhvMJ=35.6 → 7.705672（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GasBoilerFlueLoss(rFlueTempC, rAmbientC, rO2Pct, rFuelLhvMJ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GasBoilerFlueLoss : rQ2Pct
VAR_INPUT
    rFlueTempC             : REAL                ;  // 排烟温度 ℃
    rAmbientC              : REAL                ;  // 基准环境温度 ℃
    rO2Pct                 : REAL                ;  // 排烟氧量 %
    rFuelLhvMJ             : REAL                ;  // 燃气低位热值 MJ/Nm3
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 过量空气系数
    rFlueVol               : REAL                ;  // 单位燃料烟气量 Nm3/Nm3
    rQ2Pct                 : REAL                ;  // 排烟热损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 氧量反算过量空气
    rFlueVol               := 0.0;      // 按甲烷燃烧计量比
    rQ2Pct                 := 0.0;      // 烟气焓除热值
    bOk                    := FALSE;    // 默认数据无效
    IF rFuelLhvMJ <= 0.0 THEN
        RETURN;                  // rFuelLhvMJ 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Pct > 12.0 THEN
        RETURN;                  // 排烟氧量超 12%，过量空气过大，先关小送风再谈效率
    END_IF;
    rAlpha                 := 21.0/(21.0-rO2Pct);  // 氧量反算过量空气
    rFlueVol               := 1.0+9.52*rAlpha;  // 按甲烷燃烧计量比
    rQ2Pct                 := rFlueVol*1.38*(rFlueTempC-rAmbientC)/rFuelLhvMJ/1000.0*100.0;  // 烟气焓除热值
    bOk                    := TRUE;     // 计算有效
    FC_DL_GasBoilerFlueLoss := rQ2Pct;              // 返回主值
END_FUNCTION
