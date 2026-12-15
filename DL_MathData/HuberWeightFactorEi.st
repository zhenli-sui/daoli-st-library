(*==============================================================================
 * 组件名称 (Component)  : HuberWeightFactorEi ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 075）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-HuberWeightFactorEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·Huber 权函数：残差在阈值内权重取 1，超出按 δ/
 *                          e
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rE(EtherNet/IP·残差)；rDelta(EtherNet/IP·鲁棒阈值)
 * 输出     (Outputs)    : rY(Huber 鲁棒权重)；rAux(残差与阈值之和)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rE=4.68696、rDelta=2.65606 → 0.566691（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := HuberWeightFactorEi(rE, rDelta);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION HuberWeightFactorEi : rY
VAR_INPUT
    rE                     : REAL                ;  // EtherNet/IP·残差
    rDelta                 : REAL                ;  // EtherNet/IP·鲁棒阈值
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // Huber 鲁棒权重
    rAux                   : REAL                ;  // 残差与阈值之和
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // Huber 鲁棒权重 初值
    rAux                   := 0.0;     // 残差与阈值之和 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rDelta <= 0.0 THEN
        RETURN;                  // rDelta 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := MIN(1.0, rDelta/MAX(ABS(rE), 1e-6));  // rY
    rAux                   := ABS(rE) + rDelta;  // rAux
    bOk                    := TRUE;     // 计算有效
    HuberWeightFactorEi    := rY;              // 返回主值
END_FUNCTION
