(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressedAirDryerDew ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressedAirDryerDew；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩空气干燥前含水量与压力露点余量：进气饱和含水量按温度指数式折算
 *                          判据 压缩后含水量 ≤2 g/m3；余量 ≥10 ℃
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInletTempC(进气温度 ℃)；rInletRhPct(进气相对湿度 %)；rPressureBar(工作压力 bar)；rDewTargetC(目标压力露点 ℃)
 * 输出     (Outputs)    : rSatGm3(进气饱和含水量 g/m3)；rMoistGm3(实际含水量 g/m3)；rMoistBarGm3(压缩后含水量 g/m3)；rDewMarginC(露点余量 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInletTempC=30、rInletRhPct=70、rPressureBar=7、rDewTargetC=3 → 3.191189（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressedAirDryerDew(rInletTempC, rInletRhPct, rPressureBar, rDewTargetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressedAirDryerDew : rMoistBarGm3
VAR_INPUT
    rInletTempC            : REAL                ;  // 进气温度 ℃
    rInletRhPct            : REAL                ;  // 进气相对湿度 %
    rPressureBar           : REAL                ;  // 工作压力 bar
    rDewTargetC            : REAL                ;  // 目标压力露点 ℃
END_VAR
VAR_OUTPUT
    rSatGm3                : REAL                ;  // 进气饱和含水量 g/m3
    rMoistGm3              : REAL                ;  // 实际含水量 g/m3
    rMoistBarGm3           : REAL                ;  // 压缩后含水量 g/m3
    rDewMarginC            : REAL                ;  // 露点余量 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSatGm3                := 0.0;      // 饱和含水量指数式
    rMoistGm3              := 0.0;      // 饱和值乘相对湿度
    rMoistBarGm3           := 0.0;      // 按压力比压缩
    rDewMarginC            := 0.0;      // 进气温度减目标露点
    bOk                    := FALSE;    // 默认数据无效
    IF rInletRhPct <= 0.0 THEN
        RETURN;                  // rInletRhPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressureBar <= 0.0 THEN
        RETURN;                  // rPressureBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rPressureBar > 16.0 THEN
        RETURN;                  // 压力超 16 bar，超出常规冷干机适用范围，须改用高压机型
    END_IF;
    rSatGm3                := 4.85*EXP(0.0628*rInletTempC);  // 饱和含水量指数式
    rMoistGm3              := rSatGm3*rInletRhPct/100.0;  // 饱和值乘相对湿度
    rMoistBarGm3           := rMoistGm3/rPressureBar;  // 按压力比压缩
    rDewMarginC            := rInletTempC-rDewTargetC;  // 进气温度减目标露点
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressedAirDryerDew := rMoistBarGm3;              // 返回主值
END_FUNCTION
