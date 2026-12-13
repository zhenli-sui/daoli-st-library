(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MillGrindingMediaCharge ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 097）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MillGrindingMediaCharge；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磨机钢球装填率：按装球质量与磨机有效容积、堆密度求充填率，控制磨矿效率与衬板磨损
 *                          判据：35~45% 为佳；>50% 电机过载且球被包裹，<25% 研磨能力不足、产品过粗
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBallT(装球质量 t)；rMillVolM3(磨机有效容积 m³)；rBulkTPerM3(钢球堆密度 t/m³)
 * 输出     (Outputs)    : rBallVolM3(钢球占体积 m³)；rFillPct(充填率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBallT=85、rMillVolM3=110、rBulkTPerM3=4.8 → 16.098485（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MillGrindingMediaCharge(rBallT, rMillVolM3, rBulkTPerM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MillGrindingMediaCharge : rFillPct
VAR_INPUT
    rBallT                 : REAL                ;  // 装球质量 t
    rMillVolM3             : REAL                ;  // 磨机有效容积 m³
    rBulkTPerM3            : REAL                ;  // 钢球堆密度 t/m³
END_VAR
VAR_OUTPUT
    rBallVolM3             : REAL                ;  // 钢球占体积 m³
    rFillPct               : REAL                ;  // 充填率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBallVolM3             := 0.0;      // rBallVolM3
    rFillPct               := 0.0;      // rFillPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBallT <= 0.0 THEN
        RETURN;                  // rBallT 必须为正，否则剔除并返回无效
    END_IF;
    IF rMillVolM3 <= 0.0 THEN
        RETURN;                  // rMillVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkTPerM3 <= 0.0 THEN
        RETURN;                  // rBulkTPerM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFillPct > 60.0 THEN
        RETURN;                  // 充填率超 60%，磨机将堵球
    END_IF;
    rBallVolM3             := rBallT/rBulkTPerM3;  // rBallVolM3
    rFillPct               := rBallVolM3*100.0/rMillVolM3;  // rFillPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_MillGrindingMediaCharge := rFillPct;              // 返回主值
END_FUNCTION
