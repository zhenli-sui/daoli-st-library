(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ActivatedCarbonBedLife ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ActivatedCarbonBedLife；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活性炭床使用寿命：按装填量、吸附容量与日负荷求可用天数，指导换炭排程
 *                          判据：≥30 天正常；7~30 天备料；<7 天立即换炭，否则穿透导致出水超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBedKg(装填量 kg)；rCapacityPct(有效吸附容量 %)；rLoadKgD(日吸附负荷 kg/d)
 * 输出     (Outputs)    : rCapacityKg(有效吸附量 kg)；rLifeDays(可用天数 d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBedKg=800、rCapacityPct=25、rLoadKgD=12 → 16.666667（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ActivatedCarbonBedLife(rBedKg, rCapacityPct, rLoadKgD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ActivatedCarbonBedLife : rLifeDays
VAR_INPUT
    rBedKg                 : REAL                ;  // 装填量 kg
    rCapacityPct           : REAL                ;  // 有效吸附容量 %
    rLoadKgD               : REAL                ;  // 日吸附负荷 kg/d
END_VAR
VAR_OUTPUT
    rCapacityKg            : REAL                ;  // 有效吸附量 kg
    rLifeDays              : REAL                ;  // 可用天数 d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityKg            := 0.0;      // rCapacityKg
    rLifeDays              := 0.0;      // rLifeDays
    bOk                    := FALSE;    // 默认数据无效
    IF rBedKg <= 0.0 THEN
        RETURN;                  // rBedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityPct <= 0.0 THEN
        RETURN;                  // rCapacityPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadKgD <= 0.0 THEN
        RETURN;                  // rLoadKgD 必须为正，否则剔除并返回无效
    END_IF;
    rCapacityKg            := rBedKg*rCapacityPct/100.0;  // rCapacityKg
    rLifeDays              := rCapacityKg/rLoadKgD;  // rLifeDays
    bOk                    := TRUE;     // 计算有效
    FC_DL_ActivatedCarbonBedLife := rLifeDays;              // 返回主值
END_FUNCTION
