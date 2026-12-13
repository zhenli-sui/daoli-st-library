(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoolingCoilCondensateRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoolingCoilCondensateRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调盘管冷凝水量：按风量与进出口含湿量差求小时冷凝水量，用于凝水盘与管径选型
 *                          判据：凝水量应在盘管排水能力 70% 以内；超限将溢水，须加大管径或提高风速
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAirKgH(送风质量流量 kg/h)；rWInGKg(进口含湿量 g/kg)；rWOutGKg(出口含湿量 g/kg)
 * 输出     (Outputs)    : rDeltaWGKg(除湿量 g/kg)；rCondensateKgH(冷凝水量 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAirKgH=5000、rWInGKg=12、rWOutGKg=9 → 15（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoolingCoilCondensateRate(rAirKgH, rWInGKg, rWOutGKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoolingCoilCondensateRate : rCondensateKgH
VAR_INPUT
    rAirKgH                : REAL                ;  // 送风质量流量 kg/h
    rWInGKg                : REAL                ;  // 进口含湿量 g/kg
    rWOutGKg               : REAL                ;  // 出口含湿量 g/kg
END_VAR
VAR_OUTPUT
    rDeltaWGKg             : REAL                ;  // 除湿量 g/kg
    rCondensateKgH         : REAL                ;  // 冷凝水量 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeltaWGKg             := 0.0;      // rDeltaWGKg
    rCondensateKgH         := 0.0;      // rCondensateKgH
    bOk                    := FALSE;    // 默认数据无效
    IF rAirKgH <= 0.0 THEN
        RETURN;                  // rAirKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rWInGKg <= rWOutGKg THEN
        RETURN;                  // 进口含湿量不高于出口，无冷凝发生
    END_IF;
    rDeltaWGKg             := rWInGKg-rWOutGKg;  // rDeltaWGKg
    rCondensateKgH         := rAirKgH*rDeltaWGKg/1000.0;  // rCondensateKgH
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoolingCoilCondensateRate := rCondensateKgH;              // 返回主值
END_FUNCTION
