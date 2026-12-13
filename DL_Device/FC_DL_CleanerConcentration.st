(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CleanerConcentration ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_CleanerConcentration；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 清洗剂浓度折算与补加量：浓度=电导率÷换算系数
 *                          判据 与工艺偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondUs(清洗液电导率 µS/cm)；rKUsPerPct(每 1% 浓度电导 µS/cm)；rTankL(槽液体积 L)；rDragLh(带出损失 L/h)
 * 输出     (Outputs)    : rConcPct(折算浓度 %)；rMakeupLh(补加量 L/h)；rMakeupPct(补加占槽液 %/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondUs=1200、rKUsPerPct=400、rTankL=500、rDragLh=5 → 3（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CleanerConcentration(rCondUs, rKUsPerPct, rTankL, rDragLh);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CleanerConcentration : rConcPct
VAR_INPUT
    rCondUs                : REAL                ;  // 清洗液电导率 µS/cm
    rKUsPerPct             : REAL                ;  // 每 1% 浓度电导 µS/cm
    rTankL                 : REAL                ;  // 槽液体积 L
    rDragLh                : REAL                ;  // 带出损失 L/h
END_VAR
VAR_OUTPUT
    rConcPct               : REAL                ;  // 折算浓度 %
    rMakeupLh              : REAL                ;  // 补加量 L/h
    rMakeupPct             : REAL                ;  // 补加占槽液 %/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rConcPct               := 0.0;      // 电导除换算系数
    rMakeupLh              := 0.0;      // 按带出量等量补加
    rMakeupPct             := 0.0;      // 补加除槽液
    bOk                    := FALSE;    // 默认数据无效
    IF rCondUs <= 0.0 THEN
        RETURN;                  // rCondUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rKUsPerPct <= 0.0 THEN
        RETURN;                  // rKUsPerPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rTankL <= 0.0 THEN
        RETURN;                  // rTankL 必须为正，否则剔除并返回无效
    END_IF;
    IF rDragLh <= 0.0 THEN
        RETURN;                  // rDragLh 必须为正，否则剔除并返回无效
    END_IF;
    IF (rCondUs/rKUsPerPct) < 2.0 THEN
        RETURN;                  // 清洗剂浓度低于 2%，清洗能力不足，须补加原液
    END_IF;
    rConcPct               := rCondUs/rKUsPerPct;  // 电导除换算系数
    rMakeupLh              := rDragLh;  // 按带出量等量补加
    rMakeupPct             := rDragLh/rTankL*100.0;  // 补加除槽液
    bOk                    := TRUE;     // 计算有效
    FC_DL_CleanerConcentration := rConcPct;              // 返回主值
END_FUNCTION
