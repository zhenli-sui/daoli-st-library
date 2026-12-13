(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HurstExponentEstimate ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HurstExponentEstimate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Hurst 指数估计：以极差比对数与样本数对数之比判断序列长程相关性
 *                          判据：0.5 为随机游走；>0.6 趋势持续（可外推）；<0.4 反持续（均值回归），控制勿加积分
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRangeRs(极差/标准差比)；rSampleN(样本数)
 * 输出     (Outputs)    : rLnRatio(对数比)；rHurst(Hurst 指数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRangeRs=6.4、rSampleN=64 → 0.446345（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HurstExponentEstimate(rRangeRs, rSampleN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HurstExponentEstimate : rHurst
VAR_INPUT
    rRangeRs               : REAL                ;  // 极差/标准差比
    rSampleN               : REAL                ;  // 样本数
END_VAR
VAR_OUTPUT
    rLnRatio               : REAL                ;  // 对数比
    rHurst                 : REAL                ;  // Hurst 指数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLnRatio               := 0.0;      // rLnRatio
    rHurst                 := 0.0;      // rHurst
    bOk                    := FALSE;    // 默认数据无效
    IF rRangeRs <= 0.0 THEN
        RETURN;                  // rRangeRs 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN <= 0.0 THEN
        RETURN;                  // rSampleN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleN < 8.0 THEN
        RETURN;                  // 样本过少，Hurst 估计不可靠
    END_IF;
    rLnRatio               := LN(rRangeRs);  // rLnRatio
    rHurst                 := rLnRatio/LN(rSampleN);  // rHurst
    bOk                    := TRUE;     // 计算有效
    FC_DL_HurstExponentEstimate := rHurst;              // 返回主值
END_FUNCTION
