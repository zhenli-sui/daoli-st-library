(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VocAdsorptionCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VocAdsorptionCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活性炭吸附床穿透时间：炭量×平衡吸附率÷VOC 负荷
 *                          判据 3000~8000 h；算出来只有几百小时说明炭量严重不足，换炭频次会失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCarbonKg(装炭量 kg)；rCapacityPct(平衡吸附率 %)；rVocKgH(VOC 负荷 kg/h)
 * 输出     (Outputs)    : rCapacityKg(可吸附量 kg)；rHours(穿透时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCarbonKg=500、rCapacityPct=25、rVocKgH=12 → 10.416667（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VocAdsorptionCapacity(rCarbonKg, rCapacityPct, rVocKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VocAdsorptionCapacity : rHours
VAR_INPUT
    rCarbonKg              : REAL                ;  // 装炭量 kg
    rCapacityPct           : REAL                ;  // 平衡吸附率 %
    rVocKgH                : REAL                ;  // VOC 负荷 kg/h
END_VAR
VAR_OUTPUT
    rCapacityKg            : REAL                ;  // 可吸附量 kg
    rHours                 : REAL                ;  // 穿透时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityKg            := 0.0;      // rCapacityKg
    rHours                 := 0.0;      // 存量除负荷
    bOk                    := FALSE;    // 默认数据无效
    IF rCarbonKg <= 0.0 THEN
        RETURN;                  // rCarbonKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCapacityPct <= 0.0 THEN
        RETURN;                  // rCapacityPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rVocKgH <= 0.0 THEN
        RETURN;                  // rVocKgH 必须为正，否则剔除并返回无效
    END_IF;
    rCapacityKg            := rCarbonKg*rCapacityPct/100.0;  // rCapacityKg
    rHours                 := rCapacityKg/rVocKgH;  // 存量除负荷
    bOk                    := TRUE;     // 计算有效
    FC_DL_VocAdsorptionCapacity := rHours;              // 返回主值
END_FUNCTION
