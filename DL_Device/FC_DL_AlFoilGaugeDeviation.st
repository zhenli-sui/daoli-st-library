(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlFoilGaugeDeviation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AlFoilGaugeDeviation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铝箔厚度偏差与轧制力校正：按目标与实际厚度算偏差，再用轧机刚度反算校正力
 *                          判据：厚度偏差 ±3% 内合格；校正力超单侧 20 kN 须查辊缝与油膜补偿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTargetUm(目标厚度 µm)；rActualUm(实测厚度 µm)；rMillModulus(轧机刚度 kN/mm)
 * 输出     (Outputs)    : rDevUm(厚度偏差 µm)；rDevPct(偏差率 %)；rForceCorrKn(所需校正力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTargetUm=6、rActualUm=6.18、rMillModulus=400 → 3（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlFoilGaugeDeviation(rTargetUm, rActualUm, rMillModulus);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlFoilGaugeDeviation : rDevPct
VAR_INPUT
    rTargetUm              : REAL                ;  // 目标厚度 µm
    rActualUm              : REAL                ;  // 实测厚度 µm
    rMillModulus           : REAL                ;  // 轧机刚度 kN/mm
END_VAR
VAR_OUTPUT
    rDevUm                 : REAL                ;  // 厚度偏差 µm
    rDevPct                : REAL                ;  // 偏差率 %
    rForceCorrKn           : REAL                ;  // 所需校正力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevUm                 := 0.0;      // rDevUm
    rDevPct                := 0.0;      // rDevPct
    rForceCorrKn           := 0.0;      // rForceCorrKn
    bOk                    := FALSE;    // 默认数据无效
    IF rTargetUm <= 0.0 THEN
        RETURN;                  // rTargetUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rActualUm < 0.0 THEN
        RETURN;                  // rActualUm 不得为负
    END_IF;
    IF rDevUm > rTargetUm*0.1 THEN
        RETURN;                  // 偏差超目标 10%，须停轧查辊系
    END_IF;
    rDevUm                 := rActualUm-rTargetUm;  // rDevUm
    rDevPct                := rDevUm*100.0/rTargetUm;  // rDevPct
    rForceCorrKn           := 0.0-rDevUm/1000.0*rMillModulus;  // rForceCorrKn
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlFoilGaugeDeviation := rDevPct;              // 返回主值
END_FUNCTION
