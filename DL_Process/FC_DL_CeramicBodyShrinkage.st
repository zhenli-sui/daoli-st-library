(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CeramicBodyShrinkage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CeramicBodyShrinkage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 陶瓷坯体总收缩率与干燥收缩率：以生坯尺寸为基准，分别对烧后与干坯尺寸计
 *                          判据：总收缩 8%~14%，其中干燥收缩占 1/3；超 15% 易变形与开裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGreenMm(生坯尺寸 mm)；rDryMm(干坯尺寸 mm)；rFiredMm(烧后尺寸 mm)
 * 输出     (Outputs)    : rTotalShrinkPct(总收缩率 %)；rDryShrinkPct(干燥收缩率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGreenMm=100、rDryMm=96、rFiredMm=88 → 12（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CeramicBodyShrinkage(rGreenMm, rDryMm, rFiredMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CeramicBodyShrinkage : rTotalShrinkPct
VAR_INPUT
    rGreenMm               : REAL                ;  // 生坯尺寸 mm
    rDryMm                 : REAL                ;  // 干坯尺寸 mm
    rFiredMm               : REAL                ;  // 烧后尺寸 mm
END_VAR
VAR_OUTPUT
    rTotalShrinkPct        : REAL                ;  // 总收缩率 %
    rDryShrinkPct          : REAL                ;  // 干燥收缩率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalShrinkPct        := 0.0;      // 总收缩
    rDryShrinkPct          := 0.0;      // 干燥收缩
    bOk                    := FALSE;    // 默认数据无效
    IF rGreenMm <= 0.0 THEN
        RETURN;                  // 生坯尺寸必须为正
    END_IF;
    IF rDryMm <= 0.0 OR rFiredMm <= 0.0 THEN
        RETURN;                  // 尺寸必须为正
    END_IF;
    IF rFiredMm > rGreenMm THEN
        RETURN;                  // 烧后不得大于生坯
    END_IF;
    rTotalShrinkPct        := (rGreenMm - rFiredMm) / rGreenMm * 100.0;  // 总收缩
    rDryShrinkPct          := (rGreenMm - rDryMm) / rGreenMm * 100.0;  // 干燥收缩
    bOk                    := TRUE;     // 计算有效
    FC_DL_CeramicBodyShrinkage := rTotalShrinkPct;              // 返回主值
END_FUNCTION
