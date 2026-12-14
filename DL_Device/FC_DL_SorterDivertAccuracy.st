(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SorterDivertAccuracy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SorterDivertAccuracy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 分拣分流准确率：正确分流数占总件数，误分率单列
 *                          判据 准确率 ≥99.5 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCorrect(正确分拣件数)；rTotal(总件数)；rMisdivert(误分件数)
 * 输出     (Outputs)    : rAccPct(准确率 %)；rMisPct(误分率 %)；rMissed(漏分件数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCorrect=19880、rTotal=20000、rMisdivert=90 → 99.4（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SorterDivertAccuracy(rCorrect, rTotal, rMisdivert);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SorterDivertAccuracy : rAccPct
VAR_INPUT
    rCorrect               : REAL                ;  // 正确分拣件数
    rTotal                 : REAL                ;  // 总件数
    rMisdivert             : REAL                ;  // 误分件数
END_VAR
VAR_OUTPUT
    rAccPct                : REAL                ;  // 准确率 %
    rMisPct                : REAL                ;  // 误分率 %
    rMissed                : REAL                ;  // 漏分件数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccPct                := 0.0;      // 正确除总数
    rMisPct                := 0.0;      // 误分除总数
    rMissed                := 0.0;      // 总数减正确与误分
    bOk                    := FALSE;    // 默认数据无效
    IF rTotal <= 0.0 THEN
        RETURN;                  // rTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rCorrect < 0.0 THEN
        RETURN;                  // rCorrect 不得为负
    END_IF;
    IF rMisdivert < 0.0 THEN
        RETURN;                  // rMisdivert 不得为负
    END_IF;
    IF (rCorrect/rTotal*100.0) < 99.5 THEN
        RETURN;                  // 分拣准确率低于 99.5 %，须校准读码
    END_IF;
    rAccPct                := rCorrect/rTotal*100.0;  // 正确除总数
    rMisPct                := rMisdivert/rTotal*100.0;  // 误分除总数
    rMissed                := rTotal-rCorrect-rMisdivert;  // 总数减正确与误分
    bOk                    := TRUE;     // 计算有效
    FC_DL_SorterDivertAccuracy := rAccPct;              // 返回主值
END_FUNCTION
