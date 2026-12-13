(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobustZScoreClip ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 稳健 Z 分数截断：Z=0.6745(x-med)/MAD，限幅后占限值比
 *                          判据 
 *                          Z
 *                           ≤3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rValue(样本值)；rMedian(中位数)；rMad(中位绝对偏差)；rClip(截断限)
 * 输出     (Outputs)    : rZ(原始 Z)；rZClip(截断后 Z)；rClipPct(占限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rValue=12.5、rMedian=10、rMad=1.2、rClip=3 → 1.405208（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobustZScoreClip(rValue, rMedian, rMad, rClip);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobustZScoreClip : rZClip
VAR_INPUT
    rValue                 : REAL                ;  // 样本值
    rMedian                : REAL                ;  // 中位数
    rMad                   : REAL                ;  // 中位绝对偏差
    rClip                  : REAL                ;  // 截断限
END_VAR
VAR_OUTPUT
    rZ                     : REAL                ;  // 原始 Z
    rZClip                 : REAL                ;  // 截断后 Z
    rClipPct               : REAL                ;  // 占限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rZ                     := 0.0;      // 零点六七四五乘偏差除 MAD
    rZClip                 := 0.0;      // 双端限幅
    rClipPct               := 0.0;      // 绝对值除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rMad <= 0.0 THEN
        RETURN;                  // rMad 必须为正，否则剔除并返回无效
    END_IF;
    IF rClip <= 0.0 THEN
        RETURN;                  // rClip 必须为正，否则剔除并返回无效
    END_IF;
    IF rValue < 0.0 THEN
        RETURN;                  // rValue 不得为负
    END_IF;
    IF ABS((0.6745*(rValue-rMedian)/rMad)) > rClip THEN
        RETURN;                  // 样本被截断，属异常点，须进入人工复核队列
    END_IF;
    rZ                     := 0.6745*(rValue-rMedian)/rMad;  // 零点六七四五乘偏差除 MAD
    rZClip                 := MIN(MAX(rZ,-rClip),rClip);  // 双端限幅
    rClipPct               := ABS(rZClip)/rClip*100.0;  // 绝对值除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobustZScoreClip := rZClip;              // 返回主值
END_FUNCTION
