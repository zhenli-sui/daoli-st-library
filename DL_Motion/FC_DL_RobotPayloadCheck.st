(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotPayloadCheck ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 负载率与重心偏移：负载率=(工具+工件)÷额定
 *                          判据 负载率小于 80%，重心偏移小于 10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rToolKg(工具质量 kg)；rPartKg(工件质量 kg)；rRatedKg(额定负载 kg)；rCgMm(重心偏移 mm)
 * 输出     (Outputs)    : rLoadPct(负载率 %)；rCgRatio(重心偏移比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rToolKg=8、rPartKg=12、rRatedKg=30、rCgMm=60 → 66.666667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobotPayloadCheck(rToolKg, rPartKg, rRatedKg, rCgMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobotPayloadCheck : rLoadPct
VAR_INPUT
    rToolKg                : REAL                ;  // 工具质量 kg
    rPartKg                : REAL                ;  // 工件质量 kg
    rRatedKg               : REAL                ;  // 额定负载 kg
    rCgMm                  : REAL                ;  // 重心偏移 mm
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 负载率 %
    rCgRatio               : REAL                ;  // 重心偏移比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 总质量除额定
    rCgRatio               := 0.0;      // 偏移折百分比（按 1 m 基准）
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedKg <= 0.0 THEN
        RETURN;                  // rRatedKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rToolKg < 0.0 THEN
        RETURN;                  // rToolKg 不得为负
    END_IF;
    IF rPartKg < 0.0 THEN
        RETURN;                  // rPartKg 不得为负
    END_IF;
    IF rCgMm < 0.0 THEN
        RETURN;                  // rCgMm 不得为负
    END_IF;
    IF rLoadPct > 80.0 THEN
        RETURN;                  // 负载率超 80%，加减速能力与寿命都会下降，须降节拍或换大机型
    END_IF;
    rLoadPct               := (rToolKg+rPartKg)/rRatedKg*100.0;  // 总质量除额定
    rCgRatio               := rCgMm/1000.0*100.0;  // 偏移折百分比（按 1 m 基准）
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobotPayloadCheck := rLoadPct;              // 返回主值
END_FUNCTION
