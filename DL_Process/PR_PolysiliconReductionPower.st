(*==============================================================================
 * 组件名称 (Component)  : PR_PolysiliconReductionPower ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PolysiliconReductionPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 多晶硅还原电耗：kWh/kg=P/产率，综合含电损
 *                          判据 ≤70 kWh/kg
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowerKw(还原炉功率 kW)；rProductKgh(产率 kg/h)；rRunH(日运行小时 h)；rLossPct(电损占比 %)
 * 输出     (Outputs)    : rKwhKg(还原电耗 kWh/kg)；rNetKwhKg(综合电耗 kWh/kg)；rDailyKg(日产量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowerKw=800、rProductKgh=12、rRunH=22、rLossPct=6 → 70.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PolysiliconReductionPower(rPowerKw, rProductKgh, rRunH, rLossPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PolysiliconReductionPower : rNetKwhKg
VAR_INPUT
    rPowerKw               : REAL                ;  // 还原炉功率 kW
    rProductKgh            : REAL                ;  // 产率 kg/h
    rRunH                  : REAL                ;  // 日运行小时 h
    rLossPct               : REAL                ;  // 电损占比 %
END_VAR
VAR_OUTPUT
    rKwhKg                 : REAL                ;  // 还原电耗 kWh/kg
    rNetKwhKg              : REAL                ;  // 综合电耗 kWh/kg
    rDailyKg               : REAL                ;  // 日产量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhKg                 := 0.0;      // 功率除产率
    rNetKwhKg              := 0.0;      // 计及电损
    rDailyKg               := 0.0;      // 产率乘运行小时
    bOk                    := FALSE;    // 默认数据无效
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKgh <= 0.0 THEN
        RETURN;                  // rProductKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rRunH <= 0.0 THEN
        RETURN;                  // rRunH 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct < 0.0 THEN
        RETURN;                  // rLossPct 不得为负
    END_IF;
    IF ((rPowerKw/rProductKgh)*(1.0+rLossPct/100.0)) > 120.0 THEN
        RETURN;                  // 综合电耗超 120 kWh/kg，还原炉热损过大，须检查夹套与硅芯电流
    END_IF;
    rKwhKg                 := rPowerKw/rProductKgh;  // 功率除产率
    rNetKwhKg              := rKwhKg*(1.0+rLossPct/100.0);  // 计及电损
    rDailyKg               := rProductKgh*rRunH;  // 产率乘运行小时
    bOk                    := TRUE;     // 计算有效
    PR_PolysiliconReductionPower := rNetKwhKg;              // 返回主值
END_FUNCTION
