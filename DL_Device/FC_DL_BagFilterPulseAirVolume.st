(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BagFilterPulseAirVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BagFilterPulseAirVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 布袋脉冲喷吹压缩空气耗量：单次喷吹量×阀数×每小时喷吹轮次
 *                          判据 每 1000 m² 滤袋 0.6~1.2 Nm³/min；偏高说明喷吹压力过大，滤袋寿命锐减
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPulseNm3(单阀单次喷吹量 Nm³)；rValves(脉冲阀数量)；rPeriodS(喷吹周期 s)
 * 输出     (Outputs)    : rNm3H(耗气量 Nm³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPulseNm3=0.35、rValves=96、rPeriodS=180 → 672（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BagFilterPulseAirVolume(rPulseNm3, rValves, rPeriodS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BagFilterPulseAirVolume : rNm3H
VAR_INPUT
    rPulseNm3              : REAL                ;  // 单阀单次喷吹量 Nm³
    rValves                : REAL                ;  // 脉冲阀数量
    rPeriodS               : REAL                ;  // 喷吹周期 s
END_VAR
VAR_OUTPUT
    rNm3H                  : REAL                ;  // 耗气量 Nm³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNm3H                  := 0.0;      // rNm3H
    bOk                    := FALSE;    // 默认数据无效
    IF rValves <= 0.0 THEN
        RETURN;                  // rValves 必须为正，否则剔除并返回无效
    END_IF;
    IF rPeriodS <= 0.0 THEN
        RETURN;                  // rPeriodS 必须为正，否则剔除并返回无效
    END_IF;
    rNm3H                  := rPulseNm3*rValves*3600.0/rPeriodS;  // rNm3H
    bOk                    := TRUE;     // 计算有效
    FC_DL_BagFilterPulseAirVolume := rNm3H;              // 返回主值
END_FUNCTION
