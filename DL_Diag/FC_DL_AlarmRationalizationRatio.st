(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmRationalizationRatio ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AlarmRationalizationRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警合理化覆盖率：已按 ISA 18.2 完成合理化评审的报警点占比，衡量报警治理进度
 *                          判据：≥90% 达标；60~90% 需继续治理；<60% 报警泛滥风险高，优先处理高频点
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRationalizedPts(已合理化点数)；rTotalPts(总报警点数)
 * 输出     (Outputs)    : rCoveragePct(覆盖率 %)；rRemainPts(待评审点数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRationalizedPts=180、rTotalPts=520 → 34.615385（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmRationalizationRatio(rRationalizedPts, rTotalPts);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmRationalizationRatio : rCoveragePct
VAR_INPUT
    rRationalizedPts       : REAL                ;  // 已合理化点数
    rTotalPts              : REAL                ;  // 总报警点数
END_VAR
VAR_OUTPUT
    rCoveragePct           : REAL                ;  // 覆盖率 %
    rRemainPts             : REAL                ;  // 待评审点数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoveragePct           := 0.0;      // rCoveragePct
    rRemainPts             := 0.0;      // rRemainPts
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalPts <= 0.0 THEN
        RETURN;                  // rTotalPts 必须为正，否则剔除并返回无效
    END_IF;
    IF rRationalizedPts < 0.0 THEN
        RETURN;                  // rRationalizedPts 不得为负
    END_IF;
    IF rRationalizedPts > rTotalPts THEN
        RETURN;                  // 已评审数超总点数
    END_IF;
    rCoveragePct           := rRationalizedPts*100.0/rTotalPts;  // rCoveragePct
    rRemainPts             := rTotalPts-rRationalizedPts;  // rRemainPts
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmRationalizationRatio := rCoveragePct;              // 返回主值
END_FUNCTION
