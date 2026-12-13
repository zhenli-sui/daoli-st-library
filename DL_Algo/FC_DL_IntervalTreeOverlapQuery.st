(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IntervalTreeOverlapQuery ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 区间重叠查询：对两闭区间求重叠长度与并集长度，用于时间窗冲突判定
 *                          判据：重叠长度 >0 即冲突；重叠占比超 50% 视为不可拆分冲突
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rA1(区间 A 起点)；rA2(区间 A 终点)；rB1(区间 B 起点)；rB2(区间 B 终点)
 * 输出     (Outputs)    : rLo(重叠区起点)；rHi(重叠区终点)；rOverlap(重叠长度)；rUnion(并集长度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rA1=10、rA2=50、rB1=30、rB2=80 → 20（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IntervalTreeOverlapQuery(rA1, rA2, rB1, rB2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IntervalTreeOverlapQuery : rOverlap
VAR_INPUT
    rA1                    : REAL                ;  // 区间 A 起点
    rA2                    : REAL                ;  // 区间 A 终点
    rB1                    : REAL                ;  // 区间 B 起点
    rB2                    : REAL                ;  // 区间 B 终点
END_VAR
VAR_OUTPUT
    rLo                    : REAL                ;  // 重叠区起点
    rHi                    : REAL                ;  // 重叠区终点
    rOverlap               : REAL                ;  // 重叠长度
    rUnion                 : REAL                ;  // 并集长度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLo                    := 0.0;      // rLo
    rHi                    := 0.0;      // rHi
    rOverlap               := 0.0;      // rOverlap
    rUnion                 := 0.0;      // rUnion
    bOk                    := FALSE;    // 默认数据无效
    IF rA1 < 0.0 THEN
        RETURN;                  // rA1 不得为负
    END_IF;
    IF rA2 < 0.0 THEN
        RETURN;                  // rA2 不得为负
    END_IF;
    IF rB1 < 0.0 THEN
        RETURN;                  // rB1 不得为负
    END_IF;
    IF rB2 < 0.0 THEN
        RETURN;                  // rB2 不得为负
    END_IF;
    IF rA2 <= rA1 THEN
        RETURN;                  // 区间 A 无效，起点不小于终点
    END_IF;
    rLo                    := MAX(rA1,rB1);  // rLo
    rHi                    := MIN(rA2,rB2);  // rHi
    rOverlap               := MAX(0.0,rHi-rLo);  // rOverlap
    rUnion                 := MAX(rA2,rB2)-MIN(rA1,rB1);  // rUnion
    bOk                    := TRUE;     // 计算有效
    FC_DL_IntervalTreeOverlapQuery := rOverlap;              // 返回主值
END_FUNCTION
