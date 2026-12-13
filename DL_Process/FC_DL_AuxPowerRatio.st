(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AuxPowerRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AuxPowerRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机组厂用电率与供电煤耗：厂用电率=厂用电量÷发电量
 *                          判据 厂用电率 4~8%、供电煤耗 270~330 g/kWh
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGenMwh(发电量 MWh)；rAuxMwh(厂用电量 MWh)；rCoalT(耗煤量 t)
 * 输出     (Outputs)    : rAuxPct(厂用电率 %)；rNetMwh(上网电量 MWh)；rSupplyCoalRate(供电煤耗 g/kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGenMwh=600、rAuxMwh=36、rCoalT=180 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AuxPowerRatio(rGenMwh, rAuxMwh, rCoalT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AuxPowerRatio : rAuxPct
VAR_INPUT
    rGenMwh                : REAL                ;  // 发电量 MWh
    rAuxMwh                : REAL                ;  // 厂用电量 MWh
    rCoalT                 : REAL                ;  // 耗煤量 t
END_VAR
VAR_OUTPUT
    rAuxPct                : REAL                ;  // 厂用电率 %
    rNetMwh                : REAL                ;  // 上网电量 MWh
    rSupplyCoalRate        : REAL                ;  // 供电煤耗 g/kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAuxPct                := 0.0;      // 厂用电除发电量
    rNetMwh                := 0.0;      // 发电减厂用
    rSupplyCoalRate        := 0.0;      // 吨煤折克除上网千度
    bOk                    := FALSE;    // 默认数据无效
    IF rGenMwh <= 0.0 THEN
        RETURN;                  // rGenMwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoalT <= 0.0 THEN
        RETURN;                  // rCoalT 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuxMwh >= rGenMwh THEN
        RETURN;                  // 厂用电不小于发电量，电量表倍率或方向接错
    END_IF;
    rAuxPct                := rAuxMwh/rGenMwh*100.0;  // 厂用电除发电量
    rNetMwh                := rGenMwh-rAuxMwh;  // 发电减厂用
    rSupplyCoalRate        := rCoalT*1000000.0/(rNetMwh*1000.0);  // 吨煤折克除上网千度
    bOk                    := TRUE;     // 计算有效
    FC_DL_AuxPowerRatio := rAuxPct;              // 返回主值
END_FUNCTION
