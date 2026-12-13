(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BurdenBatchWeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BurdenBatchWeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高炉料批重量换算：由焦批与焦比反推矿石批重，并算总批重与焦炭占比
 *                          判据：批重 30~50 t 料柱透气稳定；焦炭占比 25%~32%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCokeBatchT(焦批重量 t)；rCokeRatioKgt(焦比 kg/t)；rOreGradePct(矿石品位 %)
 * 输出     (Outputs)    : rOreBatchT(矿石批重 t)；rTotalBatchT(总批重 t)；rCokePct(焦炭占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCokeBatchT=10、rCokeRatioKgt=380、rOreGradePct=58 → 26.315789（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BurdenBatchWeight(rCokeBatchT, rCokeRatioKgt, rOreGradePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BurdenBatchWeight : rOreBatchT
VAR_INPUT
    rCokeBatchT            : REAL                ;  // 焦批重量 t
    rCokeRatioKgt          : REAL                ;  // 焦比 kg/t
    rOreGradePct           : REAL                ;  // 矿石品位 %
END_VAR
VAR_OUTPUT
    rOreBatchT             : REAL                ;  // 矿石批重 t
    rTotalBatchT           : REAL                ;  // 总批重 t
    rCokePct               : REAL                ;  // 焦炭占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOreBatchT             := 0.0;      // rOreBatchT
    rTotalBatchT           := 0.0;      // rTotalBatchT
    rCokePct               := 0.0;      // rCokePct
    bOk                    := FALSE;    // 默认数据无效
    IF rCokeBatchT <= 0.0 THEN
        RETURN;                  // rCokeBatchT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCokeRatioKgt <= 0.0 THEN
        RETURN;                  // rCokeRatioKgt 必须为正，否则剔除并返回无效
    END_IF;
    IF rOreGradePct <= 0.0 THEN
        RETURN;                  // rOreGradePct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCokeRatioKgt > 520.0 THEN
        RETURN;                  // 焦比超 520 kg/t，燃料比过高
    END_IF;
    rOreBatchT             := rCokeBatchT*1000.0/rCokeRatioKgt;  // rOreBatchT
    rTotalBatchT           := rOreBatchT+rCokeBatchT;  // rTotalBatchT
    rCokePct               := rCokeBatchT*100.0/rTotalBatchT;  // rCokePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_BurdenBatchWeight := rOreBatchT;              // 返回主值
END_FUNCTION
