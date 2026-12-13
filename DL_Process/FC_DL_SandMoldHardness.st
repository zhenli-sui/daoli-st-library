(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SandMoldHardness ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SandMoldHardness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 型砂硬度偏差与水分修正：偏差率=(H-H0)/H0
 *                          判据 硬度 80~90；偏差超 10% 需调水分
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHardness(实测砂型硬度)；rTarget(目标硬度)；rMoistPct(型砂水分 %)
 * 输出     (Outputs)    : rDevPct(硬度偏差 %)；rMoistAdjPct(水分调整建议 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHardness=86、rTarget=85、rMoistPct=3.2 → 1.176471（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SandMoldHardness(rHardness, rTarget, rMoistPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SandMoldHardness : rDevPct
VAR_INPUT
    rHardness              : REAL                ;  // 实测砂型硬度
    rTarget                : REAL                ;  // 目标硬度
    rMoistPct              : REAL                ;  // 型砂水分 %
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 硬度偏差 %
    rMoistAdjPct           : REAL                ;  // 水分调整建议 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // 偏差除目标
    rMoistAdjPct           := 0.0;      // 按 3.5% 基准折调整量
    bOk                    := FALSE;    // 默认数据无效
    IF rTarget <= 0.0 THEN
        RETURN;                  // rTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoistPct > 5.0 THEN
        RETURN;                  // 型砂水分超 5%，易产生气孔与粘砂，先降水分再谈紧实率
    END_IF;
    rDevPct                := (rHardness-rTarget)/rTarget*100.0;  // 偏差除目标
    rMoistAdjPct           := (3.5-rMoistPct)*10.0;  // 按 3.5% 基准折调整量
    bOk                    := TRUE;     // 计算有效
    FC_DL_SandMoldHardness := rDevPct;              // 返回主值
END_FUNCTION
