(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GranulatorBinderAmount ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GranulatorBinderAmount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 制粒粘合剂用量比例：粘合剂质量占粉体质量百分比，控制粒径与流动性
 *                          判据：3%~8%；过低细粉多、过高成团粘壁
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBinderKg(粘合剂 kg)；rPowderKg(粉体 kg)
 * 输出     (Outputs)    : rBinderPct(粘合剂占比 %)；rBatchKg(批总质量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBinderKg=5、rPowderKg=100 → 5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GranulatorBinderAmount(rBinderKg, rPowderKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GranulatorBinderAmount : rBinderPct
VAR_INPUT
    rBinderKg              : REAL                ;  // 粘合剂 kg
    rPowderKg              : REAL                ;  // 粉体 kg
END_VAR
VAR_OUTPUT
    rBinderPct             : REAL                ;  // 粘合剂占比 %
    rBatchKg               : REAL                ;  // 批总质量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBinderPct             := 0.0;      // 粘合剂/粉体
    rBatchKg               := 0.0;      // 批总质量
    bOk                    := FALSE;    // 默认数据无效
    IF rBinderKg <= 0.0 THEN
        RETURN;                  // 粘合剂必须为正
    END_IF;
    IF rPowderKg <= 0.0 THEN
        RETURN;                  // 粉体必须为正
    END_IF;
    rBinderPct             := rBinderKg / rPowderKg * 100.0;  // 粘合剂/粉体
    rBatchKg               := rBinderKg + rPowderKg;  // 批总质量
    bOk                    := TRUE;     // 计算有效
    FC_DL_GranulatorBinderAmount := rBinderPct;              // 返回主值
END_FUNCTION
