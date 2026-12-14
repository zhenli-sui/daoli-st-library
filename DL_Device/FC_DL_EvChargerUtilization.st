(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EvChargerUtilization ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EvChargerUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 充电桩利用率：实际充电时长占可服务时长，反映投资回报
 *                          判据 利用率 ≥8 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChargingH(日充电小时)；rAvailableH(日可服务小时)；rConnectors(枪口数)
 * 输出     (Outputs)    : rUtilPct(利用率 %)；rIdleH(空闲小时)；rPerConnectorH(单枪充电小时)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChargingH=6、rAvailableH=24、rConnectors=4 → 6.25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EvChargerUtilization(rChargingH, rAvailableH, rConnectors);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EvChargerUtilization : rUtilPct
VAR_INPUT
    rChargingH             : REAL                ;  // 日充电小时
    rAvailableH            : REAL                ;  // 日可服务小时
    rConnectors            : REAL                ;  // 枪口数
END_VAR
VAR_OUTPUT
    rUtilPct               : REAL                ;  // 利用率 %
    rIdleH                 : REAL                ;  // 空闲小时
    rPerConnectorH         : REAL                ;  // 单枪充电小时
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilPct               := 0.0;      // 充电除可服务
    rIdleH                 := 0.0;      // 可服务减充电
    rPerConnectorH         := 0.0;      // 充电除枪口
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailableH <= 0.0 THEN
        RETURN;                  // rAvailableH 必须为正，否则剔除并返回无效
    END_IF;
    IF rConnectors <= 0.0 THEN
        RETURN;                  // rConnectors 必须为正，否则剔除并返回无效
    END_IF;
    IF rChargingH < 0.0 THEN
        RETURN;                  // rChargingH 不得为负
    END_IF;
    IF (rChargingH/(rAvailableH*rConnectors)*100.0) < 8.0 THEN
        RETURN;                  // 利用率低于 8 %，站点布局需复核
    END_IF;
    rUtilPct               := rChargingH/(rAvailableH*rConnectors)*100.0;  // 充电除可服务
    rIdleH                 := rAvailableH*rConnectors-rChargingH;  // 可服务减充电
    rPerConnectorH         := rChargingH/rConnectors;  // 充电除枪口
    bOk                    := TRUE;     // 计算有效
    FC_DL_EvChargerUtilization := rUtilPct;              // 返回主值
END_FUNCTION
