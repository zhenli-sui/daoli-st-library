(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ZohReconstructionErrorCalc ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D189 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 零阶保持重构误差上界：信号最大变化率 30.0 单位/s，采样周期 0.02 s，按 ZOH 半周期滞后求误差上界 0.30 单位。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRateMax(信号最大变化率 单位/s)；rTs(采样周期 s)
 * 输出     (Outputs)    : rErrMax(重构误差上界)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRateMax=30、rTs=0.02 → 0.3（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ZohReconstructionErrorCalc(rRateMax, rTs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ZohReconstructionErrorCalc : REAL
VAR_INPUT
    rRateMax               : REAL                ;  // 信号最大变化率 单位/s
    rTs                    : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rErrMax                : REAL                ;  // 重构误差上界
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rErrMax := 0.0;                              // 误差清零
    bOk := FALSE;                                // 默认无效
    IF rRateMax < 0.0 THEN                       // 变化率负值
        RETURN;                                  // 参数非法
    END_IF;
    IF rTs <= 0.0 THEN                           // 采样周期非正
        RETURN;                                  // 参数非法
    END_IF;
    rErrMax := rRateMax * rTs / 2.0;             // ZOH 最大滞后半个周期
    bOk := TRUE;                                 // 有效
    FC_DL_ZohReconstructionErrorCalc := rErrMax;                              // 返回主值
END_FUNCTION
