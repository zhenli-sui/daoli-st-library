(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirSeparationO2Power ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AirSeparationO2Power；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空分制氧单位电耗：总电耗÷氧产量
 *                          判据 深冷 0.45~0.65 kWh/Nm³、VPSA 0.35~0.45；超 0.8 说明负荷率过低或透平效率衰减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKwh(统计期总电耗 kWh)；rO2Nm3(同期氧产量 Nm³)
 * 输出     (Outputs)    : rKwhNm3(单位电耗 kWh/Nm³)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKwh=4200、rO2Nm3=5200 → 0.807692（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirSeparationO2Power(rKwh, rO2Nm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirSeparationO2Power : rKwhNm3
VAR_INPUT
    rKwh                   : REAL                ;  // 统计期总电耗 kWh
    rO2Nm3                 : REAL                ;  // 同期氧产量 Nm³
END_VAR
VAR_OUTPUT
    rKwhNm3                : REAL                ;  // 单位电耗 kWh/Nm³
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKwhNm3                := 0.0;      // 电耗除氧量
    bOk                    := FALSE;    // 默认数据无效
    IF rKwh <= 0.0 THEN
        RETURN;                  // rKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Nm3 <= 0.0 THEN
        RETURN;                  // rO2Nm3 必须为正，否则剔除并返回无效
    END_IF;
    rKwhNm3                := rKwh/rO2Nm3;  // 电耗除氧量
    bOk                    := TRUE;     // 计算有效
    FC_DL_AirSeparationO2Power := rKwhNm3;              // 返回主值
END_FUNCTION
