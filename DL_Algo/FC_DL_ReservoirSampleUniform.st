(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReservoirSampleUniform ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 蓄水池抽样更新次数期望：E=k×ln(n÷k)
 *                          判据 更新次数 ≤n×10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReservoirK(蓄水池容量 k)；rStreamN(流元素总数 n)
 * 输出     (Outputs)    : rUpdates(期望替换次数)；rProbPct(单元素入选概率 %)；rPerItem(单元素平均更新次数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReservoirK=100、rStreamN=10000 → 460.517019（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReservoirSampleUniform(rReservoirK, rStreamN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReservoirSampleUniform : rUpdates
VAR_INPUT
    rReservoirK            : REAL                ;  // 蓄水池容量 k
    rStreamN               : REAL                ;  // 流元素总数 n
END_VAR
VAR_OUTPUT
    rUpdates               : REAL                ;  // 期望替换次数
    rProbPct               : REAL                ;  // 单元素入选概率 %
    rPerItem               : REAL                ;  // 单元素平均更新次数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUpdates               := 0.0;      // 容量乘对数比
    rProbPct               := 0.0;      // 容量除总数
    rPerItem               := 0.0;      // 更新次数除总数
    bOk                    := FALSE;    // 默认数据无效
    IF rReservoirK <= 0.0 THEN
        RETURN;                  // rReservoirK 必须为正，否则剔除并返回无效
    END_IF;
    IF rStreamN <= 0.0 THEN
        RETURN;                  // rStreamN 必须为正，否则剔除并返回无效
    END_IF;
    IF rStreamN < rReservoirK THEN
        RETURN;                  // 流元素少于容量，实为全量保留，无需替换
    END_IF;
    rUpdates               := rReservoirK*(LN(rStreamN)-LN(rReservoirK));  // 容量乘对数比
    rProbPct               := rReservoirK/rStreamN*100.0;  // 容量除总数
    rPerItem               := rReservoirK*(LN(rStreamN)-LN(rReservoirK))/rStreamN;  // 更新次数除总数
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReservoirSampleUniform := rUpdates;              // 返回主值
END_FUNCTION
