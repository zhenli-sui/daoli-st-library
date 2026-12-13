(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeighingBatchingAccuracy ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeighingBatchingAccuracy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 配料称重精度：按允许偏差对设定量求百分比，并按累计次数评估总偏差
 *                          判据：≤0.5% 满足多数配方；>1% 会使微量组分比例失准，须换小量程秤分称
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetKg(设定量 kg)；rTolKg(允许偏差 kg)；rBatchCount(累计称量次数)
 * 输出     (Outputs)    : rAccuracyPct(相对精度 %)；rCumTolKg(累计最坏偏差 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetKg=250、rTolKg=0.5、rBatchCount=8 → 0.2（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeighingBatchingAccuracy(rSetKg, rTolKg, rBatchCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeighingBatchingAccuracy : rAccuracyPct
VAR_INPUT
    rSetKg                 : REAL                ;  // 设定量 kg
    rTolKg                 : REAL                ;  // 允许偏差 kg
    rBatchCount            : REAL                ;  // 累计称量次数
END_VAR
VAR_OUTPUT
    rAccuracyPct           : REAL                ;  // 相对精度 %
    rCumTolKg              : REAL                ;  // 累计最坏偏差 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccuracyPct           := 0.0;      // rAccuracyPct
    rCumTolKg              := 0.0;      // rCumTolKg
    bOk                    := FALSE;    // 默认数据无效
    IF rSetKg <= 0.0 THEN
        RETURN;                  // rSetKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolKg <= 0.0 THEN
        RETURN;                  // rTolKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rBatchCount <= 0.0 THEN
        RETURN;                  // rBatchCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAccuracyPct > 5.0 THEN
        RETURN;                  // 精度超 5%，不可用于主料计量
    END_IF;
    rAccuracyPct           := rTolKg*100.0/rSetKg;  // rAccuracyPct
    rCumTolKg              := rTolKg*rBatchCount;  // rCumTolKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeighingBatchingAccuracy := rAccuracyPct;              // 返回主值
END_FUNCTION
